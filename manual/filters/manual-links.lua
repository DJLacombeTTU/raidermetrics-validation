-- manual-links.lua: in the raidermetrics Quick Start Guide (MD-23; D5d), a
-- reference to a section of the user manual becomes a link to that section
-- on the manual's site, so that text written once for the manual (the quick
-- starts, the "Which analysis?" table, Chapter 23, the shared fragments)
-- reads correctly in the guide. Listed only in the guide's profiles
-- (_quarto-quick.yml, _quarto-quickpdf.yml), before Quarto's own filters,
-- so it sees the references before Quarto resolves them.
--
-- The list it reads, _guide_links.json at the project's root, is written by
-- R/guide.R (rm_guide_links_write(), from every guide chapter's setup):
--   local   the ids of the guide's own sections: a reference to one stays a
--           cross-reference
--   manual  for each id of the manual's web book: its address and the
--           link's text ("Section 4.3.4 of the manual", "Chapter 15 of the
--           manual", "Appendix A of the manual"), read from the rendered
--           manual, so the numbers are the manual's own
-- A reference that is in neither is left to Quarto, which then reports it
-- as unresolved, and the build check fails on its "?@sec-" text.

local links = nil

local function load()
  if links then return links end
  local dir = quarto.project.directory or "."
  local path = pandoc.path.join({ dir, "_guide_links.json" })
  local f = io.open(path, "r")
  if not f then
    error("manual-links.lua: " .. path .. " not found; it is written by R/guide.R when a guide chapter is knitted.")
  end
  local data = pandoc.json.decode(f:read("a"), false)
  f:close()
  local set = {}
  for _, id in ipairs(data["local"] or {}) do set[id] = true end
  links = { localids = set, manual = data["manual"] or {} }
  return links
end

function Cite(el)
  if #el.citations ~= 1 then return nil end
  local id = el.citations[1].id
  if not id:match("^sec%-") then return nil end
  local l = load()
  if l.localids[id] then return nil end
  local t = l.manual[id]
  if not t then return nil end
  return pandoc.Link(pandoc.Inlines(t.text), t.url, "", pandoc.Attr("", { "rm-manual-link" }))
end
