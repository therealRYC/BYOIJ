#!/usr/bin/env python3
"""Measure what actually reached a finished figure PDF.

Reports embedded font families, the effective point size of every run of text,
whether glyph advances were quantised to whole points by cairo, and whether any
label collides with another or runs off the canvas. Run it on the deliverable,
not on a preview PNG.

    python3 check_panel.py figures/fig01.pdf --min-pt 4 --family Arial
    python3 check_panel.py figures/*.pdf --family Arial

Exit status is non-zero if any check fails, so it can gate a build.

Two halves, two mechanisms
-------------------------
Font family, point size and the cairo test read the PDF content stream directly
with the standard library, so they run anywhere. The collision and off-canvas
tests need glyph-level geometry, which means PyMuPDF; they are skipped with a
notice when it is absent rather than failing the run. Do not read a pass as
covering geometry unless the geometry line says it ran.

How the cairo check works
------------------------
Where R was built without cairo's FreeType interface, cairo_pdf() rounds every
glyph advance to a whole point and then emits a TJ offset after each glyph to
nudge it back:

    cairo      [(n)56( )28(=)84( )27(8)]TJ     <- an offset after every glyph
    svglite    (n = 8)Tj                       <- one string, font widths used

Real kerning is sparse (Arial kerns maybe one pair in a word); cairo's
corrections are dense, roughly one per glyph. The ratio separates them cleanly.

Why the collision check exists
------------------------------
Figure scripts set type in absolute POINTS but position some labels in DATA
units. Those two systems agree at exactly one figure height: shrink the canvas
and fixed-size text grows relative to the panel until labels sit on each other.
That is how "LoF" landed on "lower 2.5%" when a panel was cut from 6.6 x 5.4 in
to 3.5 x 1.5 in. The render succeeds, so nothing in R reports it.
"""

from __future__ import annotations

import argparse
import collections
import itertools
import math
import re
import sys
import zlib
from pathlib import Path

try:
    import fitz  # PyMuPDF, for the geometry half only
except ImportError:
    fitz = None

TEXT_BLOCK = re.compile(rb"BT(.*?)ET", re.S)
# Ops are matched in stream order: one BT..ET block can hold several Tm/Tf pairs.
OP = re.compile(
    rb"(?P<tm>(?P<a>-?[\d.]+)\s+(?P<b>-?[\d.]+)\s+(?P<c>-?[\d.]+)\s+(?P<d>-?[\d.]+)"
    rb"\s+-?[\d.]+\s+-?[\d.]+\s+Tm)"
    rb"|(?P<tf>/\S+\s+(?P<size>[\d.]+)\s+Tf)"
    rb"|(?P<tj>\((?:\\.|[^)\\])*\)\s*Tj)"
    rb"|(?P<tjarr>\[(?:\\.|[^\]\\])*\]\s*TJ)",
    re.S,
)
STR_IN_ARRAY = re.compile(rb"\((?:\\.|[^)\\])*\)")
ADJ_IN_ARRAY = re.compile(rb"\)\s*(-?[\d.]+)\s*[\(\]]")
BASEFONT = re.compile(rb"/BaseFont\s*/(?:[A-Z]{6}\+)?([^\s/>\]]+)")

# Adjustments per inter-glyph gap above which cairo rounding is implied.
# Measured over matched pairs of the same figure written both ways:
#   svglite + rsvg   3%, 15%, 20%, 36%, 43%, 44%     (label-poor panels sit high)
#   cairo_pdf        77%, 95%, 100%, 100%            (it nudges essentially every gap)
# 0.7 sits in the empty band between the two, with margin on both sides.
CAIRO_DENSITY = 0.7
MIN_GAPS = 20        # below this the ratio is too noisy to judge (a 6-glyph label
                     # with one real kern already reads as 20%)

# Fractions of the font size, for Latin text set in Arial. A span's PDF bounding
# box spans the font's full ascender-to-descender box (tall enough to clear
# accents on every glyph the font can set), so adjacent labels read as
# overlapping when their ink is comfortably clear. These bound the ink that is
# actually on the page, chosen per span from the characters it contains: "LoF"
# reaches cap height and stops at the baseline, "lower 2.5%" starts at x-height
# and also stops at the baseline, and only a span with g/j/p/q/y drops below it.
CAP_HEIGHT = 0.73
X_HEIGHT = 0.52
DESCENDER = 0.21
TALL_CHARS = set("bdfhklt0123456789%$#@&/\\|()[]{}!?\"'") | set("ABCDEFGHIJKLMNOPQRSTUVWXYZ")
DESCENDING_CHARS = set("gjpqy(),;[]{}/\\|@$_")
MIN_OVERLAP_PT = 0.4  # ignore hairline touches; below this nothing is visible


def content(raw: bytes) -> bytes:
    """Concatenate every decompressed content stream in the file."""
    out = []
    for m in re.finditer(rb"stream\r?\n(.*?)endstream", raw, re.S):
        chunk = m.group(1)
        try:
            out.append(zlib.decompress(chunk))
        except zlib.error:
            out.append(chunk)
    return b"".join(out)


def scan(stream: bytes):
    """Walk text blocks in order, tracking the live text matrix and font.

    Returns (Counter of point size -> n runs, n adjustments, n inter-glyph gaps).
    """
    sizes: collections.Counter = collections.Counter()
    adjustments = gaps = 0
    for block in TEXT_BLOCK.findall(stream):
        scale, size = 1.0, 0.0
        for m in OP.finditer(block):
            if m.group("tm"):
                a, b, c, d = (float(m.group(g)) for g in ("a", "b", "c", "d"))
                scale = math.sqrt(abs(a * d - b * c))
            elif m.group("tf"):
                size = float(m.group("size"))
            elif m.group("tj"):
                sizes[round(size * scale, 2)] += 1
            elif m.group("tjarr"):
                sizes[round(size * scale, 2)] += 1
                arr = m.group("tjarr")
                glyphs = sum(len(s) - 2 for s in STR_IN_ARRAY.findall(arr))
                adjustments += len(ADJ_IN_ARRAY.findall(arr))
                gaps += max(0, glyphs - 1)
    return sizes, adjustments, gaps


def ink_spans(page):
    """Text spans with bounding boxes tightened to their visible ink.

    Rotated spans are returned with ``horizontal=False`` and their raw bounding
    box. The overlap test does not apply to them: a rotated label's box is the
    axis-aligned box around slanted glyphs, so two 45-degree axis labels overlap
    as rectangles while their ink never touches. Reporting those would be a
    false alarm.
    """
    out = []
    for block in page.get_text("dict")["blocks"]:
        for line in block.get("lines", []):
            horizontal = abs(line.get("dir", (1, 0))[1]) < 1e-6
            for span in line["spans"]:
                text = span["text"].strip()
                if not text:
                    continue
                x0, y0, x1, y1 = span["bbox"]
                size = span["size"]
                if horizontal:
                    baseline = span["origin"][1]
                    above = CAP_HEIGHT if TALL_CHARS & set(text) else X_HEIGHT
                    below = DESCENDER if DESCENDING_CHARS & set(text) else 0.0
                    rect = fitz.Rect(x0, baseline - above * size,
                                     x1, baseline + below * size)
                else:
                    rect = fitz.Rect(x0, y0, x1, y1)
                out.append({"text": text, "rect": rect, "horizontal": horizontal})
    return out


def overlaps(a, b) -> bool:
    hit = a & b
    return hit.width > MIN_OVERLAP_PT and hit.height > MIN_OVERLAP_PT


def geometry(path: Path):
    """Collision and off-canvas problems across every page.

    Returns (problems, n_spans, n_rotated). The stdlib half reads the whole
    file, so this reads every page too rather than only the first: a script
    whose two halves disagree about what they examined is worse than one that
    is merely incomplete.
    """
    problems = []
    n_spans = n_rotated = 0
    doc = fitz.open(path)
    for page in doc:
        spans = ink_spans(page)
        width, height = page.rect.width, page.rect.height
        flat = [s for s in spans if s["horizontal"]]
        n_spans += len(spans)
        n_rotated += len(spans) - len(flat)

        seen = set()
        for a, b in itertools.combinations(flat, 2):
            pair = (a["text"], b["text"])
            if pair not in seen and overlaps(a["rect"], b["rect"]):
                seen.add(pair)
                problems.append(f"labels overlap: {a['text']!r} / {b['text']!r}")

        for s in spans:
            r = s["rect"]
            if r.x0 < -0.5 or r.y0 < -0.5 or r.x1 > width + 0.5 or r.y1 > height + 0.5:
                problems.append(f"label runs off the canvas: {s['text']!r}")
    return problems, n_spans, n_rotated


def check(path: Path, min_pt: float, family: str | None) -> bool:
    """Run every check on one PDF, print the report, return True if it passes."""
    raw = path.read_bytes()
    sizes, adjustments, gaps = scan(content(raw))
    fonts = sorted({m.decode("latin1") for m in BASEFONT.findall(raw)})
    density = adjustments / gaps if gaps else 0.0

    problems = []
    if not fonts:
        problems.append("no font embedded — the printer will substitute one")
    if family:
        stray = [f for f in fonts if family.lower() not in f.lower()]
        if stray:
            problems.append(f"font outside '{family}': {', '.join(stray)}"
                            "  (fontconfig substituted; try fc-cache -f)")
    small = [s for s in sizes if s < min_pt - 0.01]
    if small:
        problems.append(f"text below {min_pt:g}pt: " + ", ".join(f"{s:g}" for s in sorted(small)))
    if gaps >= MIN_GAPS and density > CAIRO_DENSITY:
        problems.append(f"{density:.0%} of glyph gaps carry a position fix — advances were "
                        "rounded to whole points (cairo_pdf). Rewrite via svglite + rsvg-convert.")

    if fitz is None:
        geom_note = "SKIPPED — PyMuPDF not installed (pip install pymupdf)"
    else:
        geom_problems, n_spans, n_rotated = geometry(path)
        problems += geom_problems
        geom_note = f"{n_spans} labels checked"
        if n_rotated:
            geom_note += f" ({n_rotated} rotated, not overlap-checked)"

    ok = not problems
    print(f"{path}  {'PASS' if ok else 'FAIL'}")
    print(f"  fonts     : {', '.join(fonts) or '(none)'}")
    print("  sizes     : "
          + (", ".join(f"{s:g}pt x{n}" for s, n in sorted(sizes.items())) or "(no text)"))
    print(f"  nudges    : {adjustments}/{gaps} gaps ({density:.0%})"
          + (f"  [only {gaps} gaps, too little text to judge]" if gaps < MIN_GAPS else ""))
    print(f"  geometry  : {geom_note}")
    for p in problems:
        print(f"  FAIL  {p}")
    return ok


def main() -> int:
    ap = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    ap.add_argument("pdfs", nargs="+", type=Path)
    # --floor is the spelling the LABEL-Seq build scripts already pass.
    ap.add_argument("--min-pt", "--floor", type=float, default=4.0, dest="min_pt",
                    help="fail if any text is set below this (default 4)")
    ap.add_argument("--family", default=None,
                    help="fail if any embedded font is outside this family, e.g. Arial")
    args = ap.parse_args()

    failed = 0
    for pdf in args.pdfs:
        if not pdf.exists():
            print(f"{pdf}  FAIL  no such file")
            failed += 1
            continue
        failed += not check(pdf, args.min_pt, args.family)

    n = len(args.pdfs)
    print(f"\n{n - failed}/{n} figures pass.")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
