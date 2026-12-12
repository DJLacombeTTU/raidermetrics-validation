// rm-header.typ: the PDF's design definitions (MANUAL_SPEC.md, MD-17 and
// MD-21), included in the Typst header. The colors and fonts are those of
// _brand.yml; manual.scss is the web book's counterpart. The rules that must
// come after Quarto's page setup are in rm-body.typ.
#let rm-blue = rgb("#3E6DA9")
#let rm-gold = rgb("#E6AC40")
#let rm-red = rgb("#A6463F")
#let rm-darkblue = rgb("#2E5282")

// The three callouts in the settled colors, with Quarto's own icons. Quarto
// passes its default colors (note #0758E5, tip #00A047, warning #EB9113);
// they are mapped to the manual's blue, gold and red.
#let rm-callout-color(c) = {
  if c == rgb("#0758E5") { rm-blue } else if c == rgb("#00A047") { rm-gold } else if c == rgb("#EB9113") { rm-red } else { c }
}
#let callout(body: [], title: "Callout", background_color: rgb("#dddddd"), icon: none, icon_color: black, body_background_color: white) = {
  let c = rm-callout-color(icon_color)
  // The icon in the callout's color; the gold Tip's icon in a darker gold,
  // since gold is never used for text
  let ic = if c == rm-gold { c.darken(25%) } else { c }
  block(breakable: false, fill: c.lighten(85%), stroke: (left: 4pt + c, rest: 0.5pt + c), width: 100%, radius: 2pt,
    block(inset: 1pt, width: 100%, below: 0pt,
      block(fill: c.lighten(85%), width: 100%, inset: 8pt)[#if icon != none [#text(ic, weight: 900)[#icon] ]#text(weight: "bold")[#title]]) +
    if body != [] { block(inset: 1pt, width: 100%, block(fill: white, width: 100%, inset: 8pt, body)) })
}

// The numbered disc of an annotated screenshot's list: blue, with a gold
// ring and a white numeral, as the markers drawn on the screenshot
#let rm-marker(n) = box(baseline: 22%, circle(radius: 0.75em, fill: rm-blue, stroke: 1.4pt + rm-gold, inset: 0pt,
  align(center + horizon, text(fill: white, weight: "bold", size: 0.82em)[#n])))

// A results table in the style of jamovi's, the same rule as on the web:
// natural width, left-aligned, three horizontal rules, no lines between
// body rows. Cells are strings, so nothing in them is read as markup. The
// header row is a table header, so the tagged PDF marks its cells as headers.
#let rm-table(columns: 1, align: auto, header: (), rows: ()) = table(
  columns: columns,
  align: align,
  stroke: none,
  inset: (x: 0.55em, y: 0.32em),
  table.hline(stroke: 1pt),
  // Each header in a box, which does not break: headers stay on one line
  // (MANUAL_SPEC.md Section 12.1)
  table.header(..header.map(h => box(text(weight: "bold", h)))),
  table.hline(stroke: 0.6pt),
  ..rows,
  table.hline(stroke: 1pt),
)

// Numbers by chapter, as on the web (the owner's decision 2 on D3a): Figure
// 5.1, not Figure 9, and an equation (5.1), a table Table 5.1 when they are
// numbered. Typst applies a numbering function at the counter's own
// location, so the chapter is the figure's, in its caption and in a
// reference from another chapter alike. The appendices are lettered:
// render.ps1 sets rm-appendix when they start. Each chapter's heading resets
// the counters (rm-body.typ).
#let rm-appendix = state("rm-appendix", false)
#let rm-chapter-number() = {
  let c = counter(heading).get().first()
  if rm-appendix.get() { numbering("A", c) } else { str(c) }
}
#let rm-in-chapter(n) = rm-chapter-number() + "." + str(n)
#let equation-numbering = n => "(" + rm-in-chapter(n) + ")"

// A part of the book, as the web book's sidebar groups the chapters: an
// unnumbered first-level heading on a page of its own, which Typst does not
// count among the chapters. render.ps1 writes one call for each part: line
// of _quarto.yml, and one for the appendices. The title is set larger than a
// chapter's, through a show rule, since the heading's own rule sets its size.
#let rm-part(title) = [
  #show heading: set text(size: 1.6em)
  #heading(level: 1, numbering: none)[#title]
]
