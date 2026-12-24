#!/bin/sh
# Replaces src and tests/upstream with TAChart from a revision of Lazarus: a tag, a branch or a commit.
# Usage: scripts/update.sh 27fda25d75b0a75b681d8c818da161dd52f7234a
# Then look at the changes with git diff, run tests/run.sh, and change the version in README.md.
# When arti.patch no longer fits, look at each change again.
set -e
if [ $# -ne 1 ]; then
  echo "Usage: $0 <revision of Lazarus>" >&2
  exit 2
fi
REVISION=$1
cd "$(dirname "$0")/.."
PATCH=$(pwd)/scripts/arti.patch
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
trap 'exit 1' HUP INT TERM
mkdir -p "$WORK/from" "$WORK/new/src" "$WORK/new/tests/upstream"
curl -fsSL -o "$WORK/lazarus.tar.gz" "https://github.com/fpc/Lazarus/archive/$REVISION.tar.gz"
tar -xzf "$WORK/lazarus.tar.gz" -C "$WORK/from" --strip-components 1
FROM="$WORK/from/components/tachart"
# What is left out needs other libraries or controls that Arti Studio does not have.
for file in taanimatedsource.pas taaxissource.pas tachartaxis.pas tachartaxisutils.pas \
  tachartextentlink.pas tachartliveview.pas tachartstrconsts.pas tachartutils.pas \
  tacolormap.pas tacustomfuncseries.pas tacustomseries.pas tacustomsource.pas \
  tadatatools.pas tadbsource.pas tadrawercanvas.pas tadrawutils.pas \
  taenumerators.pas taexpressionseries.pas tafitlib.pas tafitutils.pas \
  tafuncseries.pas tageometry.pas tagraph.pas taguiconnector.pas tahtml.pas \
  taintervalsources.pas talegend.pas talegendpanel.pas talinepatterns.pas \
  tamath.pas tamultiseries.pas tapolygonseries.pas taradialseries.pas taseries.pas \
  tasources.pas tastyles.pas tatextelements.pas tatools.pas tatransformations.pas \
  tatypes.pas; do
  tr -d '\r' < "$FROM/$file" > "$WORK/new/src/$file"
done
for file in AssertHelpers.pas DbTest.pas SourcesTest.pas UtilsTest.pas; do
  tr -d '\r' < "$FROM/test/$file" \
    > "$WORK/new/tests/upstream/$(printf %s "$file" | tr '[:upper:]' '[:lower:]')"
done
(cd "$WORK/new" && GIT_CEILING_DIRECTORIES="$WORK" git apply --whitespace=nowarn "$PATCH")
rm -rf src tests/upstream
mv "$WORK/new/src" src
mv "$WORK/new/tests/upstream" tests/upstream
cp "$FROM/tagraph.res" design/TAChart.dcr
find src design tests/upstream -type f -exec chmod 644 {} +
echo "src has TAChart of Lazarus $REVISION."
