import json
import glob
import os

keywords = [
    "Emoji", "ChartView", "ModernChart", "TokenChart", "ChartAssembly",
    "ChartViewModel", "ChartV2", "emojis.json", "WalletIcon.swift"
]

base = os.path.expanduser(r"~\.cursor\projects")
pattern = os.path.join(base, "*", "agent-tools", "*.txt")
out_path = os.path.join(os.path.dirname(__file__), "_search_results.txt")

lines = []
for path in glob.glob(pattern):
    try:
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
    except Exception:
        continue
    tree = data.get("tree", [])
    if not tree and isinstance(data, list):
        tree = data
    for item in tree:
        p = item.get("path", item.get("name", ""))
        if any(k.lower() in p.lower() for k in keywords):
            lines.append(f"{path}\t{p}")

with open(out_path, "w", encoding="utf-8") as out:
    out.write("\n".join(sorted(set(lines))))

print(f"wrote {len(set(lines))} matches to {out_path}")
