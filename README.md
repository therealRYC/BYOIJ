# BYOIJ — Build Your Own ImageJ

**Zero-tuning-knob, GPU-native cellular & neuron image analysis stack** — designed for human iPSC-derived (NGN2) neurons, optical pooled screens (OPS), and general microscopy, built tool-by-tool with strict multi-axis benchmarking and cold-audit discipline.

- **Repository:** [`github.com/therealRYC/BYOIJ`](https://github.com/therealRYC/BYOIJ)
- **Author:** Robert Chen (Fowler Lab, University of Washington)
- **Workflow & Design Standards:** `bio-data-workflow` (dated experiments + SHA-256 provenance), `figure-typography` (`lib/fig_style.R`, `lib/py_fig_style.py`, `lib/check_panel.py` for vector PDFs), and `DESIGN.md` (light-only Lavender & Rose + Sk-Modernist for HTML dashboards/reports).

---

## Tool-by-Tool Roadmap

Each tool is validated independently against public benchmarks and adversarial nulls before moving to the next, then unified under one `OME-Zarr` / `AnnData` contract:

| Order | Module | Replaces / Benchmarks Against | Core Goal |
| :---: | :--- | :--- | :--- |
| **#1** | `byoij.calcium` | `Suite2p`, `CaImAn` (CNMF-E), `EXTRACT`, `plexus-extract`, `OASIS`/`CASCADE` | Zero-knob GPU *in vitro* calcium engine: shot-noise denoising, morphology-seeded + activity-refined demixing (never drops silent/perturbed neurons), spike/burst/synchrony stats, Plexus-compatible output. |
| **#2** | `byoij.ops` | `STARCall`/`ConStitch`, `SCALLOPS`, `Brieflow` + `Spotiflow` | Zero-knob GPU OPS / ISS engine: self-calibrating shading, multi-cycle & multi-mag (4×→20×) registration, PSF/crosstalk/phasing deconvolution, decoy-calibrated barcode calling. |
| **#3** | `byoij.neuron` | `Cellpose 4` (`cpsam_v2`/`cpdino`), `Omnipose`, `StarDist`, `YAPiC`, `Mosaic`, `SNT` | Fast multi-compartment NGN2 soma + nucleus + topology-preserving neurite (`clDice` + orientation-aware skeleton + fragmentation + synapse puncta) & GCaMP-assisted functional neurite attribution. |
| **Glue** | `byoij` | Fragmented scripts & formats | Lazy-imported canonical `OME-Zarr` + `AnnData` contract and append-only provenance ledger. |

---

## Repository Layout (`bio-data-workflow`)

```text
BYOIJ/
├── README.md
├── AGENTS.md                        # Swarm operating rules, zero-knob & 0 B3 cold-audit rubric
├── NOTEBOOK.md                      # Chronological lab/engineering log
├── pyproject.toml                   # Installable package & modular extras
├── lib/                             # Shared figure helpers (fig_style.R, py_fig_style.py, check_panel.py)
├── docs/                            # Tool specs & audited dimensionless design constants
│   ├── tool1_calcium_spec.md
│   └── design-constants.md
├── src/byoij/                       # Production library code
│   ├── calcium/                     # Tool #1
│   ├── ops/                         # Tool #2
│   └── neuron/                      # Tool #3
├── data/
│   ├── raw/SOURCE_FILES.md          # Immutable public benchmark registry (URLs, DOIs, hashes)
│   ├── processed/
│   └── DATA_DICTIONARY.md
├── 261218 calcium-benchmark-and-v0/ # Dated experiment folder (scripts/, input_data/, output_data/, figures/, tests/)
└── archive/                         # Superseded experiments & decisions with figure-backed READMEs
```

## Quick Start (Swarm Workflow)

See [`AGENTS.md`](AGENTS.md) and [`docs/tool1_calcium_spec.md`](docs/tool1_calcium_spec.md) for the exact evaluation metrics, anti-gaming rules, and ready-to-run `/swarm` / `/teamwork` prompts.
