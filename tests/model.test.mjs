// Run: node tests/model.test.mjs
import { readFileSync } from "node:fs"
import { fileURLToPath } from "node:url"
import assert from "node:assert/strict"

const src = readFileSync(fileURLToPath(new URL("../Model.js", import.meta.url)), "utf8").replace(".pragma library", "")
const M = new Function(src + "; return { plainText, escapeMarkup, prettyAppName, trimAppSuffix }")()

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

console.log("model tests passed")
