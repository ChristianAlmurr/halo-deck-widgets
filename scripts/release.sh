#!/usr/bin/env bash
# Release widgets and rebuild the signed catalog that GitHub Pages serves from v1/.
#
#   scripts/release.sh <name> [<name> …]   release plugins/<name> at the version in its widget.json
#   scripts/release.sh --all               release every plugin whose current version isn't published
#   scripts/release.sh --resign            rebuild and sign again (new sequence, new expiry)
#   add --no-sign                          build everything but leave the signature placeholder
#
# It packs with Halo Deck's package tool (the rules the app applies), writes the listing, reuses
# every package already published (a published version never changes), builds v1/, signs
# catalog.json with the key in the login Keychain and checks the signature against
# catalog-public-key.txt. It does not commit or push: read the diff, then do that yourself.
#
# Environment: HALO_DECK_PACKAGE or HALO_DECK_REPO (see scripts/lib.sh), LIFETIME_DAYS
# (default 90: how long a signed catalog stays valid).
set -euo pipefail
cd "$(dirname "$0")/.."
. scripts/lib.sh

sign=1; all=0; names=()
for arg in "$@"; do
  case "$arg" in
    --no-sign) sign=0 ;;
    --all) all=1 ;;
    --resign) ;;
    -*) die "Unknown option $arg" ;;
    *) names+=("$arg") ;;
  esac
done
[ $# -gt 0 ] || die "Name a plugin, or pass --all or --resign."

tool=$(package_tool)
publisher=$(grep -v '^#' MAINTAINERS | head -1 | tr '[:upper:]' '[:lower:]')
maintainers=$(grep -v '^#' MAINTAINERS | tr '[:upper:]' '[:lower:]' | paste -sd, -)
repo=ChristianAlmurr/halo-deck-widgets
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

if [ $all = 1 ]; then
  for dir in plugins/*/; do names+=("$(basename "$dir")"); done
fi

mkdir -p "$work/packages" listings
# Everything already published is reused byte for byte.
if [ -d v1/packages ]; then cp -R v1/packages/. "$work/packages/"; fi

for name in ${names[@]+"${names[@]}"}; do
  dir="plugins/$name"
  [ -f "$dir/widget.json" ] || die "$dir has no widget.json."
  [ -f "$dir/LICENSE" ] || die "$dir has no LICENSE. Every package carries its licence and copyright notice."
  id=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["id"])' "$dir/widget.json")
  version=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["version"])' "$dir/widget.json")
  [ "$id" = "plugin.halodeck.$name" ] || die "$dir/widget.json must have the id plugin.halodeck.$name, not $id."
  published="v1/packages/$id/$version.zip"
  mkdir -p "$work/new"
  "$tool" pack "$dir" --out "$work/new/$name.zip" > "$work/new/$name.json"
  sha=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["sha256"])' "$work/new/$name.json")
  if [ -f "$published" ]; then
    [ "$(shasum -a 256 "$published" | cut -d' ' -f1)" = "$sha" ] && { [ $all = 1 ] || echo "$id $version is already published, unchanged."; continue; }
    die "$id $version is already published with other contents. Raise the version in $dir/widget.json."
  fi
  mkdir -p "$work/packages/$id" "listings/$id"
  cp "$work/new/$name.zip" "$work/packages/$id/$version.zip"
  python3 - "$id" "$version" "$publisher" "$repo" "$name" "$sha" > "listings/$id/$version.json" <<'PY'
import json, sys
id, version, publisher, repo, name, sha = sys.argv[1:]
print(json.dumps({"id": id, "version": version, "publisher": publisher,
    "source": {"repo": repo, "tag": f"{name}-v{version}", "asset": f"{name}-{version}.zip"}, "sha256": sha}, indent=2))
PY
  echo "Packed $id $version ($sha)."
done

args=(catalog --listings listings --packages "$work/packages" --out "$work/v1"
      --maintainers "$maintainers" --lifetime-days "${LIFETIME_DAYS:-90}" --revoked revoked.json)
[ -f v1/catalog.json ] && args+=(--previous v1/catalog.json)
"$tool" "${args[@]}"

if [ $sign = 1 ]; then
  public=$(tr -d '[:space:]' < catalog-public-key.txt)
  [ "$public" != "$PLACEHOLDER" ] || die "catalog-public-key.txt still holds the placeholder. Run scripts/keygen.sh first."
  key="$work/catalog.key"
  ( umask 077; security find-generic-password -s "$KEYCHAIN_SERVICE" -a "$KEYCHAIN_ACCOUNT" -w > "$key" ) \
    || die "The login Keychain has no \"$KEYCHAIN_SERVICE\". Run scripts/keygen.sh, or restore the key from your backup."
  [ "$("$tool" public-key --key "$key")" = "$public" ] || die "The key in the Keychain is not the one catalog-public-key.txt names."
  "$tool" sign "$work/v1/catalog.json" --key "$key" > /dev/null
  rm -f "$key"
  "$tool" verify "$work/v1/catalog.json" --public-key "$public"
else
  printf 'UNSIGNED: run scripts/release.sh --resign on the Mac that holds the signing key.\n' > "$work/v1/catalog.json.sig"
  echo "Built without a signature. Halo Deck refuses this catalog until it is signed."
fi

rm -rf v1
cp -R "$work/v1" v1
echo "v1/ holds catalog sequence $(python3 -c 'import json; print(json.load(open("v1/catalog.json"))["sequence"])'). Review with git status and git diff --stat, then commit and push."
