"""Build correctly shaped Telugu reference artwork for two new brand concepts."""

from html import escape
from pathlib import Path

from generate import TELUGU, outline


HERE = Path(__file__).resolve().parent
OUT = HERE / "brand-reset"


def path(text, box, fill, centered=True):
    return (
        f'<path fill="{fill}" d="{outline(text, TELUGU, box, center=centered)}"/>'
    )


def save(name, title, contents, width=1024, height=1024):
    (OUT / name).write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {width} {height}" '
        f'width="{width}" height="{height}" role="img" aria-labelledby="title">'
        f'<title id="title">{escape(title)} — concept, not approved</title>'
        f"{contents}</svg>\n",
        encoding="utf-8",
    )


def letter_symbol(box=(196, 160, 632, 704), fill="#FFCA35"):
    return path("ప", box, fill)


def assembly_symbol():
    centers = [(288, 290), (728, 290), (288, 730), (728, 730)]
    colors = ["#FFCA35", "#FF7656", "#49DCC0", "#A9A3FF"]
    letters = ["ప", "ద", "కే", "ళి"]
    result = (
        '<path d="M288 290H728C910 290 910 510 510 510'
        'S106 730 288 730H728" fill="none" stroke="#D3E5ED" '
        'stroke-width="36" stroke-linecap="round"/>'
    )
    for (x, y), color, letter in zip(centers, colors, letters):
        # Full rounded game pieces, never a folded page or a paper-white tile.
        result += (
            f'<rect x="{x-170}" y="{y-170}" width="340" height="340" rx="112" '
            f'fill="{color}"/>'
            + path(letter, (x - 130, y - 120, 260, 240), "#102D42")
        )
    return result


def wordmark(style):
    if style == "letter":
        return (
            path("తెలుగు", (12, 4, 170, 45), "#006A66", False)
            + path("పదకేళి", (4, 57, 392, 118), "#073D3A", False)
            + '<path d="M18 194Q146 206 290 190" fill="none" stroke="#EB5B42" '
            'stroke-width="9" stroke-linecap="round"/>'
        )
    return (
        path("తెలుగు", (7, 5, 170, 44), "#145D91", False)
        + path("పదకేళి", (4, 57, 392, 118), "#102D42", False)
        + '<path d="M18 194H82M112 194H176M206 194H270" fill="none" '
        'stroke="#008C79" stroke-width="9" stroke-linecap="round"/>'
        '<circle cx="298" cy="194" r="7" fill="#EB5B42"/>'
    )


def main():
    OUT.mkdir(exist_ok=True)
    save(
        "letter-reference.svg",
        "Concept one — Telugu pa as the hero",
        '<rect width="1024" height="1024" fill="#006A66"/>' + letter_symbol(),
    )
    save(
        "assembly-reference.svg",
        "Concept two — joining pa, da, ke, li into Padakeli",
        '<rect width="1024" height="1024" fill="#102D42"/>' + assembly_symbol(),
    )
    save("letter-symbol.svg", "Telugu pa brand symbol", letter_symbol(fill="#006A66"))
    save("assembly-symbol.svg", "Connected Telugu word pieces", assembly_symbol())
    for style in ["letter", "assembly"]:
        save(f"{style}-wordmark.svg", "తెలుగు పదకేళి", wordmark(style), 416, 216)
    save(
        "letter-wordmark-reverse.svg",
        "తెలుగు పదకేళి",
        wordmark("letter").replace("#006A66", "#FFFFFF").replace("#073D3A", "#FFFFFF").replace("#EB5B42", "#FFCA35"),
        416,
        216,
    )
    print("Built two symbol directions and correctly shaped Telugu name treatments.")


if __name__ == "__main__":
    main()
