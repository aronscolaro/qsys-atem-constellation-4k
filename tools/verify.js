"use strict";

const crypto = require("crypto");
const fs = require("fs");
const path = require("path");
const { lua, lauxlib, lualib, to_luastring, to_jsstring } = require("fengari");
const { artifact, includePattern, relativeLabel, renderArtifact, root } = require("./build");
const packageMetadata = require(path.join(root, "package.json"));

function verifyLuaSyntax(name, source) {
  const state = lauxlib.luaL_newstate();
  lualib.luaL_openlibs(state);
  const status = lauxlib.luaL_loadbuffer(state, to_luastring(source), null, to_luastring(name));
  if (status !== lua.LUA_OK) throw new Error(`Lua syntax error: ${to_jsstring(lua.lua_tostring(state, -1))}`);
}

function readQuotedField(block, field) {
  const match = block.match(new RegExp(`\\b${field}\\s*=\\s*"([^"]+)"`));
  return match ? match[1] : null;
}

function verify() {
  if (!fs.existsSync(artifact)) throw new Error("Artifact missing. Run npm run build first.");
  const built = fs.readFileSync(artifact, "utf8");
  if (built !== renderArtifact()) throw new Error("Artifact differs from src/. Run npm run build again.");
  if (built.charCodeAt(0) === 0xfeff || built.includes("\r")) throw new Error("Artifact encoding or line endings are not deterministic.");
  includePattern.lastIndex = 0;
  if (includePattern.test(built)) throw new Error("Artifact still contains an include directive.");
  verifyLuaSyntax(relativeLabel(artifact), built);

  const metadataMatch = built.match(/PluginInfo\s*=\s*\{([\s\S]*?)\n\}/);
  if (!metadataMatch) throw new Error("PluginInfo was not found.");
  const name = readQuotedField(metadataMatch[1], "Name");
  const version = readQuotedField(metadataMatch[1], "Version");
  const id = readQuotedField(metadataMatch[1], "Id");
  if (name !== "Video~Blackmagic Design~ATEM 1 M/E Constellation 4K Control Suite") throw new Error(`Unexpected plugin name: ${name}`);
  if (version !== packageMetadata.version) throw new Error(`Plugin version ${version} differs from package version ${packageMetadata.version}.`);
  if (!id || !/^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(id)) throw new Error("Plugin UUID is invalid.");
  if (!built.includes('ATEM_PAGE_NAMES = { "Switcher", "Aux", "Keyers", "Macros", "Setup" }')) throw new Error("Unexpected page contract.");
  if (!built.includes('ATEM_DEFAULT_IP = ""') || !built.includes("ATEM_DEFAULT_PORT = 9910")) throw new Error("Expected network defaults were not found.");

  const bytes = Buffer.from(built, "utf8");
  const hash = crypto.createHash("sha256").update(bytes).digest("hex").toUpperCase();
  console.log(`Verified ${relativeLabel(artifact)} (${bytes.length} bytes)`);
  console.log(`SHA-256 ${hash}`);
  return hash;
}

if (require.main === module) {
  try { verify(); } catch (error) { console.error(`Verification failed: ${error.message}`); process.exitCode = 1; }
}

module.exports = { verify, verifyLuaSyntax };

