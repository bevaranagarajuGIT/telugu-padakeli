"""Render two richer finishes of the selected B mark for comparison only."""

import copy
from pathlib import Path
from xml.etree import ElementTree as ET


HERE = Path(__file__).resolve().parent
OUT = HERE / "rich-vibrant"
NS = "http://www.w3.org/2000/svg"
ET.register_namespace("", NS)
SOURCE = ET.parse(HERE / "b-akshara-symbol-v2.svg").getroot()
SHAPES = list(SOURCE.find(f"{{{NS}}}g"))


def node(parent, name, **attributes):
    return ET.SubElement(
        parent,
        f"{{{NS}}}{name}",
        {key.replace("_", "-"): str(value) for key, value in attributes.items()},
    )


def artwork(parent, index, **attributes):
    result = copy.deepcopy(SHAPES[index])
    result.attrib.update(
        {key.replace("_", "-"): str(value) for key, value in attributes.items()}
    )
    parent.append(result)
    return result


def svg(title):
    root = ET.Element(
        f"{{{NS}}}svg",
        {
            "viewBox": "0 0 1024 1024",
            "width": "1024",
            "height": "1024",
            "role": "img",
            "aria-labelledby": "title",
        },
    )
    node(root, "title", id="title").text = title
    node(root, "desc").text = (
        "Two-finish review of the selected Telugu pa word-tile identity. "
        "Not approved, not installed, and not a native launcher screenshot."
    )
    return root


def gradient(defs, name, stops, **attributes):
    result = node(defs, "linearGradient", id=name, **attributes)
    for offset, color in stops:
        node(result, "stop", offset=offset, stop_color=color)


def dimensional():
    root = svg("Telugu Padakeli — dimensional finish study")
    defs = node(root, "defs")
    gradient(defs, "housing", [("0%", "#873AF2"), ("48%", "#6224CC"), ("100%", "#0046BB")],
             x1="0%", y1="0%", x2="90%", y2="100%")
    gradient(defs, "blue-plane", [("0%", "#006EFF"), ("100%", "#0046BB")],
             x1="0%", y1="0%", x2="100%", y2="100%")
    gradient(defs, "porcelain", [("0%", "#FFFFFF"), ("45%", "#FFFFFF"), ("100%", "#D5E2FF")],
             x1="10%", y1="0%", x2="90%", y2="100%")
    gradient(defs, "tile-edge", [("0%", "#A3BCF7"), ("100%", "#7195DB")],
             x1="0%", y1="0%", x2="0%", y2="100%")
    gradient(defs, "gold", [("0%", "#FFF5B8"), ("38%", "#FFD700"), ("100%", "#FF9D00")],
             x1="0%", y1="0%", x2="90%", y2="100%")
    shadow = node(defs, "filter", id="cast-shadow", x="-30%", y="-30%", width="170%", height="180%",
                  color_interpolation_filters="sRGB")
    node(shadow, "feDropShadow", dx="0", dy="8", stdDeviation="6", flood_color="#190B52", flood_opacity=".48")
    node(root, "rect", width="1024", height="1024", fill="url(#housing)")
    node(root, "path", d="M1024 296V1024H296Z", fill="url(#blue-plane)")
    node(root, "path", d="M1024 296L296 1024", fill="none", stroke="#72B8FF", stroke_width="3", opacity=".3")
    mark = node(root, "g", transform="translate(81.92 81.92) scale(3.36)", filter="url(#cast-shadow)")
    artwork(mark, 0, transform="translate(0 10)", fill="url(#tile-edge)")
    artwork(mark, 0, fill="url(#porcelain)")
    node(mark, "path", d="M68 29H143M29 68Q29 29 68 29M29 68V180", fill="none",
         stroke="#FFFFFF", stroke_width="1.5", stroke_linecap="round", opacity=".9")
    artwork(mark, 1, transform="translate(0 7)", fill="#C57900")
    artwork(mark, 1, fill="url(#gold)")
    node(mark, "path", d="M200 21H228Q235 21 235 28", fill="none", stroke="#FFF8D6",
         stroke_width="1.2", stroke_linecap="round", opacity=".9")
    return root


def vibrant():
    root = svg("Telugu Padakeli — vibrant 2D finish study")
    node(root, "rect", width="1024", height="1024", fill="#873AF2")
    node(root, "path", d="M0 0H1024L0 1024Z", fill="#006EFF")
    mark = node(root, "g", transform="translate(81.92 81.92) scale(3.36)")
    artwork(mark, 0, fill="#FFFFFF")
    artwork(mark, 1, fill="#FFD700")
    return root


def main():
    OUT.mkdir(exist_ok=True)
    for filename, root in [
        ("dimensional-v1.svg", dimensional()),
        ("vibrant-2d-v1.svg", vibrant()),
    ]:
        ET.indent(root, space="  ")
        target = OUT / filename
        ET.ElementTree(root).write(target, encoding="utf-8", xml_declaration=True)
        print(target.relative_to(HERE.parent.parent))


if __name__ == "__main__":
    main()
