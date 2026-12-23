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
# The SC distribution omits the Polish capital in Młynar's callsign.
# Reuse its own variable L and slash components at every UI weight.
need_stroke = 0x0141 in chars and 0x0141 not in font.getBestCmap()
missing = chars - set(font.getBestCmap()) - {0x0141}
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
if need_stroke:
    from fontTools.pens.ttGlyphPen import TTGlyphPen

    base = font.getBestCmap()[ord("L")]
    slash = font.getBestCmap()[ord("/")]
    pen = TTGlyphPen(font.getGlyphSet())
    pen.addComponent(base, (1, 0, 0, 1, 30, 0))
    pen.addComponent(slash, (1.10, -0.92, 0.04, 0.41, 3, 417))
    font["glyf"]["Lslash"] = pen.glyph()
    font["hmtx"]["Lslash"] = (598, 4)
    if "vmtx" in font:
        font["vmtx"]["Lslash"] = font["vmtx"][base]
    font["gvar"].variations["Lslash"] = []
    for table in font["cmap"].tables:
        if table.isUnicode():
            table.cmap[0x0141] = "Lslash"
font.save(target)
print(f"{target.name}: {len(chars)} characters, {target.stat().st_size} bytes")
