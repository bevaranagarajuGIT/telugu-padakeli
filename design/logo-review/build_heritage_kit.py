"""Build a reference-faithful, review-only raster/vector heritage logo kit.

Run with the generated lettering-free PNG as the positional argument on first
use. Subsequent builds reuse sources/heritage-plate.webp. Pillow, fonttools and
uharfbuzz are required. PNG exports are rendered separately in the browser.
"""

import argparse
import base64
import json
from html import escape
from pathlib import Path

from PIL import Image, ImageDraw

from generate import TELUGU, outline


OUT = Path(__file__).resolve().parent / "heritage-review"
NAME = "తెలుగు పదకేళి"
LETTERS = ("ప", "ద", "కే", "ళి")
MAROON = "#590D1B"
TILE_CROPS = (
    (342, 330, 624, 612),
    (625, 330, 913, 612),
    (342, 614, 624, 900),
    (625, 614, 913, 900),
)
ICON_POSITIONS = ((56, 56), (520, 56), (56, 520), (520, 520))


def image_uri(path):
    return "data:image/webp;base64," + base64.b64encode(path.read_bytes()).decode()


def svg(title, contents, width=1024, height=1024):
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" '
        f'viewBox="0 0 {width} {height}" role="img" aria-labelledby="title">'
        f'<title id="title">{escape(title)} - review only</title>{contents}</svg>\n'
    )


def gold():
    return (
        '<defs><linearGradient id="gold" x1="0" y1="0" x2=".3" y2="1">'
        '<stop stop-color="#FFF1AA"/><stop offset=".24" stop-color="#F6D878"/>'
        '<stop offset=".55" stop-color="#D6A444"/><stop offset=".8" stop-color="#F0CD6F"/>'
        '<stop offset="1" stop-color="#B37B2D"/></linearGradient>'
        '<filter id="relief" x="-.15" y="-.15" width="1.3" height="1.4" '
        'color-interpolation-filters="sRGB">'
        '<feDropShadow dx="0" dy="3" stdDeviation="1.5" flood-color="#2B1007" '
        'flood-opacity=".8"/></filter></defs>'
    )


def lettering(text, box, identifier, stroke=1.6):
    path = outline(text, TELUGU, box)
    return (
        f'<g id="{identifier}" aria-label="{text}">'
        f'<path d="{path}" transform="translate(0 2)" fill="#794B1B" '
        f'stroke="#512B13" stroke-width="{stroke+2}" stroke-linejoin="round"/>'
        f'<path d="{path}" fill="url(#gold)" filter="url(#relief)"/>'
        "</g>"
    )


def build_assets(source):
    sources = OUT / "sources"
    sources.mkdir(parents=True, exist_ok=True)
    plate_path = sources / "heritage-plate.webp"
    if source:
        with Image.open(source) as image:
            if image.size != (1254, 1254):
                raise ValueError("The approved clean plate must be 1254 x 1254.")
            image.convert("RGB").save(plate_path, quality=96, method=6)
    if not plate_path.is_file():
        raise FileNotFoundError("Supply the generated lettering-free plate on first build.")

    with Image.open(plate_path) as plate:
        atlas = Image.new("RGB", (1024, 1024), MAROON)
        mask = Image.new("L", (448, 448), 0)
        ImageDraw.Draw(mask).rounded_rectangle((0, 0, 447, 447), radius=56, fill=255)
        for crop, position in zip(TILE_CROPS, ICON_POSITIONS):
            tile = plate.crop(crop).resize((448, 448), Image.Resampling.LANCZOS)
            atlas.paste(tile, position, mask)
        atlas.save(sources / "icon-material.webp", quality=96, method=6)

    full = gold() + f'<image href="{image_uri(plate_path)}" width="1024" height="1024"/>'
    for index, (text, (x, y)) in enumerate(zip(LETTERS, ((313, 313), (543, 313), (313, 545), (543, 545)))):
        full += lettering(text, (x, y, 166, 145), f"letter-{index}")
    full += lettering(NAME, (246, 808, 532, 64), "brand-name", .7)
    (OUT / "emblem.svg").write_text(svg(NAME, full), encoding="utf-8")

    icon = (
        gold()
        + f'<image href="{image_uri(sources / "icon-material.webp")}" width="1024" height="1024"/>'
        + '<rect x="22" y="22" width="980" height="980" rx="72" fill="none" '
        'stroke="url(#gold)" stroke-width="8"/>'
    )
    for index, (text, (x, y)) in enumerate(zip(LETTERS, ICON_POSITIONS)):
        icon += lettering(text, (x + 78, y + 78, 292, 292), f"letter-{index}", 2.4)
    (OUT / "icon.svg").write_text(svg("పదకేళి - carved wood and gold app-icon adaptation", icon), encoding="utf-8")
    wordmark = gold() + lettering(NAME, (8, 8, 624, 96), "brand-name", .7)
    (OUT / "wordmark.svg").write_text(svg(NAME, wordmark, 640, 112), encoding="utf-8")

    manifest = {
        "status": "Review only; not installed, approved for rollout or trademark-cleared",
        "reference": "User-provided Nano Banana heritage emblem, attachment 2ca62b31-5c3e-48a6-b9fd-f958dc689090",
        "name": NAME,
        "reading_order": list(LETTERS),
        "lettering": "Noto Sans Telugu Bold, HarfBuzz-shaped and outlined; all generated lettering removed",
        "medium": "Hybrid raster material artwork and editable vector lettering; not an all-vector master",
        "produce": [{
            "id": "heritage-plate",
            "output_path": "sources/heritage-plate.webp",
            "strategy": "Reference-guided AI cleanup: remove all text, preserve ornamental composition and materials",
            "dimensions": [1254, 1254],
            "transparency": False,
        }],
        "direct": [{
            "id": "icon-material",
            "output_path": "sources/icon-material.webp",
            "strategy": "Crop the same four carved tiles and arrange them more tightly on maroon",
            "dimensions": [1024, 1024],
            "transparency": False,
            "source_crops": TILE_CROPS,
        }],
        "semantic": [
            {"id": "lettering", "implementation": "Outlined shaped paths layered with gold highlights and offset relief shadows"},
            {"id": "review-page", "implementation": "Responsive HTML proof: full emblem, adapted icon, real-size comparisons, header and illustrative launcher placement"},
        ],
        "small_size_limit": "At 32 px the gold-and-wood tile silhouette is the primary cue; fine ornament and every Telugu stroke are not claimed readable.",
        "execution_order": ["Clean plate", "Crop tile materials", "Shape and outline Telugu", "Browser PNG exports", "Desktop/mobile and exact-size review"],
        "assumptions": ["The user's supplied composition is the visual authority", "No shipping branding changes"],
    }
    (OUT / "manifest.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", nargs="?", type=Path)
    args = parser.parse_args()
    build_assets(args.source)
    print("HERITAGE_SVG_READY: full emblem, matching icon, Telugu wordmark and provenance.")


if __name__ == "__main__":
    main()
