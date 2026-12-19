"""Generate the Studio XML place and Rojo mappings with explicit module names."""
import json
from pathlib import Path
import xml.etree.ElementTree as ET

root = ET.Element("roblox", version="4")
for value in ["null", "nil"]:
    ET.SubElement(root, "External").text = value

def add(parent, kind, name):
    node = ET.SubElement(parent, "Item", {"class": kind, "referent": "RBX"+str(len(list(root.iter("Item"))))})
    props = ET.SubElement(node, "Properties")
    ET.SubElement(props, "string", name="Name").text = name
    return node

workspace = add(root, "Workspace", "Workspace")
ET.SubElement(workspace.find("Properties"), "bool", name="StreamingEnabled").text = "false"
# Studio loads these before any scripts. Roblox XML serializes Size as "size".
def platform(kind, name, xyz, size):
    props = add(workspace,kind,name).find("Properties")
    for key in ("Anchored","CanCollide"):
        ET.SubElement(props,"bool",name=key).text="true"
    dim=ET.SubElement(props,"Vector3",name="size")
    cf=ET.SubElement(props,"CoordinateFrame",name="CFrame")
    for axis,pos,length in zip("XYZ",xyz,size):
        ET.SubElement(dim,axis).text=str(length)
        ET.SubElement(cf,axis).text=str(pos)
    for i in range(3):
        for j in range(3):
            ET.SubElement(cf,f"R{i}{j}").text=str(int(i==j))
    return props

platform("Part","LobbyFloor",(0,-1,0),(132,2,132))
spawn=platform("SpawnLocation","ShopSpawn",(23,.1,13),(10,.2,10))
for flag in ("Neutral","Enabled"):
    ET.SubElement(spawn,"bool",name=flag).text="true"
ET.SubElement(spawn,"int",name="Duration").text="0"
ET.SubElement(spawn,"float",name="Transparency").text="1"
tree = {"$className":"DataModel", "Workspace":{"$className":"Workspace","$properties":{"StreamingEnabled":False}}}
services = {}
for folder, service, container in [
    ("Shared","ReplicatedStorage","Shared"),
    ("Server","ServerScriptService",""),
    ("Client","StarterPlayer","StarterPlayerScripts"),
    ("Character","StarterPlayer","StarterCharacterScripts")
]:
    if service not in services:
        services[service] = add(root,service,service)
    node = services[service]
    config = tree.setdefault(service, {"$className":service})
    if container:
        kind = "Folder" if container=="Shared" else container
        node = add(node,kind,container)
        config = config.setdefault(container,{"$className":kind})
    for file in sorted(Path(folder).glob("*.lua")):
        name = file.name.split(".")[0]
        assert name not in config
        kind = {".server":"Script",".client":"LocalScript"}.get(Path(file.stem).suffix,"ModuleScript")
        script = add(node,kind,name)
        ET.SubElement(script.find("Properties"),"ProtectedString",name="Source").text = file.read_text()
        config[name] = {"$path":str(file)}
Path("default.project.json").write_text(json.dumps({"name":"Chrono","tree":tree},indent=2)+"\n")
ET.ElementTree(root).write("Chrono.rbxlx", encoding="utf-8")
scripts = {s.find("Properties/string").text:s.find("Properties/ProtectedString").text
           for s in ET.parse("Chrono.rbxlx").iter("Item") if s.find("Properties/ProtectedString") is not None}
for f in Path(".").glob("*/*.lua"):
    if f.parts[0] in ["Client","Character","Server","Shared"]:
        assert scripts[f.name.split(".")[0]] == f.read_text()
print(len(scripts),"embedded scripts verified")

# Distribute a single Windows file. Only the header runs, the rest is plain XML.
header = Path("launcher.txt").read_text().replace("\n","\r\n").encode()
place = Path("Chrono.rbxlx").read_bytes()
assert header.endswith(b"exit /b\r\n::PLACE_XML::\r\n")
assert b"::PLACE_XML::" not in place
Path("Play-Chrono.cmd").write_bytes(header+place)
assert Path("Play-Chrono.cmd").read_bytes().rsplit(b"::PLACE_XML::",1)[1].lstrip() == place
