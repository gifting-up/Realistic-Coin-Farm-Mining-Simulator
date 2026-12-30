import {readFileSync,readdirSync} from "node:fs";
import {LuauState} from "luau-web";
const state = await LuauState.createAsync();
try {
  const sources={};
  for (const file of readdirSync("src").filter(x=>x.endsWith(".luau"))) {
    sources[file]=readFileSync("src/"+file,"utf8");
    state.loadstring(sources[file],file,true);
    console.log("Compiled",file);
  }
  const tests = readFileSync("tests/business.luau", "utf8");
  const unit=(name,file)=>"local "+name+"=(function()\n"+sources[file]+"\nend)()\n";
  await state.loadstring(unit("R","BusinessRules.luau")+unit("Farm","Farm.luau")+tests,"business",true)();
  const server = readFileSync("tests/server.luau","utf8");
  const scenario=server.replace("-- SERVER_SOURCE",()=>sources["Server.server.luau"]);
  await state.loadstring(unit("Farm","Farm.luau")+scenario,"server simulation",true)();
  const view=readFileSync("tests/view.luau","utf8");
  const scene=view.replace("-- RADIO_SOURCE",()=>unit("Radio","Radio.luau")).replace("-- ROOM_SOURCE",()=>unit("Room","Room.luau"))
      .replace("-- CLIENT_SOURCE",()=>"local function bootClient()\n"+sources["FarmOS.client.luau"]+"\nend bootClient()");
  await state.loadstring(unit("Farm","Farm.luau")+scene,"view simulation",true)();
  console.log("OK", (tests+"\n"+server+"\n"+view).match(/^assert\(/gm).length);
} finally { state.destroy(); }
