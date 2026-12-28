"""Static source-to-place parity for the v2.7 seed and Rojo mapping.
This is not a Roblox Studio/plugin integration test."""
import importlib.util
import json
from pathlib import Path
import xml.etree.ElementTree as ET

root = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location("rojo_project", root/"tools/rojo_project.py")
generator = importlib.util.module_from_spec(spec)
spec.loader.exec_module(generator)
manifest = json.loads((root/"default.project.json").read_text())
assert manifest == generator.manifest()
seed = ET.parse(root/"dist/Formula-BreakwaterGP-v2.7.0.rbxlx").getroot()
seen = set()
def check(node, item, path=""):
    if "$path" in node:
        disk = root/node["$path"]
        expected = "LocalScript" if disk.name.endswith(".client.lua") else "Script" if disk.name.endswith(".server.lua") else "ModuleScript"
        assert item.get("class") == expected, path
        assert item.findtext("Properties/ProtectedString") == disk.read_text(encoding="utf-8"), path
        assert disk not in seen, path
        seen.add(disk)
        return
    if path:
        assert item.get("class") == node["$className"], path
    for name, child in node.items():
        if name.startswith("$"):
            continue
        matches = [i for i in item.findall("Item") if i.findtext("Properties/string") == name]
        assert len(matches) == 1, f"{path}/{name}"
        check(child, matches[0], f"{path}/{name}")
check(manifest["tree"], seed)
assert seen == set((root/"src").glob("*.lua"))
tree = manifest["tree"]
assert tree["$ignoreUnknownInstances"] and "Workspace" not in tree and "Lighting" not in tree
assert tree["ReplicatedStorage"]["$ignoreUnknownInstances"]
assert not tree["ReplicatedStorage"]["DrivingLab"]["$ignoreUnknownInstances"]
print(f"PASS | {len(seen)} scripts mapped exactly once to identical v2.7 seed source; workspace/lighting untouched")
