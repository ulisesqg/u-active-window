// Run: node tests/model.test.mjs
import { readFileSync } from "node:fs"
import { fileURLToPath } from "node:url"
import assert from "node:assert/strict"

const src = readFileSync(fileURLToPath(new URL("../Model.js", import.meta.url)), "utf8").replace(".pragma library", "")
const M = new Function(src + "; return { plainText, escapeMarkup, prettyAppName, trimAppSuffix, webAppKey, webAppEntryIndex, iconFileCandidates }")()

// Markup-shaped titles never reach the tooltip as markup.
const evil = '<img src="https://example.invalid/tracker">'
const escaped = M.escapeMarkup(M.plainText(evil))
assert.ok(!escaped.includes("<") && !escaped.includes(">"))
assert.equal(M.escapeMarkup("a & b"), "a &amp; b")

// Control characters and bidi overrides are stripped, length bounded.
assert.equal(M.plainText("a\nb\t\u202ec"), "a b c")
assert.equal(M.plainText("x".repeat(2000)).length, 512)
assert.equal(M.plainText(null), "")

assert.equal(M.prettyAppName("org.gnome.Nautilus", ""), "Nautilus")
assert.equal(M.prettyAppName("brave-browser", ""), "Brave Browser")
assert.equal(M.prettyAppName("x", "Firefox"), "Firefox")

assert.equal(M.trimAppSuffix("Inbox - Mozilla Firefox", "Firefox"), "Inbox")
assert.equal(M.trimAppSuffix("README.md — Zed", "Zed"), "README.md")
assert.equal(M.trimAppSuffix("a - b", "Firefox"), "a - b")
assert.equal(M.trimAppSuffix("Firefox", "Firefox"), "Firefox")

// Web apps: launcher installed for Chrome, window running in Brave.
assert.deepEqual(M.webAppKey("brave-chatgpt.com__-Default"), { host: "chatgpt.com", tail: "chatgpt.com__-default" })
assert.equal(M.webAppKey("org.gnome.Nautilus"), null)
assert.equal(M.webAppKey("com.mitchellh.ghostty"), null)
assert.equal(M.prettyAppName("brave-chatgpt.com__-Default", ""), "chatgpt.com")
assert.equal(M.prettyAppName("chrome-www.youtube.com__-Default", ""), "youtube.com")

const entries = [
  { startupClass: "org.omarchy.btop", exec: "omarchy-launch-tui btop" },
  { startupClass: "chrome-127.0.0.1__game-vibes-Default", exec: "omarchy-launch-webapp http://127.0.0.1/game-vibes" },
  { startupClass: "chrome-chatgpt.com__-Default", exec: 'omarchy-launch-webapp "https://chatgpt.com"' },
  { startupClass: "", exec: 'omarchy-launch-webapp "https://app.hey.com"' },
]
assert.equal(M.webAppEntryIndex("brave-chatgpt.com__-Default", entries), 2)
assert.equal(M.webAppEntryIndex("msedge-127.0.0.1__game-vibes-Default", entries), 1)
assert.equal(M.webAppEntryIndex("brave-chatgpt.com__c_abc-Default", entries), 2)   // deeper page, same host
assert.equal(M.webAppEntryIndex("brave-app.hey.com__-Default", entries), 3)         // no class, Exec names host
assert.equal(M.webAppEntryIndex("brave-hey.com__-Default", entries), -1)            // host must match exactly
assert.equal(M.webAppEntryIndex("codium", entries), -1)

const files = M.iconFileCandidates("chatgpt", "/home/u/.local/share", "/home/u")
assert.equal(files[0], "file:///home/u/.local/share/icons/hicolor/scalable/apps/chatgpt.svg")
assert.ok(files.includes("file:///home/u/.local/share/icons/hicolor/256x256/apps/chatgpt.png"))
assert.ok(files.includes("file:///usr/share/pixmaps/chatgpt.png"))
assert.deepEqual(M.iconFileCandidates("../../etc/passwd", "/h", "/h"), [])
assert.deepEqual(M.iconFileCandidates("", "/h", "/h"), [])

console.log("model tests passed")
