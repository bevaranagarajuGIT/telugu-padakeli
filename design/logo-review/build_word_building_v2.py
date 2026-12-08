"""Refine the selected word-building concept without changing shipping assets."""

from html import escape
from pathlib import Path

from generate import TELUGU, outline


OUT = Path(__file__).resolve().parent / "brand-reset" / "word-building-v2"
INK = "#102D42"
LETTERS = ("ప", "ద", "కే", "ళి")
CENTERS = ((298, 296), (726, 296), (298, 728), (726, 728))
COLORS = ("mango", "coral", "turquoise", "mango")


def document(title, contents, width=1024, height=1024):
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" '
        f'viewBox="0 0 {width} {height}" role="img" aria-labelledby="title">'
        f'<title id="title">{escape(title)} — review only</title>{contents}</svg>\n'
    )


def materials():
    definitions = []
    for name, light, face, shade, side in (
        ("mango", "#FFDF85", "#FFC341", "#F5AD2C", "#BC751D"),
        ("coral", "#FFB39B", "#FF896C", "#F2765C", "#BA4F3A"),
        ("turquoise", "#89EBDF", "#4AD7CB", "#31BEB7", "#167E84"),
    ):
        definitions.append(
            f'<linearGradient id="{name}" x2=".28" y2="1">'
            f'<stop stop-color="{light}"/><stop offset=".5" stop-color="{face}"/>'
            f'<stop offset="1" stop-color="{shade}"/></linearGradient>'
            f'<linearGradient id="{name}-side" x2="0" y2="1">'
            f'<stop stop-color="{shade}"/><stop offset="1" stop-color="{side}"/>'
            "</linearGradient>"
        )
    return (
        "<defs>"
        + "".join(definitions)
        + '<linearGradient id="bevel" x2=".25" y2="1">'
        '<stop stop-color="#FFF" stop-opacity=".85"/>'
        '<stop offset=".48" stop-color="#FFF" stop-opacity=".16"/>'
        '<stop offset="1" stop-color="#FFF" stop-opacity="0"/></linearGradient>'
        '<filter id="piece-shadow" x="-.2" y="-.2" width="1.4" height="1.5" '
        'color-interpolation-filters="sRGB">'
        '<feDropShadow dx="0" dy="14" stdDeviation="9" flood-color="#001B27" '
        'flood-opacity=".38"/></filter></defs>'
    )


def pieces():
    result = [
        '<path id="word-path" d="M298 296H726L298 728H726" fill="none" '
        'stroke="#C5E7E5" stroke-width="24" stroke-linecap="round" '
        'stroke-linejoin="round"/>'
    ]
    for index, ((cx, cy), color, letter) in enumerate(zip(CENTERS, COLORS, LETTERS)):
        x, y = cx - 192, cy - 192
        glyph = outline(letter, TELUGU, (cx - 160, cy - 156, 320, 312))
        result.append(
            f'<g id="piece-{index}" aria-label="{letter}">'
            f'<rect x="{x}" y="{y+12}" width="384" height="384" rx="96" '
            f'fill="url(#{color}-side)" filter="url(#piece-shadow)"/>'
            f'<rect x="{x}" y="{y}" width="384" height="384" rx="96" '
            f'fill="url(#{color})"/>'
            f'<rect x="{x+6}" y="{y+6}" width="372" height="372" rx="90" '
            'fill="none" stroke="url(#bevel)" stroke-width="8"/>'
            f'<rect x="{x+15}" y="{y+15}" width="354" height="354" rx="81" '
            'fill="none" stroke="#FFF" stroke-opacity=".15" stroke-width="2"/>'
            f'<path id="glyph-{index}" data-letter="{letter}" fill="{INK}" d="{glyph}"/>'
            "</g>"
        )
    return "".join(result)


def muggu():
    # Looping diagonals weave around a small dot lattice, rather than a temple frame.
    result = [
        '<g fill="none" stroke="#FFDF85" stroke-width="3.5" stroke-linecap="round" '
        'stroke-linejoin="round">'
    ]
    loops = (
        "M0-112C-24-136-48-112-24-88L88 24C112 48 136 24 112 0L0-112Z",
        "M-72-24L24 72Q48 96 48 72Q48 60 36 48L-48-36Q-72-60-72-24Z",
    )
    for loop in loops:
        for angle in (0, 90, 180, 270):
            result.append(f'<path d="{loop}" transform="rotate({angle})"/>')
    result.append("</g>")
    for x, y in ((-32, -32), (32, -32), (0, 0), (-32, 32), (32, 32)):
        result.append(f'<circle cx="{x}" cy="{y}" r="5" fill="#FFDF85"/>')
    return "".join(result)


def main():
    OUT.mkdir(exist_ok=True)
    artwork = materials() + pieces()
    (OUT / "icon.svg").write_text(
        document(
            "పదకేళి — larger Telugu letters and a simple word path",
            f'<rect width="1024" height="1024" fill="{INK}"/>' + artwork,
        ),
        encoding="utf-8",
    )
    (OUT / "website-art.svg").write_text(
        document(
            "Word-building website artwork with restrained muggu",
            f'<rect width="1600" height="560" fill="{INK}"/>'
            + materials()
            + '<g id="muggu" opacity=".17">'
            + '<g transform="translate(286 278) scale(.8)">'
            + muggu()
            + '</g><g transform="translate(1314 278) scale(.8)">'
            + muggu()
            + "</g></g>"
            + '<g transform="translate(534 8) scale(.52)">'
            + pieces()
            + "</g>",
            1600,
            560,
        ),
        encoding="utf-8",
    )
    print("Built a vector-led revision: larger authentic Telugu, three tile colours, simple Z path.")
    print("Muggu appears only in the larger website artwork; the icon has no ornament.")


if __name__ == "__main__":
    main()
