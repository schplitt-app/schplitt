#!/bin/sh
# Makes the static fonts of the PDF report (assets/fonts/report/): Regular
# and Bold of the app's variable font at its smallest optical size, and of
# Noto Sans as the fallback for Greek and Cyrillic. The pdf package draws
# only a variable font's default instance, which for Bricolage Grotesque
# is ExtraBold at display size.
#
# Runs fontTools in a throwaway Python container, so nothing is installed
# here: sh tool/make_report_fonts.sh (from app/, with podman or docker).
set -eu

NOTO_COMMIT=8b0a1d0f5983c89bc2b93f1b5fb55f9e252744b5 # google/fonts
FONTTOOLS=4.61.1

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
curl -sfL -o "$work/NotoSans.ttf" \
  "https://raw.githubusercontent.com/google/fonts/$NOTO_COMMIT/ofl/notosans/NotoSans%5Bwdth,wght%5D.ttf"
cp assets/fonts/BricolageGrotesque.ttf "$work/"
mkdir -p assets/fonts/report

engine=$(command -v podman || command -v docker)
"$engine" run --rm -v "$work:/src:ro,Z" -v "$PWD/assets/fonts/report:/out:Z" \
  docker.io/library/python:3.13-slim sh -c "
pip install -q --root-user-action=ignore fonttools==$FONTTOOLS && python -I - <<'PY'
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer
for name in ['BricolageGrotesque', 'NotoSans']:
    axes = {
        a.axisTag: a.minValue if a.axisTag == 'opsz' else a.defaultValue
        for a in TTFont(f'/src/{name}.ttf')['fvar'].axes
    }
    for style, weight in [('Regular', 400), ('Bold', 700)]:
        static = instancer.instantiateVariableFont(
            TTFont(f'/src/{name}.ttf'), {**axes, 'wght': weight},
            updateFontNames=True)
        # Keeps the source's date, so the files come out the same.
        static.recalcTimestamp = False
        static.save(f'/out/{name}-{style}.ttf')
PY"
