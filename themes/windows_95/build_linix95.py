#!/usr/bin/env python3
"""Build Linix95, a pixel-exact copy of W95FA.

W95FA is a pixel font drawn as outlines, but its grid doesn't fit whole
screen pixels: one font pixel is 80 units of a 1000-unit em (12.5 px per em),
and every glyph sits 50 units (0.625 px) in from its origin. At any size the
edges land between screen pixels and get smeared.

This snaps every point to the font's pixel grid, drops the fractional side
bearings (glyphs start at their origin and keep 1 px of space after them),
and sets the em to exactly 12 font pixels. So Linix95 is crisp at
12, 24, 36... px (9, 18, 27... pt at 96 dpi), with one font pixel = n
screen pixels at 12n px.

W95FA is under the SIL OFL with "W95FA" as its name, so the modified font
gets its own name, as the license requires.

Run with: uv run --with fonttools themes/windows_95/build_linix95.py
"""

from pathlib import Path

from fontTools.pens.t2CharStringPen import T2CharStringPen
from fontTools.pens.boundsPen import BoundsPen
from fontTools.ttLib import TTFont

FONTS = Path(__file__).parent / "fonts/.local/share/fonts/windows_95"
SRC = FONTS / "W95FA.otf"
OUT = FONTS / "Linix95.otf"

PIXEL = 80        # one font pixel in W95FA units
ORIGIN_X = 50     # W95FA's left side bearing
P = 100           # one font pixel in Linix95 units
EM_PX = 12        # em in font pixels
SPACING_PX = 1    # space after each glyph's ink

NAME = "Linix95"


def px(v: float, origin: float = 0) -> int:
    return round((v - origin) / PIXEL)


class SnapPen:
    """Forwards drawing to `out` with every point snapped to the pixel grid."""

    def __init__(self, out):
        self.out = out

    def _pt(self, p):
        return (px(p[0], ORIGIN_X) * P, px(p[1]) * P)

    def moveTo(self, p): self.out.moveTo(self._pt(p))
    def lineTo(self, p): self.out.lineTo(self._pt(p))
    def curveTo(self, *ps): self.out.curveTo(*map(self._pt, ps))
    def qCurveTo(self, *ps): self.out.qCurveTo(*(None if p is None else self._pt(p) for p in ps))
    def closePath(self): self.out.closePath()
    def endPath(self): self.out.endPath()
    def addComponent(self, name, transform): self.out.addComponent(name, transform)


def main() -> None:
    font = TTFont(SRC)
    glyphs = font.getGlyphSet()
    cff = font["CFF "].cff
    top = cff.topDictIndex[0]
    charstrings = top.CharStrings
    hmtx = font["hmtx"]

    for name in font.getGlyphOrder():
        adv, _ = hmtx[name]
        # advances are ink + 2 x 50 units: keep the ink, add our own spacing
        new_adv = max(0, px(adv - 2 * ORIGIN_X)) + SPACING_PX
        if adv == 0:
            new_adv = 0
        pen = T2CharStringPen(new_adv * P, None)
        glyphs[name].draw(SnapPen(pen))
        cs = pen.getCharString(private=top.Private, globalSubrs=cff.GlobalSubrs)
        charstrings[name] = cs
        hmtx[name] = (new_adv * P, 0)

    # left side bearings and the font bbox from the new outlines
    new_glyphs = font.getGlyphSet()
    xs, ys = [], []
    for name in font.getGlyphOrder():
        b = BoundsPen(new_glyphs)
        new_glyphs[name].draw(b)
        if b.bounds:
            hmtx[name] = (hmtx[name][0], b.bounds[0])
            xs += [b.bounds[0], b.bounds[2]]
            ys += [b.bounds[1], b.bounds[3]]

    upem = EM_PX * P
    top.FontMatrix = [1 / upem, 0, 0, 1 / upem, 0, 0]
    top.FontBBox = [min(xs), min(ys), max(xs), max(ys)]
    head = font["head"]
    head.unitsPerEm = upem
    head.xMin, head.yMin, head.xMax, head.yMax = top.FontBBox

    # line metrics: W95FA's own, rounded to whole pixels (10 up, 2 down, so a
    # line is one em). Accented capitals reach above it, as in W95FA; the
    # win metrics (used for clipping) cover the full ink.
    hhea, os2 = font["hhea"], font["OS/2"]
    ascent = px(hhea.ascent) * P
    descent = px(-hhea.descent) * P
    hhea.ascent, hhea.descent, hhea.lineGap = ascent, -descent, 0
    os2.sTypoAscender, os2.sTypoDescender, os2.sTypoLineGap = ascent, -descent, 0
    os2.usWinAscent, os2.usWinDescent = max(ys), -min(ys)
    os2.fsSelection |= 1 << 7  # USE_TYPO_METRICS
    hhea.advanceWidthMax = max(a for a, _ in hmtx.metrics.values())
    for attr in ("sxHeight", "sCapHeight"):
        if hasattr(os2, attr):
            setattr(os2, attr, round(getattr(os2, attr) / PIXEL) * P)
    os2.xAvgCharWidth = round(os2.xAvgCharWidth / PIXEL) * P
    post = font["post"]
    post.underlinePosition = -P
    post.underlineThickness = P

    # a new name, as the OFL asks of modified versions
    cff.fontNames = [NAME]
    top.FullName = top.FamilyName = NAME
    if hasattr(top, "Notice"):
        top.Notice = "Linix95: W95FA by Alina Sava (FontsArena), snapped to its pixel grid."
    table = font["name"]
    for rec in list(table.names):
        if rec.nameID in (1, 4, 16):
            table.setName(NAME, rec.nameID, rec.platformID, rec.platEncID, rec.langID)
        elif rec.nameID in (3, 6):
            table.setName(NAME + "-Regular", rec.nameID, rec.platformID, rec.platEncID, rec.langID)
        elif rec.nameID == 5:
            table.setName("Version 1.002; Linix95 (derived from W95FA)", rec.nameID,
                          rec.platformID, rec.platEncID, rec.langID)

    font.save(OUT)
    print(f"{OUT}: em {EM_PX} px, ascent {ascent // P} px, descent {descent // P} px")


if __name__ == "__main__":
    main()
