// rm-body.typ: the PDF's design rules that must come after Quarto's page
// setup (MANUAL_SPEC.md, MD-21), included at the start of the body. Quarto's
// template sets justified paragraphs inside its page function, so a rule in
// the header cannot change them; a rule here, inside the body, does.

// Body text ragged-right, as on the web
#set par(justify: false)

#show heading: set text(fill: rm-blue)
// Each chapter starts a page, with a gold rule under its title: an accent,
// not text. Not wrapped in a block, since Typst refuses a page break inside
// a container
// The heading also restarts the chapter's figure, table and equation
// numbers (rm-header.typ, rm-in-chapter)
#show heading.where(level: 1): it => {
  pagebreak(weak: true)
  counter(figure.where(kind: "quarto-float-fig")).update(0)
  counter(figure.where(kind: "quarto-float-tbl")).update(0)
  counter(math.equation).update(0)
  it; v(-0.4em); line(length: 100%, stroke: 2pt + rm-gold); v(0.4em)
}
// Figures (and numbered tables) by chapter, as on the web
#set figure(numbering: rm-in-chapter)
// A reference to a chapter reads "Chapter 6", or "Appendix A" in the
// appendices, as on the web, not Typst's "Section 6"; references to
// sections keep "Section 4.3.4", as on the web. The Part titles are
// unnumbered and never referenced.
#show ref: it => {
  let el = it.element
  if el != none and el.func() == heading and el.level == 1 and el.numbering != none {
    let loc = el.location()
    let word = if rm-appendix.at(loc) { "Appendix" } else { "Chapter" }
    link(loc, word + " " + numbering(el.numbering, ..counter(heading).at(loc)))
  } else { it }
}
#show link: set text(fill: rm-blue)
#show raw.where(block: false): set text(fill: rm-darkblue)

// Results tables: left-aligned, the caption above in bold blue, as on the web
#show figure.where(kind: table): set align(left)
// A long results table may break across pages, so that it does not leave the
// page before it largely blank (D3g, the owner's decision on D3f-S5-17)
#show figure.where(kind: table): set block(breakable: true)
#show figure.caption.where(kind: table): set text(fill: rm-blue, weight: "bold")
#show figure.caption.where(kind: table): set align(left)
// Every caption left-aligned, as on the web (MANUAL_SPEC.md Section 12.1)
#show figure.caption: set align(left)
