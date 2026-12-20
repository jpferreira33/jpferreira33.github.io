-- Tells search engines which page is the English / Spanish version of the other.
function Meta(_)
  if not quarto.doc.is_format("html") then return end
  local f = quarto.doc.input_file:gsub("\\", "/"):match("([^/]+)%.qmd$")
  if not f then return end
  local page = f == "index" and "" or f .. ".html"
  local base = "https://jpferreira33.github.io/"
  quarto.doc.include_text("in-header",
    '<link rel="alternate" hreflang="en" href="' .. base .. page .. '">\n' ..
    '<link rel="alternate" hreflang="es" href="' .. base .. "es/" .. page .. '">\n' ..
    '<link rel="alternate" hreflang="x-default" href="' .. base .. page .. '">')
end
