# Experiment `261218 calcium-benchmark-and-v0`

**Question:** Can a zero-tuning-knob, GPU-native *in vitro* calcium imaging engine (`byoij.calcium v0.1`) outperform legacy *in vivo* incumbents (`CaImAn`, `Suite2p`, `OASIS`) and match/beat `plexus-extract` across real NGN2 data, CASCADE ground truth, synthetic multi-failure-mode NGN2 movies, and adversarial nulls?

## Layout (`bio-data-workflow`)

- `scripts/`
  - `00_stage_benchmarks.py` — Download/stage public benchmarks + generate frozen synthetic NGN2 & adversarial null movies; write `input_data/PROVENANCE.tsv`.
  - `01_run_baselines.py` — Run incumbent baselines on byte-identical frozen inputs; write `output_data/baselines_scorecard.tsv`.
  - `02_run_byoij_and_compare.py` — Run `byoij.calcium` across all benchmarks + nulls; write `output_data/byoij_scorecard.tsv` & `output_data/version_ledger.tsv`.
  - `03_build_figures.py` — Build `figures/261218_fig01_calcium_benchmarks.pdf` using `lib/py_fig_style.py` and verify via `lib/check_panel.py`.
- `input_data/` — Frozen benchmark manifests and `PROVENANCE.tsv` (SHA-256 verified before every run).
- `output_data/` — Computed scorecards, ablation tables, and version ledger.
- `figures/` — Publication-grade vector PDFs (`261218_figNN_<what>.pdf`) with four-block legends.
- `tests/` — Automated invariant, determinism, null-calibration, and provenance-drift tests.
