"""Build the user-selected B review kit; never write shipping app assets."""

import argparse
import copy
import json
import struct
from xml.etree import ElementTree as ET

from generate import ENGLISH, HERE, NAME, TELUGU, outline


NS = "http://www.w3.org/2000/svg"
ET.register_namespace("", NS)
KIT = HERE / "akshara-play"
PURPLE = "#873AF2"
INK = "#101820"
seed = ET.parse(HERE / "b-akshara-symbol-v2.svg").getroot()
SHAPES = list(seed.find(f"{{{NS}}}g"))


def element(parent, name, attributes=None):
    return ET.SubElement(parent, f"{{{NS}}}{name}", attributes or {})


def canvas(title, width, height):
    root = ET.Element(
        f"{{{NS}}}svg",
        {
            "viewBox": f"0 0 {width} {height}",
            "width": str(width),
            "height": str(height),
            "role": "img",
            "aria-labelledby": "title",
        },
    )
    element(root, "title", {"id": "title"}).text = title
    element(root, "desc").text = (
        "Telugu Padakeli, Akshara play. Selected direction, review only; "
        "not approved for rollout or merge."
    )
    return root


def symbol(parent, color, transform=None):
    attributes = {"fill": color}
    if transform:
        attributes["transform"] = transform
    group = element(parent, "g", attributes)
    for shape in SHAPES:
        group.append(copy.deepcopy(shape))


def text_paths(parent, color, telugu_box, english_box):
    group = element(parent, "g", {"fill": color})
    for text, font, box in [
        (NAME, TELUGU, telugu_box),
        ("Telugu Padakeli", ENGLISH, english_box),
    ]:
        element(group, "path", {"d": outline(text, font, box, center=False)})


def write(name, root):
    ET.indent(root, space="  ")
    target = KIT / name
    ET.ElementTree(root).write(target, encoding="utf-8", xml_declaration=True)
    print(target.relative_to(HERE.parent.parent))


def package_icons():
    for entry in json.loads((KIT / "exports.json").read_text(encoding="utf-8")):
        image = (KIT / entry["file"]).read_bytes()
        if image[:8] != b"\x89PNG\r\n\x1a\n":
            raise ValueError(f"Not a PNG: {entry['file']}")
        dimensions = struct.unpack(">II", image[16:24])
        if dimensions != (entry["size"], entry["size"]):
            raise ValueError(f"Wrong export dimensions: {entry['file']}: {dimensions}")
    images = [(size, (KIT / f"favicon-{size}.png").read_bytes()) for size in (16, 32)]
    header = struct.pack("<HHH", 0, 1, len(images))
    entries = b""
    offset = 6 + 16 * len(images)
    for size, data in images:
        entries += struct.pack("<BBBBHHII", size, size, 0, 0, 1, 32, len(data), offset)
        offset += len(data)
    (KIT / "favicon.ico").write_bytes(header + entries + b"".join(data for _, data in images))
    print("Validated 9 PNG dimensions; packaged 16/32 px favicon.ico")


def main():
    KIT.mkdir(exist_ok=True)
    for variant, mark_color, type_color in [
        ("color", PURPLE, INK),
        ("black", "#000000", "#000000"),
        ("white", "#FFFFFF", "#FFFFFF"),
    ]:
        root = canvas(f"Akshara play symbol, {variant}", 256, 256)
        symbol(root, mark_color)
        write(f"symbol-{variant}.svg", root)

        root = canvas(f"Telugu Padakeli horizontal logo, {variant}", 768, 256)
        symbol(root, mark_color)
        text_paths(root, type_color, (280, 68, 452, 88), (280, 178, 260, 24))
        write(f"horizontal-{variant}.svg", root)

        root = canvas(f"Telugu Padakeli stacked logo, {variant}", 512, 512)
        symbol(root, mark_color, "translate(128 12)")
        text_paths(root, type_color, (64, 308, 384, 88), (116, 432, 280, 24))
        write(f"stacked-{variant}.svg", root)

        root = canvas(f"Telugu Padakeli wordmark, {variant}", 512, 256)
        text_paths(root, type_color, (24, 48, 464, 96), (24, 180, 300, 24))
        write(f"wordmark-{variant}.svg", root)

    root = canvas("Telugu Padakeli opaque app icon", 1024, 1024)
    element(root, "rect", {"width": "1024", "height": "1024", "fill": PURPLE})
    symbol(root, "#FFFFFF", "translate(81.92 81.92) scale(3.36)")
    write("app-icon.svg", root)

    root = canvas("Telugu Padakeli adaptive foreground, safe-zone study", 1024, 1024)
    symbol(root, "#FFFFFF", "translate(230.4 230.4) scale(2.2)")
    write("android-adaptive-foreground.svg", root)

    root = canvas("Telugu Padakeli favicon, simplified letter tile", 256, 256)
    element(root, "rect", {"width": "256", "height": "256", "rx": "48", "fill": PURPLE})
    group = element(root, "g", {"fill": "#FFFFFF", "transform": "translate(5.12 5.12) scale(.96)"})
    # Omit the floating corner at favicon sizes; preserve the pa and cut tile.
    group.append(copy.deepcopy(SHAPES[0]))
    write("favicon.svg", root)

    exports = [
        {"source": "app-icon.svg", "file": f"app-icon-{size}.png", "size": size}
        for size in [48, 64, 180, 192, 512, 1024]
    ]
    exports += [
        {"source": "favicon.svg", "file": f"favicon-{size}.png", "size": size}
        for size in [16, 32]
    ]
    exports.append(
        {"source": "android-adaptive-foreground.svg", "file": "android-adaptive-foreground-1024.png", "size": 1024}
    )
    (KIT / "exports.json").write_text(json.dumps(exports, indent=2) + "\n", encoding="utf-8")
    manifest = {
        "name": "Telugu Padakeli",
        "short_name": "Padakeli",
        "description": "Review-only icon manifest; not connected to the application.",
        "icons": [
            {"src": f"app-icon-{size}.png", "sizes": f"{size}x{size}", "type": "image/png", "purpose": "any"}
            for size in [192, 512]
        ],
        "background_color": PURPLE,
        "theme_color": PURPLE,
        "display": "standalone",
    }
    (KIT / "site.webmanifest").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--package-icons", action="store_true", help="Validate existing PNGs and package the favicon ICO")
    args = parser.parse_args()
    if args.package_icons:
        package_icons()
    else:
        main()
