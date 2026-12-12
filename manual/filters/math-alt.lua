-- math-alt.lua: alt text for every equation in the PDF (MANUAL_SPEC.md,
-- Section 5). Under PDF/UA-1, Typst refuses to write a PDF with an equation
-- that has no alt text (D1, 2026-12-06), and Pandoc's Typst writer gives none.
--
-- An equation written as [$x^2$]{alt="x squared"} gets that alt text. A bare
-- equation gets its TeX source as alt text, which a screen reader can read
-- but which is not plain words; the chapters give each display equation its
-- own alt text. The web book needs no filter: MathML is read by screen
-- readers as it is.
if not FORMAT:match("typst") then
  return {}
end

local function typst_math(m)
  local out = pandoc.write(pandoc.Pandoc({ pandoc.Plain({ m }) }), "typst")
  return (out:gsub("%s+$", ""))
end

local function quote(s)
  return '"' .. s:gsub("\\", "\\\\"):gsub('"', '\\"'):gsub("\n", " ") .. '"'
end

local function with_alt(m, alt)
  -- A content block whose set rule gives this one equation its alt text
  -- (the semicolon ends the inline set rule)
  return pandoc.RawInline("typst",
    "#[#set math.equation(alt: " .. quote(alt) .. ");" .. typst_math(m) .. "]")
end

return {
  {
    Span = function(sp)
      local alt = sp.attributes["alt"]
      if alt and #sp.content == 1 and sp.content[1].t == "Math" then
        return with_alt(sp.content[1], alt)
      end
    end
  },
  {
    Math = function(m)
      return with_alt(m, m.text)
    end
  }
}
