import {readFileSync,readdirSync} from "node:fs";
import {LuauState} from "luau-web";
// Подменяются только границы Roblox и ссылки на модули. Каждый сценарий получает новый набор локальных таблиц.
const state=await LuauState.createAsync();
try {
  const sources={};
  for (const file of readdirSync("src").filter(x=>x.endsWith(".luau"))) {
    const source=readFileSync("src/"+file,"utf8");
    state.loadstring(source,file,true);
    sources[file.split(".")[0]]=source;
    console.log("Compiled",file);
  }
  const modules=(...names)=>names.map(name=>{
    if(!sources[name]) throw Error("Missing module "+name);
    const code=sources[name].replace(/^local (\w+)\s*=\s*require\(.*\)\s*$/gm,(line,id)=>{
      if(id==="Catalog") return 'local Catalog=StoreCatalog\n';
      if(id==="R") return line;
      return 'local '+id+'='+id+'\n';
    });
    return "local "+name+"=(function()\n"+code+"\nend)()\n";
  }).join("");
  const test=name=>readFileSync("tests/"+name+".luau","utf8");
  const inject=(s,key,code)=>s.replace("-- "+key+"_SOURCE",()=>code);
  const base=modules("StoreCatalog","Farm","Route");
  const objects=test("view").split("-- RADIO_SOURCE")[0];
  const geometry=test("world").split("-- WORLD_SOURCE")[0];
  const shared=["CityLayout","Effects","District","TransportCollision","Interaction","HousePower","HouseShell","Fittings","Home","WorkshopTech","Room"];
  const run={
    business:()=>base+modules("BusinessRules","StoreService")+"local R=BusinessRules\n"+test("business"),
    server:()=>base+modules("StoreService")+inject(test("server"),"SERVER",sources.Server),
    radio:()=>inject(test("radio"),"RADIO",modules("Radio")),
    world:()=>objects+base+inject(test("world"),"WORLD",modules("CityLayout","Effects","District","Transit","Streetscape","World")),
    view:()=>{
      let v=test("view");
      v=inject(v,"HOME",geometry+modules("Route",...shared.slice(0,-1)));
      v=inject(v,"ROOM",modules("Room"));
      v=inject(v,"SHOP",modules("Cables","TouchTarget","TechShop","Residents","MenuTour","CityUI"));
      v=inject(v,"RADIO",modules("Radio"));
      return modules("StoreCatalog","Farm")+inject(v,"CLIENT","local function bootClient()\n"+sources.FarmOS+"\nend bootClient()");
    },
  };
  for (const name of ["workshop","transport","transit","city","scene","house","planning","structures","interior"]) run[name]=()=>objects+geometry+base+modules(...shared,"Transit","Streetscape","World","Residents")+test(name);
  run.details=()=>objects+geometry+base+modules(...shared,"StoreService")+test("details");
  run.residents=()=>objects+geometry+base+modules("CityLayout","Residents")+test("residents");
  run.cables=()=>objects+geometry+base+modules(...shared,"Cables")+test("cables");
  run.phone=()=>objects+modules("TouchTarget")+test("phone");
  run.planting=()=>objects+geometry+base+modules(...shared)+test("planting");
  const names=process.argv.length>2 ? process.argv.slice(2) : Object.keys(run);
  let count=0;
  for (const name of names) {
    if (!test(name).trim()) throw Error("Empty test file "+name);
    const script=run[name]();
    try { await state.loadstring(script,name,true)(); }
    catch(e) {
      const n=Number(String(e).match(/\]:(\d+):/)?.[1]);
      if(n) console.error(script.split("\n").slice(n-3,n+2).join("\n"));
      console.error(String(e)); process.exitCode=1; break;
    }
    count+=(test(name).match(/^assert\(/gm)||[]).length;
    console.log("Passed",name);
  }
  if (!process.exitCode) console.log("OK",count,"top-level assertions in",names.length,"suites plus loop and nested checks");
} finally {state.destroy();}
