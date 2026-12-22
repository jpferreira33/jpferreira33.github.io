-- Shortcodes {{< pubs group lang=xx limit=n >}} and {{< talks lang=xx limit=n >}}
-- They print the entries of _data/publications.yml and _data/talks.yml.
local S = pandoc.utils.stringify
local T = {
  en = { pdf="PDF", pre="Preprint", review="Under review", journal="Journal page", lang="en", other="Original in Spanish", cite="Cite (BibTeX)", slides="Slides", abstracts="Book of abstracts", page="Event page", listen="Listen", read="Read", collection="See the stories",
    m={"January","February","March","April","May","June","July","August","September","October","November","December"} },
  es = { pdf="PDF", pre="Preprint", review="En revisión", journal="Página de la revista", lang="es", other="Versión en inglés", cite="Citar (BibTeX)", slides="Presentación", abstracts="Libro de resúmenes", page="Página del evento", listen="Escuchar", read="Leer", collection="Ver las notas",
    m={"enero","febrero","marzo","abril","mayo","junio","julio","agosto","setiembre","octubre","noviembre","diciembre"} } }

local function load(name)
  local f = assert(io.open(quarto.project.directory .. "/_data/" .. name .. ".yml", "r"))
  local y = f:read("a"); f:close()
  return pandoc.read("---\n" .. y .. "\n---\n", "markdown-smart-citations-tex_math_dollars").meta[name]
end
local function opt(kw, k) local v = kw[k]; v = v and S(v) or ""; return v ~= "" and v or nil end
local function val(e, k) return e[k] and S(e[k]) or nil end

local function authors(s)
  local a, b = s:find("Ferreira, J. P.", 1, true)
  return pandoc.Inlines{ pandoc.Str(s:sub(1, a-1)), pandoc.Strong(pandoc.Str(s:sub(a, b))), pandoc.Str(s:sub(b+1)) }
end

local function bibtex(e)
  local g = val(e, "group")
  local kind = (g == "article" or g == "other") and "article" or (g == "preprint" and "misc" or "techreport")
  local where = kind == "article" and "journal" or (kind == "misc" and "howpublished" or "institution")
  local au = val(e, "authors"):gsub("%.,? & ", ". and "):gsub("%., (%u%l+), ", ". and %1, ")
  local L = { "@" .. kind .. "{" .. val(e, "key") .. ",", "  title = {" .. val(e, "title") .. "},", "  author = {" .. au .. "}," }
  local function add(k, v) if v then L[#L+1] = "  " .. k .. " = {" .. v .. "}," end end
  add(where, val(e, "journal")); add("volume", val(e, "volume")); add("pages", val(e, "pages")); add("year", val(e, "year"))
  add("doi", val(e, "doi"))
  if kind == "misc" then add("eprint", val(e, "arxiv")); add("archivePrefix", "arXiv") end
  if not val(e, "doi") then add("url", val(e, "pdf") or (val(e, "arxiv") and "https://arxiv.org/abs/" .. val(e, "arxiv"))) end
  L[#L+1] = "}"
  return table.concat(L, "\n")
end

local function pub(e, t, html)
  local es = t.lang == "es"
  local doi, ax, pdf, url = val(e, "doi"), val(e, "arxiv"), val(e, "pdf"), val(e, "url")
  local other = val(e, "pdf_es") and (es and val(e, "pdf") or val(e, "pdf_es"))
  if es and val(e, "pdf_es") then pdf = val(e, "pdf_es") end
  local main = doi and "https://doi.org/" .. doi or (ax and "https://arxiv.org/abs/" .. ax) or pdf
  local title = pandoc.Str(es and val(e, "title_es") or val(e, "title"))
  local review = val(e, "group") == "review"
  local venue = review and pandoc.Inlines{ pandoc.Str(t.review) } or pandoc.Inlines{ pandoc.Emph(pandoc.Str(es and val(e, "journal_es") or val(e, "journal"))) }
  if val(e, "volume") then venue:insert(pandoc.Str(", " .. val(e, "volume"))) end
  if val(e, "pages") then venue:insert(pandoc.Str(", " .. val(e, "pages"))) end
  if not html then
    local p = authors(val(e, "authors")); p:insert(pandoc.Str(" (" .. val(e, "year") .. "). "))
    if review then p = authors(val(e, "authors")); p:insert(pandoc.Str(" ")) end
    p:insert(main and pandoc.Link(title, main) or title); p:insert(pandoc.Str(". ")); p:extend(venue); p:insert(pandoc.Str("."))
    if doi then p:insert(pandoc.Str(" doi:" .. doi)) elseif ax then p:insert(pandoc.Str(" arXiv:" .. ax)) end
    return pandoc.Para(p)
  end
  local by = authors(val(e, "authors")); by:insert(pandoc.Str(" ")); by:extend(venue)
  if not review then by:insert(pandoc.Str(", " .. val(e, "year"))) end
  local links = pandoc.Inlines{}
  local function add(txt, href) links:insert(pandoc.Link(txt, href)); links:insert(pandoc.Space()) end
  if doi then add("DOI", "https://doi.org/" .. doi) end
  if ax then add(t.pre, "https://arxiv.org/abs/" .. ax) end
  if pdf then add(t.pdf, pdf) end
  if other then add(t.other, other) end
  if url then add(t.journal, url) end
  local b = bibtex(e):gsub("&", "&amp;"):gsub("<", "&lt;")
  return pandoc.Div({
    pandoc.Div(pandoc.Plain(main and pandoc.Link(title, main) or title), {class="pub-title"}),
    pandoc.Div(pandoc.Plain(by), {class="pub-by"}),
    review and pandoc.Div({}) or pandoc.Div({ pandoc.Plain(links), pandoc.RawBlock("html", "<details><summary>" .. t.cite .. "</summary><pre>" .. b .. "</pre></details>") }, {class="pub-links"})
  }, {class="pub"})
end

local function talk(e, t, lang, html)
  local y, m = val(e, "date"):match("^(%d+)-?(%d*)$")
  local date = m ~= "" and (t.m[tonumber(m)] .. " " .. y) or y
  local title, url = pandoc.Str(val(e, "title")), val(e, "url")
  local where = val(e, "event") .. ". " .. val(e, "place_" .. lang)
  if not html then
    return pandoc.Para{ pandoc.Link(title, url), pandoc.Str(". " .. where .. ", " .. date .. ".") }
  end
  return pandoc.Div({
    pandoc.Div(pandoc.Plain(pandoc.Str(date)), {class="talk-date"}),
    pandoc.Div({ pandoc.Div(pandoc.Plain(pandoc.Link(title, url)), {class="pub-title"}),
      pandoc.Div(pandoc.Plain(pandoc.Str(where)), {class="pub-by"}),
      pandoc.Div(pandoc.Plain(pandoc.Link(t[val(e, "kind") or "slides"], url)), {class="pub-links"}) })
  }, {class="talk"})
end

local function list(entries, kw, keep, draw)
  local n, out = tonumber(opt(kw, "limit") or 999), pandoc.Blocks{}
  for _, e in ipairs(entries) do
    if #out < n and keep(e) then out:insert(draw(e)) end
  end
  return out
end

return {
  pubs = function(args, kw)
    local g, lang, html = args[1] and S(args[1]) or "all", opt(kw, "lang") or "en", quarto.doc.is_format("html")
    return list(load("publications"), kw, function(e) return g == "all" or S(e.group) == g end, function(e) return pub(e, T[lang], html) end)
  end,
  consulting = function(_, kw)
    local lang = opt(kw, "lang") or "en"
    local items = {}
    for _, e in ipairs(load("consulting")) do
      local role = val(e, "role_" .. lang)
      local p = pandoc.Inlines{ pandoc.Strong(pandoc.Str(val(e, lang))), pandoc.Str(" (" .. val(e, "year") .. "). ") }
      if role and role ~= "" then p:insert(pandoc.Str(role .. ". ")) end
      p:insert(pandoc.Emph(pandoc.Str(val(e, "client_" .. lang))))
      p:insert(pandoc.Str("."))
      items[#items+1] = { pandoc.Plain(p) }
    end
    return pandoc.Blocks{ pandoc.BulletList(items) }
  end,
  media = function(_, kw)
    local lang, html = opt(kw, "lang") or "en", quarto.doc.is_format("html")
    return list(load("media"), kw, function() return true end, function(e) return talk(e, T[lang], lang, html) end)
  end,
  talks = function(_, kw)
    local lang, html = opt(kw, "lang") or "en", quarto.doc.is_format("html")
    return list(load("talks"), kw, function() return true end, function(e) return talk(e, T[lang], lang, html) end)
  end
}
