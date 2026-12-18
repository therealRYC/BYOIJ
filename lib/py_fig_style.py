"""Publication figure helpers for Python/matplotlib following figure-typography.

Enforces US Letter 1-inch margin slot widths, Arial TrueType embedding (pdf.fonttype=42),
the 4 pt hard type floor, and the col_RYC1 / col_redblue / col_RYC_cont / col_density_blue
palettes (never Lavender & Rose slide tokens on PDF figures).
"""

from __future__ import annotations

from pathlib import Path
from typing import Literal

import matplotlib as mpl
import matplotlib.colors as mcolors
import matplotlib.pyplot as plt
import numpy as np
from cycler import cycler

# Page grid (US Letter with 1 in margins -> 6.5 x 9.0 in live area)
SLOT_WIDTHS: dict[str, float] = {
    "full": 6.500,
    "two_thirds": 4.333,
    "half": 3.250,
    "third": 2.167,
}
MAX_HEIGHT_IN: float = 9.0
MIN_PT_FLOOR: float = 4.0

# Palettes (figure-typography canonical hexes, native order)
COL_RYC1: list[str] = [
    "#ED4C1C",  # orange
    "#5AC2F1",  # sky
    "#9C7E70",  # brown
    "#11776C",  # teal
    "#3F516A",  # slate
    "#EAAE9D",  # blush
    "#4B7399",  # steel-blue
    "#D96B52",  # coral
    "#7D90A6",  # grey-blue
    "#6CB89E",  # mint
    "#D9AE4E",  # gold
    "#4C8C57",  # green
    "#7E6899",  # violet
]
COL_REDBLUE: tuple[str, str, str] = ("#2F86FF", "#F1F3E8", "#DE0012")
COL_GRNPRP_TRI: tuple[str, str, str] = ("#1B7837", "#F1F3E8", "#762A83")
COL_RYC_CONT: list[str] = ["#D57A6D", "#E8B762", "#9CCDDF", "#525052"]
COL_DENSITY_BLUE: list[str] = ["#F2F7FD", "#A8CBF2", "#2F86FF", "#123A73"]


def apply_pub_style(width: Literal["full", "two_thirds", "half", "third"] = "full") -> None:
    """Apply figure-typography rcParams for manuscript PDF panels."""
    is_compact = width in ("half", "third")
    tick_pt = 5.0 if is_compact else 6.0
    label_pt = 6.0 if is_compact else 8.0
    legend_pt = 5.0 if is_compact else 7.0

    mpl.rcParams.update(
        {
            "font.family": "sans-serif",
            "font.sans-serif": ["Arial"],
            "pdf.fonttype": 42,  # TrueType embedding (selectable text, no Type 3)
            "ps.fonttype": 42,
            "svg.fonttype": "none",
            "axes.prop_cycle": cycler(color=COL_RYC1[:7]),
            "axes.labelsize": label_pt,
            "axes.titlesize": label_pt,
            "xtick.labelsize": tick_pt,
            "ytick.labelsize": tick_pt,
            "legend.fontsize": legend_pt,
            "legend.frameon": False,
            "axes.spines.top": False,
            "axes.spines.right": False,
            "axes.linewidth": 0.6,
            "xtick.major.width": 0.6,
            "ytick.major.width": 0.6,
            "figure.facecolor": "white",
            "axes.facecolor": "white",
            "savefig.facecolor": "white",
        }
    )


def assert_pt(pt: float) -> float:
    """Enforce the 4 pt hard floor."""
    if pt < MIN_PT_FLOOR:
        raise ValueError(f"Font size {pt} pt violates figure-typography {MIN_PT_FLOOR} pt floor.")
    return pt


def div_cmap(
    vmin: float,
    vmax: float,
    anchors: tuple[str, str, str] = COL_REDBLUE,
    n: int = 256,
) -> tuple[mcolors.Colormap, mcolors.Normalize]:
    """Spend both arms ONLY when data crosses zero; split proportionally around 0."""
    lo, mid, hi = anchors
    if vmin >= 0:
        cmap = mcolors.LinearSegmentedColormap.from_list("div_pos", [mid, hi], N=n)
        return cmap, mcolors.Normalize(vmin=vmin, vmax=vmax)
    if vmax <= 0:
        cmap = mcolors.LinearSegmentedColormap.from_list("div_neg", [lo, mid], N=n)
        return cmap, mcolors.Normalize(vmin=vmin, vmax=vmax)
    zero_frac = float(np.clip(-vmin / (vmax - vmin), 1e-4, 1.0 - 1e-4))
    cmap = mcolors.LinearSegmentedColormap.from_list(
        "div_zero", [(0.0, lo), (zero_frac, mid), (1.0, hi)], N=n
    )
    return cmap, mcolors.Normalize(vmin=vmin, vmax=vmax)


def save_panel(
    fig: plt.Figure,
    out_stem: str | Path,
    width: Literal["full", "two_thirds", "half", "third"] = "full",
    height: float = 3.0,
    also_png: bool = True,
    png_dpi: int = 300,
) -> Path:
    """Save a sized vector PDF (and optional 300 DPI PNG preview). Refuses height > 9.0 in."""
    if height > MAX_HEIGHT_IN:
        raise ValueError(f"Panel height {height} in exceeds US Letter live area ({MAX_HEIGHT_IN} in).")
    w = SLOT_WIDTHS[width]
    fig.set_size_inches(w, height)
    stem = Path(out_stem)
    stem.parent.mkdir(parents=True, exist_ok=True)
    pdf_path = stem.with_suffix(".pdf")
    fig.savefig(pdf_path, format="pdf", bbox_inches=None)
    if also_png:
        fig.savefig(stem.with_suffix(".png"), format="png", dpi=png_dpi, bbox_inches=None)
    return pdf_path
