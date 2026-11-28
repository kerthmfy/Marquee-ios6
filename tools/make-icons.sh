#!/bin/bash
# Render every Marquee icon from the single master, docs/brand/marquee-icon.svg.
#
#   ./tools/make-icons.sh                 # device icons + the Cydia display icon
#   ./tools/make-icons.sh --repo-icon P   # also drop the display icon into a
#                                         # repo checkout at docs/assets/icons/marquee.png
#
# Two flavours come out of the one master:
#
#   Marquee/Resources/Icon*.png        full-bleed squares, no gloss. iOS 6 masks
#                                      the corners and adds the shine itself, so
#                                      baking either in would double up.
#   docs/brand/marquee-icon-512.png    rounded superellipse corners with the gloss,
#                                      for places that show the PNG as-is: Cydia,
#                                      the repo site, GitHub. Alpha outside the shape.
#
# Rendering needs one SVG rasteriser: rsvg-convert if installed, otherwise macOS
# Quick Look (qlmanage). Masking and resampling use python3 with Pillow.
set -euo pipefail

APP_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
MASTER="$APP_ROOT/docs/brand/marquee-icon.svg"
ICON_DIR="$APP_ROOT/Marquee/Resources"
DISPLAY_ICON="$APP_ROOT/docs/brand/marquee-icon-512.png"
REPO_ICON=""

# Device icon sizes: iPhone (57/114) and iPad (72/144).
DEVICE_SIZES=(57 114 72 144)

usage() {
  cat <<'USAGE'
Usage: ./tools/make-icons.sh [options]

  --repo-icon PATH   Copy the rounded display icon to PATH as well, e.g.
                     ../repo/docs/assets/icons/marquee.png
  -h, --help         Show this help
USAGE
}

while [ $# -gt 0 ]; do
  case "$1" in
    --repo-icon)
      [ $# -ge 2 ] || { echo "--repo-icon needs a value" >&2; exit 2; }
      REPO_ICON="$2"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

[ -f "$MASTER" ] || { echo "missing master: $MASTER" >&2; exit 1; }
[ -d "$ICON_DIR" ] || { echo "missing icon directory: $ICON_DIR" >&2; exit 1; }
command -v python3 >/dev/null || { echo "python3 is required" >&2; exit 1; }

SCRATCH="$(mktemp -d "${TMPDIR:-/tmp}/marquee-icons.XXXXXX")"
trap 'rm -rf "$SCRATCH"' EXIT

# One rasteriser, picked once and used for every size.
if command -v rsvg-convert >/dev/null; then
  RENDERER=rsvg
elif command -v qlmanage >/dev/null; then
  RENDERER=quicklook
else
  echo "need rsvg-convert (librsvg) or qlmanage to rasterise $MASTER" >&2
  exit 1
fi

render() { # render <svg> <pixels> <out.png>
  local svg="$1" size="$2" out="$3"
  case "$RENDERER" in
    rsvg)
      rsvg-convert --width "$size" --height "$size" --output "$out" "$svg"
      ;;
    quicklook)
      local dir
      dir="$(dirname "$out")"
      rm -f "$dir/$(basename "$svg").png"
      qlmanage -t -s "$size" -o "$dir" "$svg" >/dev/null 2>&1
      mv "$dir/$(basename "$svg").png" "$out"
      ;;
  esac
  [ -s "$out" ] || { echo "renderer produced nothing for $svg at ${size}px" >&2; exit 1; }
}

# The device variant is the same artwork without the gloss layer. The gloss sits
# in its own <g id="gloss"> so it can be lifted out without touching the art.
NO_GLOSS="$SCRATCH/marquee-icon-nogloss.svg"
python3 - "$MASTER" "$NO_GLOSS" <<'PY'
import re
import sys

source, destination = sys.argv[1:3]
svg = open(source, encoding="utf-8").read()
stripped, count = re.subn(
    r'[ \t]*<g id="gloss">.*?</g>\n?', "", svg, flags=re.S
)
if count != 1:
    raise SystemExit("expected exactly one <g id=\"gloss\"> in %s" % source)
open(destination, "w", encoding="utf-8").write(stripped)
PY

render "$NO_GLOSS" 1024 "$SCRATCH/device-1024.png"
render "$MASTER" 1024 "$SCRATCH/display-1024.png"

# Downsample the flat device art to each exact size, opaque.
python3 - "$SCRATCH/device-1024.png" "$ICON_DIR" "${DEVICE_SIZES[@]}" <<'PY'
import sys
from PIL import Image

source, out_dir = sys.argv[1:3]
sizes = [int(value) for value in sys.argv[3:]]
art = Image.open(source).convert("RGB")
for size in sizes:
    name = {57: "Icon.png", 114: "Icon@2x.png", 72: "Icon-72.png", 144: "Icon-72@2x.png"}[size]
    art.resize((size, size), Image.LANCZOS).save(out_dir + "/" + name)
    print("wrote %s (%dx%d)" % (name, size, size))
PY

# The display copy keeps its gloss and gets a continuous-curvature corner, the
# way SpringBoard masks an icon. The mask is drawn oversized and resampled so
# the curve stays smooth at 512.
python3 - "$SCRATCH/display-1024.png" "$DISPLAY_ICON" <<'PY'
import math
import sys

from PIL import Image, ImageDraw

source, destination = sys.argv[1:3]
SIZE = 512
SUPER = 4096            # mask supersampling canvas
EXPONENT = 4.4          # superellipse: 2 is an ellipse, higher is squarer

art = Image.open(source).convert("RGB").resize((SIZE, SIZE), Image.LANCZOS)

mask = Image.new("L", (SUPER, SUPER), 0)
draw = ImageDraw.Draw(mask)
half = SUPER / 2.0
points = []
steps = 240
for i in range(steps):
    angle = 2 * math.pi * i / steps
    cos, sin = math.cos(angle), math.sin(angle)
    x = half * math.copysign(abs(cos) ** (2.0 / EXPONENT), cos)
    y = half * math.copysign(abs(sin) ** (2.0 / EXPONENT), sin)
    points.append((half + x, half + y))
draw.polygon(points, fill=255)
mask = mask.resize((SIZE, SIZE), Image.LANCZOS)

out = art.convert("RGBA")
out.putalpha(mask)
out.save(destination)
print("wrote %s (%dx%d, rounded)" % (destination.rsplit("/", 1)[-1], SIZE, SIZE))
PY

if [ -n "$REPO_ICON" ]; then
  [ -d "$(dirname "$REPO_ICON")" ] || {
    echo "no such directory: $(dirname "$REPO_ICON")" >&2
    exit 1
  }
  cp "$DISPLAY_ICON" "$REPO_ICON"
  echo "copied the display icon to $REPO_ICON"
fi

echo "Icons rendered from $MASTER"
