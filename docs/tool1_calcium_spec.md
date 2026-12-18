# Tool #1 Spec — `byoij.calcium`: Zero-Tuning *In Vitro* Calcium Imaging Engine

**Target:** Rebuild the upstream *in vitro* neuronal calcium imaging pipeline (`raw movie -> denoised -> morphology-seeded + activity-refined ROI extraction & demixing -> calibrated dF/F, spike inference, burst & network synchrony metrics -> Plexus-compatible AnnData/Zarr`) so it beats `plexus-extract`, `Suite2p`, `CaImAn` (CNMF-E), `EXTRACT`, and `OASIS`/`CASCADE` on accuracy, null calibration, speed, and zero-knob ergonomics.

---

## 1. Why Existing Incumbents Fail on Cultured NGN2 Neurons

1. **Built for *in vivo* 2P mouse cortex, not flat 384-well plates:** `Suite2p` and `CaImAn` expose dozens of dataset-specific knobs (`diameter`, `tau`, `gSig`, `min_corr`, `min_pnr`, `neucoeff`) that break under widefield out-of-focus haze, uneven illumination, and dense monolayer overlap.
2. **Dropping silent / perturbed neurons:** Activity-only CNMF/Suite2p silently drops non-firing or hyperpolarized neurons — a catastrophic selection bias in CRISPRi/drug screens where silencing activity *is* the phenotype.
3. **Dish-wide synchronous bursts:** Cultured NGN2 networks fire highly correlated plate-wide bursts that break standard neuropil regression (over-subtracting true signal as "background") and cause CNMF to merge neighboring somas.
4. **Indicator & framerate drift:** Hardcoded AR(1)/AR(2) decay constants fail when switching between GCaMP6m, GCaMP6f, and jGCaMP8 or changing acquisition Hz.

---

## 2. Architecture & Zero-Knob Contract

Single default entry point:

```python
import byoij.calcium as bc
res = bc.extract(movie, fps=None, masks=None, device="auto", seed=0)
```

Five unified, zero-knob stages (all constants audited in `docs/design-constants.md`):

1. **Self-Calibrating Shot-Noise Physics & Background Model**
   - Estimate per-pixel Poisson gain $\alpha$ and readout variance $\sigma_0^2$ directly from temporal high-frequency differences (no calibration frames needed).
   - Separate smooth widefield illumination / global haze from local cell fluctuations using a low-rank spatial-temporal background model that **preserves synchronous network bursts** (distinguishing cell-localized synchronous transients from diffuse halo).
2. **Physics-Grounded Spatiotemporal Denoising (GPU)**
   - Variance-stabilized (Anscombe / generalized Anscombe) local low-rank + Marchenko-Pastur singular-value shrinkage on streaming GPU blocks (zero per-movie neural network retraining, exact noise-floor preservation).
3. **Morphology-Seeded + Activity-Refined Spatial-Temporal Demixing**
   - When soma/nuclear masks are provided (or auto-seeded from mean/max/correlation projections): **preserve every segmented neuron including silent cells** (`is_active` posterior rather than silently dropping them!), while unmixing overlapping soma/neurite crosstalk via non-negative spatial-temporal factorization with local spatial support.
   - Optional functional neurite footprint output (correlated processes attached to each soma).
4. **Adaptive Baseline ($\Delta F / F_0$) & Indicator-Blind Spike Deconvolution**
   - Drift-robust baseline $F_0(t)$ accounting for photobleaching without distorting long bursts.
   - Self-estimated rise/decay kernel $(\tau_{\text{rise}}, \tau_{\text{decay}})$ from isolated transient autocorrelation/skewness, paired with fast L0/L1/Bayesian spike-rate inference calibrated to shot-noise SNR.
5. **Calibrated Network, Burst & Perturbation Statistics (+ Plexus Contract)**
   - Per-neuron metrics: firing rate, transient SNR, burst participation, inter-event interval CV, active posterior probability.
   - Per-well/network metrics: population synchrony (chance-corrected against circular-shift / phase-randomized nulls!), burst frequency/duration, functional graph modularity.
   - Output: canonical `AnnData` / `Zarr` directly compatible with Kampmann Lab's `plexus` downstream transformer.

---

## 3. Public Benchmark Suite & Evaluation Axes (Locked Before Optimization)

All benchmarks live in `261218 calcium-benchmark-and-v0/` with SHA-256 hashes in `input_data/PROVENANCE.tsv`:

| Benchmark Track | Public Source | Incumbents Compared | Primary Metrics |
| :--- | :--- | :--- | :--- |
| **A. Real *In Vitro* NGN2 Screens** | Kampmann/Plexus Zenodo (`14714574`) & `pgrosjean/plexus-extract` | `plexus-extract`, `CaImAn`, `Suite2p` | Perturbation separability (silhouette / kNN / linear probe on held-out wells), silent-neuron retention (100%), trace SNR, correlation with reference traces, zero-knob stability across plates. |
| **B. Ground-Truth Spike Inference** | `HelmchenLabSoftware/Cascade` (paired ephys + GCaMP6/7/8) | `OASIS` (default), `CASCADE` | Pearson $r$ vs. true spike rate at multiple smoothing widths (25 ms, 50 ms, 200 ms), event F1, false-positive rate on silent periods, indicator generalization without `tau` input. |
| **C. ROI Detection & Demixing** | `Neurofinder` + `plexus-simulate` / controlled synthetic NGN2 movies (known ground-truth footprints, overlapping neurites, dish-wide bursts, silent neurons, photobleaching) | `CaImAn` (CNMF-E), `Suite2p`, `EXTRACT` | ROI F1 (IoU $\ge 0.5$), silent-ROI recall, crosstalk leakage ratio between touching somas, trace Pearson $r$ vs. ground truth. |
| **D. Adversarial Nulls (MUST PASS)** | Pure Poisson-Gaussian noise movies; photobleaching-only movies; diffuse global-flicker movies with zero neurons; spatially shuffled / time-reversed controls | All incumbents | False-positive ROI count ($\approx 0$), false spike rate on noise ($< 10^{-3}$ Hz), circular-shift synchrony null calibration (uniform $p$-values under null). |
| **E. Systems & Determinism** | Standardized RTX 5090 (32 GB) + CPU runs | `Suite2p`, `CaImAn`, `plexus-extract` | Wall-clock time (s / 1,000 frames), peak VRAM/RAM, bit/tolerance determinism across runs & ROI/tile permutations. |

---

## 4. Ready-to-Run Swarm Prompt (When You Type `/swarm` or `/teamwork`)

Open a fresh chat in `BYOIJ/` and type `/swarm` (or `/teamwork` for gated audits) followed by:

> Read `AGENTS.md` and `docs/tool1_calcium_spec.md`. Execute experiment `261218 calcium-benchmark-and-v0`:
> 1. **Worker `benchmarks`:** Write `00_stage_benchmarks.py` to download/stage the public CASCADE ground-truth subset, a Plexus Zenodo (`14714574`) sample, and build a deterministic synthetic NGN2 calcium benchmark suite (overlapping somas, crossing neurites, dish-wide bursts, 20% silent neurons, photobleaching, Poisson-Gaussian shot noise, plus 4 adversarial null movies). Record SHA-256 hashes in `261218 calcium-benchmark-and-v0/input_data/PROVENANCE.tsv`.
> 2. **Worker `baselines`:** Write `01_run_baselines.py` implementing clean default-parameter baseline runners (`OASIS`/AR deconvolution, simple ROI mean-trace extraction, and `CaImAn`/`Suite2p` if installed) writing standardized JSON/TSV scorecards to `output_data/`.
> 3. **Worker `core-algo`:** Implement `src/byoij/calcium/` (`v0.1.0`) — zero tuning knobs, GPU-accelerated PyTorch/CUDA on RTX 5090 + CPU fallback, covering shot-noise calibration, Marchenko-Pastur denoising, morphology-seeded + activity-refined demixing (100% silent-neuron retention), adaptive baseline & spike deconvolution, and null-calibrated burst/synchrony metrics. Document every fixed constant in `docs/design-constants.md`.
> 4. **Worker `figures-and-tests`:** Write `02_evaluate_and_plot.py` using `lib/py_fig_style.py` (Arial, `col_RYC1`/`col_redblue`, 4 pt floor, four-block legends) generating `261218_fig01_calcium_benchmarks.pdf`, and verify every PDF with `python lib/check_panel.py`.
> 5. **Worker `cold-auditor`:** Run a fresh-context audit against `AGENTS.md` (`B1`, `B2`, `0 B3 creep`), checking that all tests pass, nulls are calibrated, and zero benchmark-specific hacks exist. Do NOT `git push`.
