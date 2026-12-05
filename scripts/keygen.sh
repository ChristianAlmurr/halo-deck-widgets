#!/usr/bin/env bash
# Make the catalog's signing key, once, on the owner's Mac.
#
# The private key goes into the login Keychain and nowhere else: not into this repository,
# not into a CI secret, not into a file that outlives this script. The public key is
# printed and written to catalog-public-key.txt; it is the value Halo Deck compiles in
# (CATALOG_PUBLIC_KEYS in src-tauri/src/marketplace.rs).
#
# Environment: HALO_DECK_REPO (a Halo Deck checkout to build the package tool from), or
# HALO_DECK_PACKAGE (the tool itself).
set -euo pipefail
cd "$(dirname "$0")/.."
. scripts/lib.sh

if security find-generic-password -s "$KEYCHAIN_SERVICE" -a "$KEYCHAIN_ACCOUNT" > /dev/null 2>&1; then
  die "The Keychain already holds \"$KEYCHAIN_SERVICE\". A key is never replaced by this script. To rotate, see the README."
fi
tool=$(package_tool)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
( umask 077; "$tool" keygen --out "$work/catalog.key" > /dev/null )
public=$("$tool" public-key --key "$work/catalog.key")

# Through stdin, so the key never appears in a process list.
printf 'add-generic-password -a %s -s "%s" -D "application password" -j "Signs the Halo Deck widget catalog. Never share." -w %s\n' \
  "$KEYCHAIN_ACCOUNT" "$KEYCHAIN_SERVICE" "$(tr -d '\n' < "$work/catalog.key")" | security -i > /dev/null

# Read it back before trusting it.
( umask 077; security find-generic-password -s "$KEYCHAIN_SERVICE" -a "$KEYCHAIN_ACCOUNT" -w > "$work/back.key" )
[ "$("$tool" public-key --key "$work/back.key")" = "$public" ] || die "The Keychain did not return the key that was stored. Nothing was published; remove the item in Keychain Access and run this again."

printf '%s\n' "$public" > catalog-public-key.txt
echo "The private key is in the login Keychain as \"$KEYCHAIN_SERVICE\" (account $KEYCHAIN_ACCOUNT)."
echo "Keep a copy in a password manager: without it the catalog can't be signed again."
echo "Public key (compile this into Halo Deck, and commit catalog-public-key.txt):"
echo "$public"
