# BYOIJ Lab & Engineering Notebook

Chronological log of architectural decisions, benchmark runs, Pareto wins, and superseded designs.

---

## 2026-12-18 — Project Initialization (`BYOIJ`)

- **Goal:** Build a zero-tuning-knob, GPU-native cellular and neuron image analysis stack (`BYOIJ` — Build Your Own ImageJ), inspired by Alexander Tarashansky's `PANBIOTA` zero-knob swarm-engineered single-cell/genomics ecosystem, applied to microscopy and iPSC-derived (NGN2) neurons.
- **Build sequence:**
  1. **Tool #1 (`byoij.calcium`):** Zero-knob *in vitro* calcium imaging engine (benchmarked on Kampmann/Plexus Zenodo `14714574`, CASCADE paired ephys+GCaMP ground truth, Neurofinder, and synthetic silent-neuron/burst nulls; incumbents: `plexus-extract`, `Suite2p`, `CaImAn`, `EXTRACT`, `OASIS`/`CASCADE`).
  2. **Tool #2 (`byoij.ops`):** Zero-knob OPS / ISS engine (benchmarked against `STARCall`/`ConStitch`, Genentech `SCALLOPS`, `Brieflow`+`Spotiflow`).
  3. **Tool #3 (`byoij.neuron`):** Fast NGN2 soma + nucleus + topology-preserving neurite engine (`clDice` + orientation-aware skeleton + fragmentation + synapse puncta; benchmarked against `Cellpose 4`, `Omnipose`, `StarDist`, `YAPiC`, `Mosaic`).
- **Hardware verified locally:** NVIDIA GeForce RTX 5090 (32 GB VRAM), Windows + Python 3.14.2, Git 2.53.0.
- **GitHub remote configured:** `https://github.com/therealRYC/BYOIJ.git` (not pushed yet).
- **Conventions locked:** `bio-data-workflow` (dated experiments + SHA-256 `PROVENANCE.tsv`), `figure-typography` (`lib/fig_style.R`, `lib/py_fig_style.py`, `lib/check_panel.py`), and `DESIGN.md` (light-only Lavender & Rose + Sk-Modernist for HTML).
- **First experiment created:** `261218 calcium-benchmark-and-v0/`.
