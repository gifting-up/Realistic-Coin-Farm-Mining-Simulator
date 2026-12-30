import {readFileSync} from "node:fs";
import {LuauState} from "luau-web";
const state = await LuauState.createAsync();
try {
  const rules = readFileSync("src/BusinessRules.luau", "utf8");
  const tests = readFileSync("tests/business.luau", "utf8");
  await state.loadstring("local R = (function()\n"+rules+"\nend)()\n"+tests, "business", true)();
  console.log("OK", tests.match(/^assert\(/gm).length);
} finally { state.destroy(); }
