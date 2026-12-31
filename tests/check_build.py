from pathlib import Path
import xml.etree.ElementTree as ET

root = ET.parse("CoinFarm.rbxlx")
expected = {
    ("ModuleScript","District"): "District.luau",
    ("ModuleScript","Effects"): "Effects.luau",
    ("ModuleScript","World"): "World.luau",
    ("ModuleScript","Transit"): "Transit.luau",
    ("ModuleScript","Route"): "Route.luau",
    ("ModuleScript","Home"): "Home.luau",

    ("ModuleScript","BusinessRules"): "BusinessRules.luau",
    ("ModuleScript","Farm"): "Farm.luau",
    ("ModuleScript","Radio"): "Radio.luau",
    ("ModuleScript","TechShop"): "TechShop.luau",
    ("ModuleScript","Room"): "Room.luau",
    ("Script","Server"): "Server.server.luau",
    ("LocalScript","FarmOS"): "FarmOS.client.luau",
}
for item in root.iter("Item"):
    props = item.find("Properties")
    source = props.find('*[@name="Source"]')
    if source is None:
        continue
    name = props.find('*[@name="Name"]').text
    path = expected.pop((item.get("class"), name))
    assert source.text.strip() == (Path("src") / path).read_text().strip(), path
assert not expected
assert root.find('.//Item[@class="StarterPlayerScripts"]/Item[@class="LocalScript"]') is not None
assert root.find('.//Item[@class="ReplicatedStorage"]/Item[@class="RemoteEvent"]') is not None
print("Rojo XML matches 13 source files, FarmEvent and client location verified")
