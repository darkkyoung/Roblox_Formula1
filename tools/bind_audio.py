"""Bind approved Roblox audio assets into a copy of the standalone place."""
import argparse
import json
from pathlib import Path
import xml.etree.ElementTree as ET

KEYS = ("engine", "boost", "impact", "pit", "skid", "rain", "intake", "wind", "road", "shift")


def bind(place, mapping, out):
    ids = json.loads(mapping.read_text(encoding="utf-8-sig"))
    if not isinstance(ids, dict) or set(ids) != set(KEYS):
        raise ValueError("Expected all ten entries from audio_ids.json")
    for name, value in ids.items():
        if type(value) is not int or not 0 < value < 2**53:
            raise ValueError(f"{name} must be a positive numeric Roblox audio asset ID")
    if len(set(ids.values())) != len(KEYS):
        raise ValueError("Provide a separate approved asset for each effect")
    doc = ET.parse(place)
    targets = [i.find("Properties/ProtectedString[@name='Source']")
               for i in doc.iter("Item") if i.get("class") == "ModuleScript"
               and i.findtext("Properties/string[@name='Name']") == "AudioIds"]
    if len(targets) != 1 or targets[0] is None:
        raise ValueError("Expected one Breakwater GP AudioIds module")
    source = "return {" + ",".join(f"{k}={ids[k]}" for k in KEYS) + "}\n"
    # Preserve all other bytes, including the editor's namespace declarations.
    old = ET.tostring(targets[0], encoding="utf-8")
    targets[0].text = source
    data = place.read_bytes()
    if data.count(old) != 1:
        raise ValueError("Use the original release place before re-saving it in Studio")
    result = data.replace(old, ET.tostring(targets[0], encoding="utf-8"))
    ET.fromstring(result)
    with out.open("xb") as f:
        f.write(result)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("place", type=Path)
    parser.add_argument("mapping", type=Path)
    args = parser.parse_args()
    output = args.place.with_name(args.place.stem + "-audio.rbxlx")
    try:
        bind(args.place, args.mapping, output)
    except (OSError, ValueError, ET.ParseError) as e:
        parser.error(str(e))
    print(output)
