# AGENTS.md — BYOIJ Swarm Operating Rules & Cold-Audit Rubric

Every agent, worker, verifier, and auditor working in `BYOIJ` MUST follow these rules.

---

## 1. Core Scientific & Algorithmic Principles

1. **Zero dataset-specific tuning knobs.**
   - Every tool exposes a single default entry point (e.g., `byoij.calcium.extract(movie)`).
   - No per-dataset `diameter`, `tau`, `gSig`, `min_corr`, `min_pnr`, SNR thresholds, or chemistry flags.
   - All noise scales, temporal decay constants, spatial scales, and null thresholds MUST be estimated from the data using first-principles physics/statistics (e.g., Poisson-Gaussian variance calibration, Marchenko-Pastur / shuffle / decoy nulls).
   - Fixed dimensionless numerical/structural constants are allowed ONLY when explicitly documented and justified in `docs/design-constants.md`.

2. **Multi-axis Pareto optimization (never game one scalar).**
   - Every change is scored on **all axes simultaneously**: accuracy vs. ground truth, calibrated false-positive rate on adversarial nulls, edge-case robustness (silent neurons, clumped somas, low SNR, uneven illumination), determinism/permutation invariance, wall-clock runtime, and peak VRAM/RAM.
   - Any idea that improves one benchmark while regressing nulls or another axis must be reverted and logged under *"Ideas tested and reverted"*.

3. **Zero-creep canonicalization & Cold Audit (`0 B3 creep`).**
   - Before any release tag (`v0.x.0`), a **fresh-context ("cold") auditor** inspects the diff against this rubric:
     - **B1 (Correctness):** Unit tests, numerical stability, zero NaN/Inf propagation, dtype/coordinate invariants (`0`-based indexing, `(T, Y, X)` axis contracts).
     - **B2 (Controlled Comparison):** Incumbent baselines and BYOIJ run on byte-identical frozen inputs verified by SHA-256 in `input_data/PROVENANCE.tsv`.
     - **B3 (Zero Creep / Zero Gaming — MUST BE 0):**
       - No dataset-name branching, magic-number overfitting to specific benchmark IDs, or silent rescue/fallback ladders.
       - No dropping hard cells/silent ROIs to inflate precision.
       - No unlogged constants missing from `docs/design-constants.md`.
       - Prefer subtractive / unifying mathematical fixes over piling on patches.

---

## 2. Project Hygiene (`bio-data-workflow`)

- **One dated folder per experiment:** `YYMMDD <experiment name>/` containing `scripts/` (`00_...`, `01_...`, `02_...`), `input_data/` (with `PROVENANCE.tsv` recording source URL/path, SHA-256, and shape/row count), `output_data/`, `figures/` (`YYMMDD_figNN_<what>.pdf`), and `tests/`.
- **Two-way mapping:** Every figure names its generating script and input table; every script names what it writes.
- **Immutable raw data:** Never modify files in `data/raw/`. Register all downloads in `data/raw/SOURCE_FILES.md`.
- **Never edit a frozen input/config in place** once any run has used it — write a new version (`v1`, `v2`) and log mismatches loudly.
- **Archive, never delete:** Move superseded outputs/decisions to `archive/YYMMDD <name>/` with a `README.md` citing the comparison figure that justified the change.

---

## 3. Figures & HTML Standards (Strict Separation)

- **Manuscript / Benchmark PDF Figures (`figure-typography`):**
  - US Letter 1-inch margins: live area `6.5 × 9.0 in` (`full = 6.500 in`, `two_thirds = 4.333 in`, `half = 3.250 in`, `third = 2.167 in`).
  - Type: **Arial** only, **4 pt hard floor** (5 pt if journal-bound). Never write small type through raw `cairo_pdf()` in R — use `lib/fig_style.R` (`svglite` + `rsvg-convert`) or `lib/py_fig_style.py` (TrueType embedded Arial PDF in Python).
  - Palettes: `col_RYC1` (discrete, native order: `#ED4C1C`, `#5AC2F1`, `#9C7E70`, `#11776C`, `#3F516A`, `#EAAE9D`), `col_redblue` (`#2F86FF` → `#F1F3E8` → `#DE0012`, red high / blue low, both arms ONLY across zero), `col_RYC_cont`, `col_density_blue`. **Never** use Lavender & Rose slide colors on PDF figures.
  - Verify every finished PDF with `python lib/check_panel.py <fig>.pdf --min-pt 4 --family Arial`.
  - Every figure legend has 4 separate blocks: **Title** (subject, not claim) → **Panels (A, B, ...)** → **Definitions** → **Interpretation**.

- **HTML Dashboards, Reports & Slides (`DESIGN.md`):**
  - **Light theme ONLY** (`#FFFFFF` page, `#F4F4F7` cards, `#505368` Slate Indigo text) — explicitly pin light variables under `@media (prefers-color-scheme: dark)` and `:root[data-theme="dark"]`, and never leave `body` background transparent.
  - **Lavender & Rose** palette (`#626680` primary, `#6F738F` secondary, `#A57873` Dusky Rose accent, `#A6A8BA` borders, `#EC4E24` rare signal).
  - **Typography:** Embedded **Sk-Modernist** (`JetBrains Mono` / monospace for code and tables).

---

## 4. Git & Publishing Rules

- Remote: `origin` → `https://github.com/therealRYC/BYOIJ.git`.
- Keep large raw datasets, movies, and binary checkpoints out of git (see `.gitignore`).
- **Never push to remote (`git push`)** unless explicitly asked by Robert.
