# The logo of Flight Manual

The mark is an open book with a gold light along its spine. It is one family with the logo of [Hangar Floor](https://github.com/beetlebugorg/hangar-floor): a wide hangar with its door open, in the same gold light. The two logos share the grid, the palette, and the pixel alphabet of the names. The owner selected them on 2026-12-02 ([hangar-floor#60](https://github.com/beetlebugorg/hangar-floor/issues/60)).

## Files

| File | Use |
|---|---|
| `mark.svg`, `favicon.svg` | The mark in color, on a 32 x 32 grid. The docs site shows `mark.svg` in its header, and the style `modern` has `favicon.svg` as its icon. |
| `mark-ink.svg`, `mark-paper.svg` | The mark in one color, for a light and a dark background. The lit parts are cut out. |
| `name-light.svg`, `name-dark.svg` | The mark with the name, for a light and a dark background. The README shows them. |
| `favicon-N.png` | The mark at 16, 32, 48, 64, 128, 192, 256, and 512 px. |
| `favicon.ico` | 16, 32, and 48 px. |
| `apple-touch-icon.png` | 180 px. |
| `social.svg`, `social.png` | The social picture, 1280 x 640. The docs site names `social.png` as `og:image`. |
| `lib/logo.tcl`, `tools/logo.tcl` | The source from Hangar Floor: the shapes and the writer of the SVG files. |

## Make the files again

The SVG files come from the Tcl source. Each run gives the same bytes, and `tests/brand.sh` checks it in CI. Run these commands from the top of the repository. The PNG and ICO files come from the SVG files, through the local programs `rsvg-convert` and ImageMagick:

```sh
ztcl --allow file,channels --tclsh brand/tools/logo.tcl flight-manual brand
cd brand
for s in 16 32 48 64 128 192 256 512; do rsvg-convert -w $s -h $s -o favicon-$s.png mark.svg; done
rsvg-convert -w 180 -h 180 -o apple-touch-icon.png mark.svg
rsvg-convert -w 1280 -h 640 -o social.png social.svg
magick favicon-16.png favicon-32.png favicon-48.png favicon.ico
```

Keep the shapes and the colors as they are. A change to one logo changes the family: ask the owner first.
