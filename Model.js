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
  var web = webAppKey(id)
  if (web) return web.host.replace(/^www\./, "")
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

// Chromium-family web app windows are classed "<browser>-<host>__<path>-<profile>",
// e.g. "brave-chatgpt.com__-Default" or "chrome-127.0.0.1__game-vibes-Default".
// Returns { host, tail } (tail is "<host>__<path>-<profile>"), or null.
function webAppKey(appId) {
  var id = plainText(appId)
  var m = id.match(/^[A-Za-z][A-Za-z0-9]*-([^_\s]+?)__(.*)$/)
  if (!m || !m[1]) return null
  return { host: m[1].toLowerCase(), tail: (m[1] + "__" + m[2]).toLowerCase() }
}

// Index of the desktop entry that launches this web app window, or -1.
// The launcher's StartupWMClass names the browser it was installed with
// (often "chrome-"), while the window carries the browser it runs in
// ("brave-", "msedge-", ...), so classes are compared without that prefix:
// same host and path first, then same host, then an Exec naming the host.
// Entries are { startupClass, exec }.
function webAppEntryIndex(appId, entries) {
  var key = webAppKey(appId)
  if (!key) return -1
  var list = entries || []
  var hostMatch = -1, execMatch = -1
  var hostInExec = new RegExp("//" + key.host.replace(/[.*+?^${}()|[\]\\]/g, "\\$&") + "(?=[/\"':?#\\s]|$)")
  for (var i = 0; i < list.length; i++) {
    var other = webAppKey(list[i].startupClass)
    if (other) {
      if (other.tail === key.tail) return i
      if (hostMatch < 0 && other.host === key.host) hostMatch = i
    }
    if (execMatch < 0 && hostInExec.test(String(list[i].exec || "").toLowerCase())) execMatch = i
  }
  return hostMatch >= 0 ? hostMatch : execMatch
}

// File URLs to try for an icon name when the themed lookup comes back empty.
// Qt caches the icon theme when the shell starts, so an icon installed later
// (a new web app's favicon) is missing from it until a restart; looking in
// the XDG icon folders directly finds it. Returns [] for names that could
// escape those folders.
function iconFileCandidates(name, dataHome, home) {
  var icon = plainText(name)
  if (!icon || icon.indexOf("/") >= 0 || icon.indexOf("..") >= 0) return []
  var bases = []
  if (dataHome) bases.push(dataHome + "/icons")
  if (home) bases.push(home + "/.icons")
  bases.push("/usr/local/share/icons", "/usr/share/icons")
  var sizes = ["scalable", "256x256", "128x128", "64x64", "48x48"]
  var out = []
  for (var b = 0; b < bases.length; b++) {
    for (var s = 0; s < sizes.length; s++) {
      var ext = sizes[s] === "scalable" ? ".svg" : ".png"
      out.push("file://" + bases[b] + "/hicolor/" + sizes[s] + "/apps/" + encodeURIComponent(icon) + ext)
    }
  }
  out.push("file:///usr/share/pixmaps/" + encodeURIComponent(icon) + ".png")
  out.push("file:///usr/share/pixmaps/" + encodeURIComponent(icon) + ".svg")
  return out
}
