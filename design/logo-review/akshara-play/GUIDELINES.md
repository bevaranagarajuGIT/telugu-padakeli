# Telugu Padakeli — Akshara play

**Selected concept B. Review kit only; not approved for integration or merge.**
The shipping icon, platform asset catalogs and app configuration remain unchanged.

## Idea

The Telugu **ప** sits in a cut-corner word tile. A separate corner suggests the
next piece of a word. The full name remains **తెలుగు పదకేళి / Telugu Padakeli**.
The symbol is intended for all ages, not only the children's activities.

## Colour and typography

| Role | HEX | RGB |
|---|---|---|
| Existing app purple | `#873AF2` | 135, 58, 242 |
| Name / supporting ink | `#101820` | 16, 24, 32 |
| Reversed artwork | `#FFFFFF` | 255, 255, 255 |
| Single-colour black | `#000000` | 0, 0, 0 |

Use the colour logo on white and the white version on dark or purple backgrounds.
Colour is not required for recognition. Do not recolour individual Telugu strokes.
Print colour matching and Pantone selection require a physical proof; RGB values
are the authoritative values for this digital review.

Noto Sans Telugu Bold and Roboto Medium are intentionally retained from the app.
HarfBuzz shapes the Telugu before conversion to paths; the SVGs contain no live
text or font dependency. This is a licensed-font wordmark, not an exclusive font.
Licenses: [Noto OFL](../../../assets/fonts/OFL.txt) and
[Roboto Apache 2.0](../../../assets/fonts/Roboto-LICENSE.txt).

## Space, scale and use

- Keep at least one floating-corner width (44 units on the 256-unit symbol canvas)
  clear around standalone marks. The SVG canvas padding is not extra clear space.
- Prefer the standalone symbol at 32 px or larger; use the dedicated favicon cut
  for browser tabs at 16–32 px. At 16 px the tile identifies the brand; it is not
  a substitute for a readable Telugu label.
- Use horizontal logos at 320 px or wider and stacked logos at 192 px or wider.
  At smaller sizes, use the symbol beside actual accessible app-name text.
- Keep the bilingual name treatment and its proportions intact. Do not stretch,
  rotate, add shadows, restore the old illustration inside it, or add a tagline.
- Purple/ink/white masters are SVGs. Opaque square app-icon PNGs include the
  background; platform masks should supply their final corner shape.

## Files and platform notes

`symbol-*`, `horizontal-*`, `stacked-*` and `wordmark-*` provide colour, black and
white SVGs. `app-icon.svg` and its PNG exports have an opaque purple background.
`favicon.svg` omits the detached corner so it does not turn into a stray pixel.
`favicon.ico` contains the exact 16 px and 32 px exported PNGs.

The transparent Android foreground is inset into the central safe-zone circle;
pair it with `#873AF2`. If it is later integrated, avoid adding a second foreground
inset in the launcher generator. Circular and rounded-square samples are review
simulations, not screenshots from a native launcher.

`site.webmanifest` is an unconnected review manifest, not an application config.
`exports.json` records exact PNG filenames and dimensions.

## Rebuilding and approval

Run `build_akshara_kit.py` from a Python environment containing `fonttools` and
`uharfbuzz`. It reads the selected v2 study and writes SVG masters plus export
metadata only. PNGs are browser-rendered from those exact SVGs at their named
dimensions. Serve the repository root locally to view `index.html`.
After rendering the PNGs, run `build_akshara_kit.py --package-icons` to validate
their dimensions and rebuild the multi-size favicon ICO.

Before rollout: obtain visual approval, conduct a trademark/similarity search,
integrate the chosen assets on this review branch, and review the resulting
platform icons before merging. No trademark clearance is claimed.
