#!/usr/bin/env node
"use strict";

const fs = require("fs");
const path = require("path");
const { lua, lauxlib, lualib, to_luastring, to_jsstring } = require("fengari");

const luaDirectory = path.join(__dirname, "lua");

function run() {
  const files = fs.readdirSync(luaDirectory).filter((name) => name.endsWith("_test.lua")).sort();
  if (files.length === 0) throw new Error("No Lua tests were found.");
  for (const name of files) {
    process.stdout.write(`\n${name}\n`);
    const state = lauxlib.luaL_newstate();
    lualib.luaL_openlibs(state);
    const file = path.join(luaDirectory, name);
    let status = lauxlib.luaL_loadfile(state, to_luastring(file));
    if (status === lua.LUA_OK) status = lua.lua_pcall(state, 0, lua.LUA_MULTRET, 0);
    if (status !== lua.LUA_OK) throw new Error(`${name}: ${to_jsstring(lua.lua_tostring(state, -1))}`);
  }
  process.stdout.write("\nAll tests passed.\n");
}

try { run(); } catch (error) { process.stderr.write(`\nTest runner failed: ${error.stack || error.message}\n`); process.exitCode = 1; }

