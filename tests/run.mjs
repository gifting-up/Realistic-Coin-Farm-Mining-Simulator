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
  const pureRoute=unit("Route","Route.luau");
  const route=pureRoute+unit("Effects","Effects.luau")+unit("District","District.luau");
  const server = readFileSync("tests/server.luau","utf8");
  const scenario=server.replace("-- SERVER_SOURCE",()=>sources["Server.server.luau"]);
  await state.loadstring(unit("Farm","Farm.luau")+pureRoute+scenario,"server simulation",true)();
  const radio=readFileSync("tests/radio.luau","utf8");
  await state.loadstring(radio.replace("-- RADIO_SOURCE",()=>unit("Radio","Radio.luau")),"radio simulation",true)();
  const view=readFileSync("tests/view.luau","utf8");
  const workshop=readFileSync("tests/workshop.luau","utf8");
  const world=readFileSync("tests/world.luau","utf8");
  const objects=view.split("-- RADIO_SOURCE")[0];
  await state.loadstring(unit("Farm","Farm.luau")+objects+world.split("-- WORLD_SOURCE")[0]+route+unit("Home","Home.luau")+unit("Room","Room.luau")+workshop,"workshop simulation",true)();
  const town=world.replace("-- WORLD_SOURCE",()=>route+unit("Transit","Transit.luau")+unit("World","World.luau"));
  await state.loadstring(objects+town,"world simulation",true)();
  const scene=view.replace("-- HOME_SOURCE",()=>unit("Home","Home.luau")+route).replace("-- SHOP_SOURCE",()=>unit("TechShop","TechShop.luau")).replace("-- RADIO_SOURCE",()=>unit("Radio","Radio.luau")).replace("-- ROOM_SOURCE",()=>unit("Room","Room.luau"))
      .replace("-- CLIENT_SOURCE",()=>"local function bootClient()\n"+sources["FarmOS.client.luau"]+"\nend bootClient()");
  await state.loadstring(unit("Farm","Farm.luau")+scene,"view simulation",true)();
  console.log("OK", (tests+"\n"+server+"\n"+radio+"\n"+workshop+"\n"+world+"\n"+view).match(/^assert\(/gm).length);
} finally { state.destroy(); }
