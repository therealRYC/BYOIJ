# Immutable Raw Benchmark Sources (`data/raw/SOURCE_FILES.md`)

Large public benchmark datasets are stored read-only under `data/raw/` (gitignored) and hashed into each experiment's `input_data/PROVENANCE.tsv`. **Never modify raw files in place.**

---

## Tool #1 — Calcium Imaging (`byoij.calcium`)

| Dataset | Role | Public URL / DOI | License / Notes |
| :--- | :--- | :--- | :--- |
| **Kampmann / Plexus NGN2 GCaMP6m Screens** | Real 384-well human iPSC-derived (NGN2) neuron calcium screens (traces, masks, embeddings) | `https://zenodo.org/records/14714574` | Grosjean et al., *Nature Machine Intelligence* (Dec 2025); companion repos: `github.com/pgrosjean/plexus`, `plexus-extract`, `plexus-simulate` |
| **CASCADE Ground-Truth Database** | Simultaneous electrophysiology + GCaMP6/7/8 ground-truth spike inference | `https://github.com/HelmchenLabSoftware/Cascade` | Rupprecht et al., *Nature Neuroscience* (2021) |
| **Neurofinder** | Annotated calcium imaging movies & ROI ground truth | `http://neurofinder.codeneuro.org/` (and CodeNeuro / Flatiron mirrors) | Standard ROI detection benchmark |
| **Synthetic NGN2 Calcium Suite** | Controlled overlapping somas, crossing neurites, dish-wide bursts, silent neurons, photobleaching, adversarial nulls | Generated deterministically by `261218 calcium-benchmark-and-v0/scripts/00_stage_benchmarks.py` | Seeded & SHA-256 frozen per version |

## Tool #2 — Optical Pooled Screening / ISS (`byoij.ops`)

| Dataset | Role | Public URL / DOI | Notes |
| :--- | :--- | :--- | :--- |
| **STARCall / ConStitch VIS-seq** | Multi-cycle *in situ* sequencing (*LMNA*, *PTEN*) | `https://github.com/FowlerLab/starcall-workflow` | Fowler Lab incumbent & benchmarks |
| **Genentech SCALLOPS** | Cloud-native OPS including 4× low-mag ISS + multi-mag registration | `https://github.com/Genentech/scallops` & `scallops-manuscript` | BioRxiv May 2026 |
| **Brieflow / PERISCOPE** | High-throughput OPS + Spotiflow benchmarks | `https://github.com/cheeseman-lab/brieflow` | Blainey / Cheeseman Labs |

## Tool #3 — NGN2 Soma & Neurite Segmentation (`byoij.neuron`)

| Dataset | Role | Public URL / DOI | Notes |
| :--- | :--- | :--- | :--- |
| **LIVECell (`SH-SY5Y` + 7 lines)** | High-density label-free phase-contrast segmentation | `https://sartorius-research.github.io/LIVECell/` | Includes neuroblastoma (`SH-SY5Y`) neurite-bearing cells |
| **Cellpose / TissueNet / NeurIPS CellSeg** | Generalist fluorescence & brightfield cell/nuclear benchmarks | `https://www.cellpose.org/`, `https://datasets.deepcell.org/data` | Incumbent comparison against Cellpose 4 (`cpsam_v2`, `cpdino`) |
| **BigNeuron / NeuroMorpho / XSoma3D** | Skeleton topology (`clDice`) & soma segmentation ground truth | `https://neuromorpho.org/`, `XSoma3D` (Zenodo/GitHub) | Topological neurite & soma evaluation |
| **Internal Fowler Lab NGN2 Canaries** | Real live-canary stress tests (PTEN iN VIS-Seq + GCaMP) | Planned (~2 months) | Never used for training/tuning; live canary validation only |
