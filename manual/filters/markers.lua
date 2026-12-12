-- markers.lua: the numbered list that goes with an annotated screenshot, in
-- the PDF. The list is written once, as a Markdown ordered list inside a
-- ::: {.markers} div (R/markers.R writes it from the same table as the
-- markers on the image). On the web, manual.scss draws its numbers as blue
-- discs; in the PDF, this filter sets the list's numbering to the same disc
-- (rm-marker in rm-header.typ). The list stays a list, so the tagged PDF
-- marks it as one.
if not FORMAT:match("typst") then
  return {}
end

-- An annotated screenshot and its list come in a ::: {.rm-shot} div
-- (R/markers.R); in the PDF the div becomes a block that does not break,
-- so the image and its list stay on the same page (MANUAL_SPEC.md Section
-- 12.1). Divs are filtered from the inside out, so the list inside is
-- handled first.
return {
  {
    Div = function(div)
      if div.classes:includes("rm-shot") then
        local out = pandoc.List({ pandoc.RawBlock("typst", "#block(breakable: false, width: 100%)[") })
        out:extend(div.content)
        out:insert(pandoc.RawBlock("typst", "]"))
        return out
      end
      if div.classes:includes("markers") then
        local out = pandoc.List({
          pandoc.RawBlock("typst", "#[#set enum(numbering: n => rm-marker(n), body-indent: 0.7em, spacing: 0.9em)")
        })
        out:extend(div.content)
        out:insert(pandoc.RawBlock("typst", "]"))
        return out
      end
    end
  }
}
