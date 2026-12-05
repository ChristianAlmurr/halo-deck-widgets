# Shared by keygen.sh and release.sh.
KEYCHAIN_SERVICE=${KEYCHAIN_SERVICE:-Halo Deck catalog signing key}
KEYCHAIN_ACCOUNT=${KEYCHAIN_ACCOUNT:-halo-deck-widgets}
PLACEHOLDER=REPLACE-WITH-THE-HALO-DECK-CATALOG-PUBLIC-KEY

die() { echo "error: $1" >&2; exit 1; }

# Halo Deck's package tool: HALO_DECK_PACKAGE, or built from a Halo Deck checkout so the
# catalog is checked with the same rules the app applies.
package_tool() {
  if [ -n "${HALO_DECK_PACKAGE:-}" ]; then
    [ -x "$HALO_DECK_PACKAGE" ] || die "HALO_DECK_PACKAGE is not a program: $HALO_DECK_PACKAGE"
    echo "$HALO_DECK_PACKAGE"
    return
  fi
  local repo=${HALO_DECK_REPO:-}
  [ -n "$repo" ] && [ -f "$repo/src-tauri/package-core/Cargo.toml" ] || die "Set HALO_DECK_REPO to a Halo Deck checkout (or HALO_DECK_PACKAGE to its package tool)."
  cargo build --quiet --release --locked --manifest-path "$repo/src-tauri/package-core/Cargo.toml" --bin dashledge-package >&2
  local target
  target=$(cargo metadata --quiet --no-deps --format-version 1 --manifest-path "$repo/src-tauri/package-core/Cargo.toml" | python3 -c 'import json,sys; print(json.load(sys.stdin)["target_directory"])')
  echo "$target/release/dashledge-package"
}
