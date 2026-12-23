"""Checks the repo: JSON files load, Python compiles, every local link and named file exists, texture keys match the files."""
import json, pathlib, re, sys

root = pathlib.Path(__file__).resolve().parent.parent
skill = root / "skills" / "roblox-vfx"
bad = []

for f in [*root.glob(".claude-plugin/*.json"), root / "default.project.json"]:
    json.loads(f.read_text(encoding="utf-8"))
for f in root.rglob("*.py"):
    compile(f.read_text(encoding="utf-8"), str(f), "exec")

names = {p.name for p in root.rglob("*") if p.is_file()}
stems = {p.stem for p in (skill / "assets" / "reference").iterdir()}
for md in root.rglob("*.md"):
    text = md.read_text(encoding="utf-8")
    for link in re.findall(r"\]\((?!https?:|#|mailto:)([^)#]+)", text) + re.findall(r'src="(?!https?:)([^"]+)"', text):
        if not (md.parent / link).exists():
            bad.append(f"{md.relative_to(root)}: broken link {link}")
    for name in re.findall(r"`[\w/.-]*?([\w-]+\.(?:md|jpg|py|luau))`", text):
        if name not in names and name != "MyEffect.luau":
            bad.append(f"{md.relative_to(root)}: names a missing file {name}")
    for name in re.findall(r"`((?:example|layers|fault)_\w+)`", text):
        if name not in stems and not name.endswith("_"):
            bad.append(f"{md.relative_to(root)}: names a missing picture {name}")

keys = set(re.findall(r'^\t\["(\w+)"\] = "', (skill / "templates" / "VFXTex.luau").read_text(encoding="utf-8"), re.M))
files = {p.stem for p in (skill / "assets" / "textures").glob("*.png")}
if keys != files:
    bad.append(f"VFXTex.luau and assets/textures differ: {sorted(keys ^ files)}")

front = (skill / "SKILL.md").read_text(encoding="utf-8").split("---")[1]
if "name: roblox-vfx" not in front or "description:" not in front:
    bad.append("SKILL.md: name or description missing")

print("\n".join(bad) or f"all good: {len(files)} textures, {len(names)} file names")
sys.exit(bool(bad))
