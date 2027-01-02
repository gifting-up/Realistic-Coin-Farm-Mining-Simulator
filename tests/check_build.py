"""Проверка точного дерева Place и совпадения всех исходников после сборки Rojo."""
import json
from pathlib import Path
import re
import xml.etree.ElementTree as ET

manifest = json.loads(Path("default.project.json").read_text())["tree"]
xml = ET.parse("CoinFarm.rbxlx")
expected = {
    "ReplicatedStorage": set("TouchTarget Cables MenuTour CityLayout CityUI Effects Farm Radio Residents Route StoreCatalog TechShop Transit Streetscape World".split()),
    "ServerScriptService": set("BusinessRules District Fittings Home HousePower HouseShell Interaction Room Server StoreService TransportCollision WorkshopTech".split()),
    "StarterPlayer/StarterPlayerScripts": {"FarmOS"},
}
files = set()
items = {}

def visit(element, scope=""):
    for item in element.findall("Item"):
        props = item.find("Properties")
        name = props.find('*[@name="Name"]').text
        path = (scope + "/" if scope else "") + name
        assert path not in items, path
        items[path] = item.get("class")
        source = props.find('*[@name="Source"]')
        if source is not None:
            assert name in expected[scope], path
            expected[scope].remove(name)
            node = manifest
            for key in path.split("/"):
                node = node[key]
            file = Path(node["$path"])
            kind, suffix = {"Server": ("Script", ".server.luau"),
                            "FarmOS": ("LocalScript", ".client.luau")}.get(name, ("ModuleScript", ".luau"))
            assert items[path] == kind and file == Path("src", name + suffix), path
            assert file not in files and source.text == file.read_text(), path
            assert not re.search(r"ROBLOX_API_KEY|\.ROBLOSECURITY|-----BEGIN [^\n]*PRIVATE KEY|github_pat_|ghp_[A-Za-z0-9]{25}|require\(\s*\d", source.text), path
            files.add(file)
        else:
            assert path in {"Lighting", "ReplicatedStorage", "ServerScriptService", "StarterPlayer",
                            "StarterPlayer/StarterPlayerScripts", "Workspace", "ReplicatedStorage/FarmEvent"}, path
            assert items[path] == ("RemoteEvent" if name == "FarmEvent" else name), path
        visit(item, path)

visit(xml.getroot())
assert not any(expected.values()), expected
assert files == set(Path("src").glob("*.luau"))
assert len(items) == len(files) + 7 and "ReplicatedStorage/FarmEvent" in items
assert "CityLayout={debug=false}" in Path("src/CityLayout.luau").read_text()
print(f"Rojo XML matches {len(files)} source files exactly. Verified locations, classes, FarmEvent and release-only tree.")
