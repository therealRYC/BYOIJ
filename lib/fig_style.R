# fig_style.R — publication panel geometry, type scale, and palettes
#
# Canonical copy lives in ~/.claude/skills/figure-typography/assets/fig_style.R.
# COPY THIS FILE INTO THE PROJECT (scripts/fig_style.R) and source it from there,
# so the figures stay reproducible for anyone who does not have ~/.claude.
#
#   source(here::here("scripts", "fig_style.R"))
#
# Target: panels that drop onto US Letter (8.5 x 11 in) with 1 in margins,
# i.e. a 6.5 x 9.0 in live area. Type is set in real points and must survive
# to print at 100% scale.

suppressPackageStartupMessages({
  library(ggplot2)
  library(grid)
})

# ---------------------------------------------------------------------------
# 1. Page geometry (inches)
# ---------------------------------------------------------------------------
# 8.5 - 2*1.0 = 6.5 wide; 11 - 2*1.0 = 9.0 tall.
PAGE <- list(
  full = 6.500, # one panel spanning the text column
  half = 3.250, # two side by side; the gutter comes from plot.margin
  third = 2.167, # three across — expect to drop to the 4 pt annotation floor
  two_thirds = 4.333,
  max_h = 9.000 # a taller figure cannot fit on one page
)

#' Resolve a panel width keyword (or a literal number) to inches.
panel_width <- function(width = "full") {
  if (is.numeric(width)) {
    return(width)
  }
  width <- match.arg(width, names(PAGE))
  PAGE[[width]]
}

# ---------------------------------------------------------------------------
# 2. Type scale (points)
# ---------------------------------------------------------------------------
# PT_FLOOR is a hard floor, not a suggestion. 4 pt is below the 5 pt minimum
# that Nature/Cell/Science state for final printed size — reserve it for dense
# in-panel annotation (n =, significance marks, point labels) and never use it
# for an axis title, legend, or anything a reader must find rather than read.
PT_FLOOR <- 4

TYPE <- list(
  full = list(
    axis_text = 6, axis_title = 8, title = 8, legend_text = 7,
    legend_title = 7, strip = 8, tag = 8, annotation = 5
  ),
  half = list(
    axis_text = 5, axis_title = 6, title = 6, legend_text = 5,
    legend_title = 5, strip = 6, tag = 8, annotation = 4
  )
)
TYPE$third <- TYPE$half
TYPE$two_thirds <- TYPE$full

#' Points -> millimetres, for geom_text()/geom_label()/annotate("text").
#'
#' ggplot2 sizes text geoms in MILLIMETRES while themes size text in POINTS.
#' geom_text(size = 4) is therefore ~11.4 pt, not 4 pt. Always wrap:
#' geom_text(size = pt_mm(5)).
#'
#' @param pt Size in points.
#' @return Size in millimetres, for the `size` aesthetic of a text geom.
pt_mm <- function(pt) {
  if (any(pt < PT_FLOOR)) {
    stop(sprintf("%.1f pt is below the %d pt floor", min(pt), PT_FLOOR), call. = FALSE)
  }
  pt / ggplot2::.pt # .pt = 2.845276 pt per mm
}

#' cex multiplier needed to hit a target point size on a base-graphics device.
#'
#' corrplot, and base graphics generally, size text with `cex`, a MULTIPLIER of
#' the device pointsize (12 by default on pdf()/svglite()), not a point size.
#' corrplot(tl.cex = 0.5) on a 12 pt device is 6 pt.
#'
#' @param pt Target size in points.
#' @param device_ps Device pointsize; 12 unless pdf(pointsize=) was overridden.
cex_for_pt <- function(pt, device_ps = 12) {
  if (any(pt < PT_FLOOR)) {
    stop(sprintf("%.1f pt is below the %d pt floor", min(pt), PT_FLOOR), call. = FALSE)
  }
  pt / device_ps
}

# ---------------------------------------------------------------------------
# 3. Theme
# ---------------------------------------------------------------------------
#' Publication panel theme, sized for a target panel width.
#'
#' Descends from themeRYC (241223_Antipsychotic_Receptor_Profiling_Clean.Rmd):
#' no panel background, no grid, hairline axis lines drawn only on the left and
#' bottom. Line weight 0.3525 pt = 0.125 mm, which is a hair above the 0.25 pt
#' minimum stroke most journals will accept.
#'
#' @param width "full", "half", "third", "two_thirds", or a width in inches
#'   (numeric widths <= 4 in get the compact scale).
#' @param base_family Font family. Must resolve — see assert_family().
#' @param grid Draw a light horizontal grid (useful for dot plots).
#' @return A ggplot2 theme object.
theme_pub <- function(width = "full", base_family = "Arial", grid = FALSE) {
  key <- if (is.numeric(width)) {
    (if (width <= 4) "half" else "full")
  } else {
    match.arg(
      width, c("full", "half", "third", "two_thirds")
    )
  }
  s <- TYPE[[key]]
  hairline <- 0.3525

  th <- theme_bw(base_family = base_family) +
    theme(
      text = element_text(family = base_family, colour = "black"),
      axis.text = element_text(size = s$axis_text, colour = "black"),
      axis.title = element_text(size = s$axis_title, colour = "black"),
      plot.title = element_text(size = s$title, colour = "black", hjust = 0),
      plot.subtitle = element_text(size = s$axis_title, colour = "black", hjust = 0),
      legend.text = element_text(size = s$legend_text),
      legend.title = element_text(size = s$legend_title),
      strip.text = element_text(
        size = s$strip, colour = "black",
        margin = margin(2, 2, 2, 2, "pt")
      ),
      strip.background = element_blank(),
      plot.tag = element_text(size = s$tag, face = "bold", colour = "black"),
      # Panel letters sit at the top-left corner of the panel, not floating.
      plot.tag.position = "topleft",
      rect = element_blank(),
      panel.background = element_blank(),
      plot.background = element_blank(),
      panel.border = element_blank(),
      legend.background = element_blank(),
      legend.key = element_blank(),
      panel.grid.minor = element_blank(),
      panel.grid.major = if (grid) {
        element_line(colour = "grey92", linewidth = 0.2)
      } else {
        element_blank()
      },
      axis.line.x.bottom = element_line(
        colour = "black", linewidth = hairline,
        lineend = "round"
      ),
      axis.line.y.left = element_line(
        colour = "black", linewidth = hairline,
        lineend = "round"
      ),
      axis.ticks = element_line(
        colour = "black", linewidth = hairline,
        lineend = "round"
      ),
      axis.ticks.length = unit(2, "pt"),

      # Keep the default 5.5 pt margin: two half-width panels placed edge to
      # edge then carry ~0.15 in of real gutter between their axis labels.
      plot.margin = margin(5.5, 5.5, 5.5, 5.5, "pt"),
      legend.key.size = unit(if (key == "full") 8 else 6, "pt"),
      legend.margin = margin(0, 0, 0, 2, "pt"),
      legend.box.spacing = unit(3, "pt")
    )
  if (grid) th <- th + theme(panel.grid.major.x = element_blank())
  th
}

# ---------------------------------------------------------------------------
# 4. Palettes
# ---------------------------------------------------------------------------
# Literal hex, resolved once from yarrr::piratepal() 0.1.14 so the palettes
# travel without yarrr installed. Provenance is in the comment on each line.
# Values are 8-digit #RRGGBBFF (opaque); R accepts the trailing alpha pair.

#' The discrete palette. Ordering matches the 241223_* figures, and this order
#' is the default everywhere: orange, sky, brown, teal, slate. There is no
#' alternate ordering to choose between.
col_RYC1 <- c(
  "#ED4C1CFF", # nemo[2]           orange
  "#5AC2F1FF", # nemo[4]           sky
  "#9C7E70FF", # nemo[3]           brown
  "#11776CFF", # nemo[5]           teal
  "#3F516AFF", # usualsuspects[3]  slate
  "#EAAE9DFF", # usualsuspects[7]  blush
  "#4D709CFF", # eternal[5]        steel blue
  "#E7695DFF", # info[1]           coral
  "#6B8993FF", # info[2]           grey blue
  "#9ED9BFFF", # ipod[4]           mint
  "#E8B762FF", # decision[2]       gold
  "#358359FF", # info2[8]          green
  "#6351A0FF" # pony[5]           violet
)

#' As col_RYC1 but with usualsuspects[5] crimson inserted at position 5.
col_RYC <- c(col_RYC1[1:4], "#E83B41FF", col_RYC1[5:13])

#' 61 colours (basel, cars, xmen, nemo, bugs, info, info2, up concatenated).
#' For labelling many small groups only. Beyond ~8 categories hue stops being
#' readable; use it for a lookup key, not for a legend a reader must decode.
col_RYC_wide <- c(
  "#0C5BB0FF", "#EE0011FF", "#15983DFF", "#EC579AFF", "#FA6B09FF", "#149BEDFF",
  "#A1C720FF", "#FEC10BFF", "#16A08CFF", "#9A703EFF", "#E7B08FFF", "#884C49FF",
  "#E0363AFF", "#6A1D1AFF", "#9DDAE6FF", "#026CCBFF", "#F51E02FF", "#05B102FF",
  "#FB9F53FF", "#9B9B9BFF", "#FB82BEFF", "#BA6222FF", "#EEC229FF", "#FBCF35FF",
  "#ED4C1CFF", "#9C7E70FF", "#5AC2F1FF", "#11776CFF", "#667840FF", "#BAD6A8FF",
  "#85C7C1FF", "#A59A6BFF", "#67553FFF", "#E7695DFF", "#6B8993FF", "#F6F0D4FF",
  "#95CE8AFF", "#D2D2D2FF", "#94D4D4FF", "#969696FF", "#F1F3E8FF", "#88775FFF",
  "#006A40FF", "#F08892FF", "#75B41EFF", "#95828DFF", "#708C98FF", "#8AB8CFFF",
  "#007E7FFF", "#358359FF", "#8BA1BCFF", "#5A5895FF", "#F2990CFF", "#5A5895FF",
  "#E5BA3AFF", "#D86C4FFF", "#5F8CF4FF", "#DCD6FCFF", "#E27A48FF", "#605646FF",
  "#434159FF"
)

# --- continuous / diverging anchors -----------------------------------------
col_RYC_cont <- c("#D57A6DFF", "#E8B762FF", "#9CCDDFFF", "#525052FF") # decision[1:4]
col_redblue <- c("#2F86FFFF", "#F1F3E8FF", "#DE0012FF") # southpark[1], info[8], southpark[3]
col_grnprp_binary <- c("#16A08CFF", "#8E0152") # basel[9], magenta
col_grnprp_tri <- c("#16A08CFF", "#ECF1F4FF", "#8E0152") # + pony[6] midpoint
col_tangrn <- c("#BA9570FF", "#F1F3E8FF", "#16A08CFF") # decision[6], info[8], basel[9]

#' Expand a diverging anchor triple to n steps.
ramp <- function(anchors, n = 11) grDevices::colorRampPalette(anchors)(n)

col_grnprp_cont <- ramp(col_grnprp_tri, 11)

# --- ggplot scales -----------------------------------------------------------
#' Discrete fill/colour scale using the project palette.
#'
#' Always col_RYC1, in its native order. There is deliberately no argument to
#' swap the ordering: a figure's colours should not depend on a flag someone
#' remembered to pass.
scale_fill_ryc <- function(...) {
  scale_fill_manual(..., values = col_RYC1)
}
scale_colour_ryc <- function(...) {
  scale_colour_manual(..., values = col_RYC1)
}
scale_color_ryc <- scale_colour_ryc

# --- diverging and one-sided colour ------------------------------------------
# `anchors` is deliberately REQUIRED everywhere below. Which palette suits a
# quantity is a judgement about the science, so it gets spelled out at the call
# site rather than guessed from a variable name. The conventions live in
# SKILL.md §3: correlations red/blue (red positive), log2 fold change
# green/purple, green/brown reserved.

#' Colours for a quantity, using one arm or both depending on the data.
#'
#' Only spend both arms of a diverging palette when the values actually cross
#' the midpoint. A ramp that runs green -> cream -> magenta over pKi values of
#' 5 to 10 puts cream at 7.5, which invites the reader to read a crossing point
#' that does not exist.
#'
#' When the values do cross, the arms are split in proportion to how much of the
#' range sits either side, so the midpoint colour lands exactly on `midpoint`
#' rather than halfway along the scale bar.
#'
#' @param x The values being coloured (or any vector whose range covers them).
#' @param anchors Length-3 c(low, mid, high). Required.
#' @param n Number of colours to return.
#' @param midpoint The value the middle anchor should land on.
#' @return A character vector of n colours, low to high.
div_colors <- function(x, anchors, n = 101, midpoint = 0) {
  if (length(anchors) != 3) {
    stop("anchors must be c(low, mid, high)", call. = FALSE)
  }
  x <- x[is.finite(x)]
  if (!length(x)) stop("x has no finite values", call. = FALSE)
  r <- range(x)
  lo <- grDevices::colorRampPalette(anchors[1:2])
  hi <- grDevices::colorRampPalette(anchors[2:3])

  if (r[1] >= midpoint) {
    return(hi(n))
  } # never goes below: upper arm only
  if (r[2] <= midpoint) {
    return(lo(n))
  } # never goes above: lower arm only

  # Straddles the midpoint. Give each arm its share of the range, and clamp so
  # a range that barely crosses still gets at least one step on the short side.
  n_low <- min(max(round(n * (midpoint - r[1]) / (r[2] - r[1])), 1L), n - 1L)
  c(lo(n_low), hi(n - n_low + 1L)[-1]) # drop the duplicated midpoint colour
}

#' Breaks matching div_colors(), for pheatmap (which wants length(colour) + 1).
div_breaks <- function(x, n = 101) {
  r <- range(x[is.finite(x)])
  seq(r[1], r[2], length.out = n + 1L)
}

#' Continuous ggplot scales following the same one-arm/two-arm rule.
#'
#' Pass the values so the scale can see whether they cross the midpoint:
#'   scale_fill_div(d$log2fc, col_grnprp_tri)
scale_fill_div <- function(x, anchors, ..., midpoint = 0, n = 101) {
  scale_fill_gradientn(...,
    colours = div_colors(x, anchors, n = n, midpoint = midpoint),
    limits = range(x[is.finite(x)])
  )
}
scale_colour_div <- function(x, anchors, ..., midpoint = 0, n = 101) {
  scale_colour_gradientn(...,
    colours = div_colors(x, anchors, n = n, midpoint = midpoint),
    limits = range(x[is.finite(x)])
  )
}
scale_color_div <- scale_colour_div

#' Add patchwork panel letters at the project size.
#'
#' Takes the assembled composite and returns it tagged:
#'
#'   fig <- tag_panels((p1 | p2) / p3)
#'
#' Two separate traps, which is why this takes the figure rather than being
#' added to it:
#'
#' 1. patchwork draws tags at the COMPOSITE level, so they never inherit
#'    plot.tag from the sub-plots' theme_pub(). A bare
#'    plot_annotation(tag_levels = "A") falls back to theme_grey()'s 13.2 pt
#'    PLAIN — wrong size, wrong weight, no warning.
#' 2. plot_annotation(theme = ...) does not reach panels made by
#'    wrap_elements() (a pheatmap gtable, say); those keep their own default
#'    theme, so one tag lands at 8 pt and its neighbour at 13.2 pt. Only
#'    patchwork's `&` operator propagates a theme to every patch.
#'
#' @param fig An assembled patchwork composite.
#' @param tag_levels Passed to patchwork::plot_annotation ("A", "a", "1", ...).
#' @param size Tag size in points.
#' @param family Font family.
#' @return The composite with tags applied.
tag_panels <- function(fig, tag_levels = "A", size = 8, family = "Arial", ...) {
  if (!requireNamespace("patchwork", quietly = TRUE)) {
    stop("patchwork not installed", call. = FALSE)
  }
  # `&` binds looser than `+`, so this is (fig + annotation) & theme.
  fig + patchwork::plot_annotation(tag_levels = tag_levels, ...) &
    theme(
      plot.tag = element_text(
        size = size, face = "bold",
        family = family, colour = "black"
      ),
      plot.tag.position = "topleft"
    )
}

#' Preview a palette as swatches (successor to showcolors()).
show_palette <- function(cols, labels = TRUE) {
  d <- data.frame(i = seq_along(cols), col = cols)
  g <- ggplot(d, aes(x = i, y = 1, fill = factor(i))) +
    geom_tile() +
    scale_fill_manual(values = cols) +
    theme_void() +
    theme(legend.position = "none")
  if (labels) g <- g + geom_text(aes(label = i), size = pt_mm(5), colour = "white")
  g
}

# ---------------------------------------------------------------------------
# 5. Font toolchain
# ---------------------------------------------------------------------------
#' Report whether this machine can write small type correctly. Run once per
#' machine before trusting anything below ~8 pt.
check_font_toolchain <- function(family = "Arial", verbose = TRUE) {
  out <- list(
    cairoFT = nzchar(grSoftVersion()[["cairoFT"]]),
    svglite = requireNamespace("svglite", quietly = TRUE),
    rsvg_convert = nzchar(Sys.which("rsvg-convert")),
    family = tryCatch(
      {
        assert_family(family)
        TRUE
      },
      error = function(e) FALSE
    )
  )
  if (verbose) {
    msg <- c(
      cairoFT      = "cairo has FreeType (cairo_pdf would be safe; FALSE is the common case)",
      svglite      = "svglite installed             [install.packages('svglite')]",
      rsvg_convert = "rsvg-convert on PATH          [sudo apt install librsvg2-bin]",
      family       = sprintf("'%s' resolves to itself     [install to ~/.local/share/fonts; fc-cache -f]", family)
    )
    for (k in names(out)) {
      cat(sprintf("  %-5s  %s\n", if (out[[k]]) "OK" else "FAIL", msg[[k]]))
    }
    if (!out$svglite || !out$rsvg_convert) {
      cat("\n  save_panel() will STOP rather than fall back to cairo_pdf.\n")
    }
  }
  invisible(out)
}

#' Stop unless `family` resolves to a file that really belongs to it.
#'
#' fontconfig substitutes silently on a miss (usually DejaVu Sans), so a figure
#' renders in the wrong face without any warning. A miss comes in two kinds:
#'
#' - Installed but outranked. fontconfig 2.18's generic-family matching ranks
#'   Arial below DejaVu Sans even when Arial is asked for by name: fc-list shows
#'   it, fc-match returns DejaVu, and fc-cache -f does not help. Handled here:
#'   the family's installed files go into systemfonts' own store (systemfonts
#'   >= 1.1.0), which match_fonts(), svglite (PDF metrics) and ragg (PNG preview)
#'   all search before fontconfig. Nothing on disk changes; it lasts for the R
#'   session.
#' - Not installed. Stops, saying where the font goes.
#'
#' rsvg-convert matches fonts through its own fontconfig, so still read the
#' embedded font back out of the PDF (check_panel.py --family).
assert_family <- function(family = "Arial") {
  resolved_family <- function() {
    known <- systemfonts::system_fonts()
    known$family[match(systemfonts::match_fonts(family)$path, known$path)]
  }
  if (identical(resolved_family(), family)) {
    return(invisible(TRUE))
  }
  known <- systemfonts::system_fonts()
  files <- unique(known$path[known$family %in% family])
  if (length(files) && exists("add_fonts", envir = asNamespace("systemfonts"))) {
    systemfonts::add_fonts(files)
    if (identical(resolved_family(), family)) {
      message(sprintf(
        "assert_family: fontconfig ranked another face above '%s'; using its %d installed file(s) directly.",
        family, length(files)
      ))
      return(invisible(TRUE))
    }
  }
  why <- if (length(files)) {
    "fontconfig outranks it, and systemfonts could not take its files directly (needs systemfonts >= 1.1.0)."
  } else {
    "it is not installed. Put its .ttf files in ~/.local/share/fonts (on WSL, copy them from /mnt/c/Windows/Fonts) and run fc-cache -f."
  }
  stop(sprintf(
    "font '%s' resolved to '%s' (%s): %s",
    family, resolved_family(), systemfonts::match_fonts(family)$path, why
  ), call. = FALSE)
}

# ---------------------------------------------------------------------------
# 6. Writing the panel
# ---------------------------------------------------------------------------
#' Write a panel to PDF at true glyph metrics, sized to the page grid.
#'
#' Routes through svglite then rsvg-convert. cairo_pdf() is NOT used: where R
#' was built without cairo's FreeType interface (grSoftVersion()[["cairoFT"]]
#' == ""), it rounds every glyph advance to a whole point, a flat +/-0.5 pt
#' error that is invisible at 12 pt and wrecks 4-6 pt type. This function stops
#' rather than falling back, because the silent fallback is why the bug recurs.
#'
#' @param x A ggplot object, a grob/gtable (e.g. pheatmap(...)$gtable), or a
#'   zero-argument function that draws (e.g. \(){corrplot(m)}).
#' @param file Output path; ".pdf" is appended if absent.
#' @param width "full"/"half"/"third"/"two_thirds" or inches.
#' @param height Height in inches. Must not exceed PAGE$max_h.
#' @param family Font family to assert before drawing.
#' @param preview Also write a 600 dpi PNG next to the PDF (needs ragg).
#' @return The PDF path, invisibly.
save_panel <- function(x, file, width = "full", height = 4, family = "Arial",
                       preview = TRUE) {
  w <- panel_width(width)
  if (height > PAGE$max_h) {
    stop(sprintf("height %.2f in exceeds the %.2f in live page height", height, PAGE$max_h),
      call. = FALSE
    )
  }
  if (!requireNamespace("svglite", quietly = TRUE)) {
    stop("svglite not installed — install.packages('svglite'). Refusing to fall back to cairo_pdf.",
      call. = FALSE
    )
  }
  if (!nzchar(Sys.which("rsvg-convert"))) {
    stop("rsvg-convert not on PATH — sudo apt install librsvg2-bin. Refusing to fall back to cairo_pdf.",
      call. = FALSE
    )
  }
  assert_family(family)

  if (!grepl("\\.pdf$", file)) file <- paste0(file, ".pdf")
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)

  draw <- function() {
    if (is.function(x)) {
      x()
    } else if (inherits(x, "ggplot")) {
      print(x)
    } else if (inherits(x, c("gtable", "grob", "gTree"))) {
      grid.newpage()
      grid.draw(x)
    } else {
      stop("save_panel(): x must be a ggplot, a grob/gtable, or a function", call. = FALSE)
    }
  }

  svg <- tempfile(fileext = ".svg")
  on.exit(unlink(svg), add = TRUE)
  svglite::svglite(svg, width = w, height = height, bg = "white")
  draw()
  dev.off()

  st <- system2(
    "rsvg-convert",
    c("--format=pdf", "--output", shQuote(file), shQuote(svg))
  )
  if (st != 0) stop("rsvg-convert failed (status ", st, ")", call. = FALSE)

  if (preview && requireNamespace("ragg", quietly = TRUE)) {
    ragg::agg_png(sub("\\.pdf$", ".png", file),
      width = w, height = height,
      units = "in", res = 600, background = "white"
    )
    draw()
    dev.off()
  }
  message(sprintf("wrote %s (%.2f x %.2f in)", file, w, height))
  invisible(file)
}
