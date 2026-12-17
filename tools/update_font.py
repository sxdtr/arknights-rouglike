"""Rebuild the bundled Noto Sans SC subset after adding UI or item text."""
from pathlib import Path
import argparse
from fontTools import subset
from fontTools.ttLib import TTFont

project = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("source", type=Path, help="Path to the original Noto Sans SC variable TTF")
args = parser.parse_args()
target = project / "art/fonts/NotoSansSC-UI.ttf"
font = TTFont(args.source, recalcTimestamp=False)
family = font["name"].getDebugName(16) or font["name"].getDebugName(1)
if family != "Noto Sans SC" or "fvar" not in font:
    parser.error("Expected Noto Sans SC variable font")
sources = [*(project / "scripts").rglob("*.gd"), project / "project.godot", project / "tests/cc_sample.gd"]
chars = {ord(c) for f in sources for c in f.read_text(encoding="utf-8") if c.isprintable()}
chars.update(range(0x20, 0x7F))
missing = chars - set(font.getBestCmap())
if missing:
    parser.error("Missing glyphs: " + "".join(chr(c) for c in sorted(missing)))
options = subset.Options()
options.name_IDs = ["*"]
options.name_languages = ["*"]
options.layout_features = ["kern", "locl"]
options.hinting = False
builder = subset.Subsetter(options=options)
builder.populate(unicodes=chars)
builder.subset(font)
font.save(target)
print(f"{target.name}: {len(chars)} characters, {target.stat().st_size} bytes")
