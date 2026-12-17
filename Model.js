.pragma library

// Pure helpers for the widget, kept free of QML so tests/model.test.mjs can
// run them under node.

var MAX_TITLE = 512

// Window titles come from arbitrary clients: strip control characters,
// collapse whitespace and bound the length before anything displays them.
function plainText(value) {
  var s = String(value === undefined || value === null ? "" : value)
  s = s.replace(/[\u0000-\u001f\u007f-\u009f\u200b-\u200f\u2028-\u202e\u2066-\u2069]/g, " ")
  s = s.replace(/\s+/g, " ").trim()
  if (s.length > MAX_TITLE) s = s.slice(0, MAX_TITLE - 1) + "\u2026"
  return s
}

// The bar tooltip is an Omarchy-owned Text whose format the plugin cannot
// set, so markup-shaped titles are neutralized before they reach it.
function escapeMarkup(value) {
  return String(value === undefined || value === null ? "" : value)
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;")
    .replace(/'/g, "&#39;")
}

// "org.gnome.Nautilus" -> "Nautilus", "brave-browser" -> "Brave Browser".
function prettyAppName(appId, entryName) {
  var name = plainText(entryName)
  if (name) return name
  var id = plainText(appId)
  if (!id) return ""
  var parts = id.split(".")
  var last = parts[parts.length - 1] || id
  return last.replace(/[-_]+/g, " ").replace(/\b\w/g, function(c) { return c.toUpperCase() })
}

// "Inbox - Mozilla Firefox" with app "Firefox" -> "Inbox". Only trims a
// trailing " - App" / " \u2014 App" / " | App" whose tail names the app, and never
// leaves the title empty.
function trimAppSuffix(title, appName) {
  var t = plainText(title)
  var app = plainText(appName).toLowerCase()
  if (!t || !app) return t
  var m = t.match(/^(.*\S)\s+[-\u2013\u2014|\u00b7]\s+([^-\u2013\u2014|\u00b7]+)$/)
  if (!m) return t
  var tail = m[2].toLowerCase()
  if (tail === app || tail.indexOf(app) !== -1 || app.indexOf(tail) !== -1) return m[1]
  return t
}
