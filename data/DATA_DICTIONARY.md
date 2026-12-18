# BYOIJ Canonical Data Dictionary

All `BYOIJ` modules share explicit axis orders, units, 0-based indexing, and provenance keys to prevent silent handoff bugs across steps.

---

## 1. Image & Movie Tensor Conventions

| Data Type | Axis Order | Dtype | Notes |
| :--- | :--- | :--- | :--- |
| Single 2D image | `(Y, X)` | `float32` / `uint16` | Row-major `(height, width)`, 0-based pixel coordinates |
| Multi-channel 2D tile | `(C, Y, X)` | `float32` / `uint16` | Channel names stored explicitly in metadata (never matched by position alone) |
| Calcium movie | `(T, Y, X)` | `float32` / `uint16` | Frame index `t = 0..T-1`; frame rate `fps` in Hz |
| Multi-cycle OPS stack | `(R, C, Y, X)` | `float32` / `uint16` | `R` = sequencing cycle (0-based), `C` = base/stain channel |
| Instance label mask | `(Y, X)` | `int32` | `0` = background; `1..N` = contiguous 1-based cell/soma IDs matching `obs["roi_id"]` |

## 2. Canonical `AnnData` Contract (`byoij.calcium`)

Output of `byoij.calcium.extract(...)` is an `AnnData` with `n_obs = N_neurons`, `n_vars = T_frames` (or transposed summary views explicitly tagged):

- `adata.X`: Demixed, baseline-corrected $\Delta F / F_0$ matrix `(N_neurons, T_frames)`, `float32` (finite, zero NaNs).
- `adata.layers["raw_f"]`: Raw unmixed fluorescence trace `(N_neurons, T_frames)` before $\Delta F / F_0$.
- `adata.layers["spike_rate"]`: Inferred deconvolved spike rate (Hz) `(N_neurons, T_frames)`.
- `adata.obs`:
  - `roi_id` (`int32`): Matches integer label in spatial mask.
  - `y_centroid`, `x_centroid` (`float32`): Soma centroid in pixels.
  - `area_px` (`int32`): Soma pixel area.
  - `snr` (`float32`): Calibrated transient SNR against estimated shot-noise floor.
  - `is_active_prob` (`float32`, `[0, 1]`): Posterior probability neuron fired above shot-noise null (silent neurons retained with `is_active_prob ~ 0`, never dropped).
  - `event_rate_hz` (`float32`): Calibrated transient / spike event rate.
  - `burst_participation` (`float32`, `[0, 1]`): Fraction of network bursts joined.
- `adata.var`:
  - `frame_idx` (`int32`), `time_s` (`float32`), `pop_activity` (`float32`), `is_network_burst` (`bool`).
- `adata.uns["byoij"]`:
  - `version`, `stage`, `input_sha256`, `fps`, `estimated_gain`, `estimated_read_noise`, `estimated_tau_rise_s`, `estimated_tau_decay_s`, `network_synchrony_z`, `network_synchrony_p`, `history` (append-only provenance list).
