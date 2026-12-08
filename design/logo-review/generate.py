"""Generate review-only logo studies using the app's licensed, shaped fonts.

Requires fonttools and uharfbuzz. Run from any directory with this script's
Python environment. No shipping assets, launcher icons or app code are changed.
"""

from html import escape
from pathlib import Path

import uharfbuzz as hb
from fontTools.pens.boundsPen import BoundsPen
from fontTools.pens.recordingPen import RecordingPen
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont


HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
TELUGU = ROOT / "assets/fonts/NotoSansTelugu-Bold.ttf"
ENGLISH = ROOT / "assets/fonts/Roboto-Medium.ttf"
INK = "#101820"
NAME = "తెలుగు పదకేళి"
VERSION = 2


def outline(text, font_path, box, center=True):
    data = font_path.read_bytes()
    face = hb.Face(data)
    font = hb.Font(face)
    font.scale = (face.upem, face.upem)
    buffer = hb.Buffer()
    buffer.add_str(text)
    buffer.guess_segment_properties()
    hb.shape(font, buffer)
    with TTFont(font_path) as source:
        glyphs = source.getGlyphSet()
        names = source.getGlyphOrder()
        recording = RecordingPen()
        x = y = 0
        for info, position in zip(buffer.glyph_infos, buffer.glyph_positions):
            if info.codepoint == 0:
                raise ValueError(f"Missing glyph in {font_path.name}: {text!r}")
            glyphs[names[info.codepoint]].draw(
                TransformPen(
                    recording,
                    (1, 0, 0, 1, x + position.x_offset, y + position.y_offset),
                )
            )
            x += position.x_advance
            y += position.y_advance
        bounds_pen = BoundsPen(glyphs)
        recording.replay(bounds_pen)
        left, bottom, right, top = bounds_pen.bounds
        target_x, target_y, width, height = box
        scale = min(width / (right - left), height / (top - bottom))
        if center:
            target_x += (width - (right - left) * scale) / 2
        target_y += (height - (top - bottom) * scale) / 2
        svg_pen = SVGPathPen(glyphs, ntos=lambda value: f"{value:.2f}".rstrip("0").rstrip("."))
        recording.replay(
            TransformPen(
                svg_pen,
                (scale, 0, 0, -scale, target_x - left * scale, target_y + top * scale),
            )
        )
        return svg_pen.getCommands()


def svg(title, contents, width=256):
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {width} 256" '
        f'width="{width}" height="256" role="img" aria-labelledby="title">\n'
        f"  <title id=\"title\">{escape(title)} - review concept, not approved</title>\n"
        f'  <g fill="{INK}">{contents}</g>\n'
        "</svg>\n"
    )


def main():
    # A: a stepped gateway shelters two learners above separated book leaves.
    heritage = (
        '<path d="M120 28H136V44H152V60H168V76H180V140H144V112'
        'A16 16 0 0 0 112 112V140H76V76H88V60H104V44H120Z"/>'
        '<circle cx="52" cy="122" r="14"/><circle cx="204" cy="126" r="12"/>'
        '<path d="M28 148Q72 140 116 168V228Q72 200 28 208Z'
        'M140 168Q184 140 228 148V208Q184 200 140 228Z"/>'
    )
    # B: an outlined Telugu pa remains intact inside a tile with a lifted corner.
    pa = outline("ప", TELUGU, (64, 82, 128, 116))
    akshara = (
        '<path fill-rule="evenodd" d="M68 28H144L228 112V188Q228 228 188 228'
        f'H68Q28 228 28 188V68Q28 28 68 28Z {pa}"/>'
        '<rect x="192" y="20" width="44" height="44" rx="8"/>'
    )
    # C: two open word paths join at one corner, like crossing shared aksharas.
    weave = (
        '<path d="M64 32H136Q168 32 168 64V104H140V68Q140 60 132 60H68'
        'Q60 60 60 68V132Q60 140 68 140H104V168H64Q32 168 32 136V64Q32 32 64 32Z'
        'M152 88H192Q224 88 224 120V192Q224 224 192 224H120Q88 224 88 192V152'
        'H116V188Q116 196 124 196H188Q196 196 196 188V124Q196 116 188 116H152Z"/>'
    )
    wordmark = (
        f'<path d="{outline(NAME, TELUGU, (280, 68, 452, 88), center=False)}"/>'
        f'<path d="{outline("Telugu Padakeli", ENGLISH, (280, 178, 260, 24), center=False)}"/>'
    )
    concepts = [
        ("a-heritage", "Shared heritage", heritage),
        ("b-akshara", "Akshara play", akshara),
        ("c-weave", "Word weave", weave),
    ]
    for slug, title, symbol in concepts:
        for suffix, contents, width in [
            ("symbol", symbol, 256),
            ("lockup", f'<g id="symbol">{symbol}</g><g id="wordmark">{wordmark}</g>', 768),
        ]:
            target = HERE / f"{slug}-{suffix}-v{VERSION}.svg"
            target.write_text(svg(title, contents, width), encoding="utf-8")
            print(target.relative_to(ROOT))


if __name__ == "__main__":
    main()
