"""Draw the model lineage (sources -> staging -> intermediate -> marts -> exposures) from target/manifest.json with Graphviz."""
import json
import pathlib
import subprocess

ROOT = pathlib.Path(__file__).resolve().parent.parent
manifest = json.loads((ROOT / "target" / "manifest.json").read_text())

LAYERS = [
    ("source", "Raw CSV sources", "#e2e8f0", "#475569"),
    ("seed", "Seed", "#fef3c7", "#b45309"),
    ("staging", "Staging (views): clean and type", "#dbeafe", "#1d4ed8"),
    ("intermediate", "Intermediate (views): join and enrich", "#ede9fe", "#6d28d9"),
    ("core", "Core marts (tables): facts and dimensions", "#dcfce7", "#15803d"),
    ("analytics", "Analytics marts (tables): business answers", "#ffedd5", "#c2410c"),
    ("exposure", "Used by", "#fce7f3", "#be185d"),
]


def layer_of(uid, node):
    if uid.startswith("source."):
        return "source"
    if uid.startswith("seed."):
        return "seed"
    if uid.startswith("exposure."):
        return "exposure"
    path = node.get("original_file_path", "")
    for key in ("staging", "intermediate", "core", "analytics"):
        if f"/{key}/" in path:
            return key
    return None


nodes = {}
for uid, n in {**manifest["nodes"], **manifest["sources"], **manifest["exposures"]}.items():
    if uid.startswith("test."):
        continue
    layer = layer_of(uid, n)
    if layer:
        label = n.get("label") or n["name"]
        if layer == "source":
            label = n["name"].replace("olist_", "").replace("_dataset", "")
        nodes[uid] = (layer, label)

edges = []
for uid in nodes:
    node = manifest["nodes"].get(uid) or manifest["exposures"].get(uid)
    if not node:
        continue
    for parent in node.get("depends_on", {}).get("nodes", []):
        if parent in nodes:
            edges.append((parent, uid))

lines = [
    "digraph lineage {",
    '  rankdir=LR; splines=true; nodesep=0.12; ranksep=0.9; bgcolor="white"; pad=0.3;',
    '  node [shape=box, style="rounded,filled", fontname="Helvetica", fontsize=11, margin="0.12,0.05", penwidth=1.3];',
    '  edge [color="#94a3b8", arrowsize=0.6, penwidth=0.9];',
    '  label="Olist dbt pipeline: model lineage"; labelloc=t; fontname="Helvetica-Bold"; fontsize=18;',
]
for key, title, fill, stroke in LAYERS:
    members = [uid for uid, (layer, _) in nodes.items() if layer == key]
    if not members:
        continue
    lines.append(f'  subgraph cluster_{key} {{ label="{title}"; fontname="Helvetica-Bold"; fontsize=12; '
                 f'fontcolor="{stroke}"; color="{stroke}"; style="rounded,dashed"; penwidth=1.2;')
    for uid in sorted(members, key=lambda u: nodes[u][1]):
        lines.append(f'    "{uid}" [label="{nodes[uid][1]}", fillcolor="{fill}", color="{stroke}"];')
    lines.append("  }")
for a, b in edges:
    lines.append(f'  "{a}" -> "{b}";')
lines.append("}")

dot_file = ROOT / "images" / "lineage.dot"
dot_file.write_text("\n".join(lines))
subprocess.run(["dot", "-Tpng", "-Gdpi=130", str(dot_file), "-o", str(ROOT / "images" / "lineage.png")], check=True)
dot_file.unlink()
print(f"{len(nodes)} nodes, {len(edges)} edges -> images/lineage.png")
