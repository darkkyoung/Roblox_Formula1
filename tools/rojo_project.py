"""Generate the Rojo mapping from the existing flat Lua source layout.
Run from anywhere: python tools/rojo_project.py [--check].
"""
import argparse
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
TARGET = ROOT / "default.project.json"

def container(cls, children, preserve=True):
    return {"$className": cls, "$ignoreUnknownInstances": preserve, **children}

def manifest():
    modules, server, client = {}, {}, {}
    for p in sorted((ROOT / "src").glob("*.lua")):
        if p.name.endswith(".server.lua"):
            name, dest = p.name[:-11], server
        elif p.name.endswith(".client.lua"):
            name, dest = p.name[:-11], client
        else:
            name, dest = p.stem, modules
        if not name or name in dest:
            raise ValueError(f"Duplicate or invalid script name: {p.name}")
        dest[name] = {"$path": f"src/{p.name}"}
    if not modules or "Lab" not in server or "Drive" not in client:
        raise ValueError("Missing F1 entry points")
    return {"name": "PHILAMENT Breakwater GP - Development", "servePort": 34872,
            "tree": container("DataModel", {
                "ReplicatedStorage": container("ReplicatedStorage", {
                    "DrivingLab": container("Folder", modules, False)}),
                "ServerScriptService": container("ServerScriptService", server),
                "StarterPlayer": container("StarterPlayer", {
                    "StarterPlayerScripts": container("StarterPlayerScripts", client)})})}

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    expected = json.dumps(manifest(), indent=2) + "\n"
    if args.check:
        assert TARGET.read_text(encoding="utf-8") == expected, "Rojo mapping stale: run python tools/rojo_project.py"
        print("PASS | Rojo project manifest")
    else:
        TARGET.write_text(expected, encoding="utf-8")
        print(f"Updated {TARGET.name}")
