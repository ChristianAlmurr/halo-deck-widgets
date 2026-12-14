# Halo Deck widgets

The download and the widget catalog of [Halo Deck](https://www.halodeck.xyz), the touch dashboard for the CORSAIR XENEON EDGE on Mac.

## Download

**[Download the latest Halo Deck](https://github.com/ChristianAlmurr/halo-deck-widgets/releases/latest)**. Open the DMG, drag Halo Deck to Applications and follow the setup. It needs a Mac with Apple silicon and is tested on macOS 27.

The app doesn't update itself. To hear about new versions, press **Watch → Custom → Releases** above, then install the new one over the old one. Something wrong? [Open an issue](https://github.com/ChristianAlmurr/halo-deck-widgets/issues) with your macOS version and how the Edge is connected.

This repository holds the widgets' source. The app's own source isn't public.

## The catalog

Halo Deck's **Settings → Widgets → Marketplace** reads it from

```
https://christianalmurr.github.io/halo-deck-widgets/v1/
```

and from nowhere else. Nothing is fetched until you press **Load the list** in the app.

## What is here

| Path | What it is |
| --- | --- |
| `plugins/<name>/` | The source of each widget in the catalog: `widget.json`, the view, the connector, its `README.md`, its `LICENSE` and `NOTICE.md` |
| `listings/<id>/<version>.json` | One file per released version: its ID, version and the sha256 of its package |
| `v1/` | What GitHub Pages serves: `catalog.json`, its signature `catalog.json.sig`, and the packages and icons the catalog names |
| `not-yet/<name>/` | Widgets that need something Halo Deck doesn't have yet. They are not in the catalog. See `not-yet/README.md`. |
| `revoked.json` | Versions pulled from the catalog, each with a reason. Halo Deck turns a pulled version off. |
| `MAINTAINERS` | The GitHub logins that may publish under `plugin.halodeck.` |
| `catalog-public-key.txt` | The public key the catalog is signed with. Halo Deck has the same key compiled in. |
| `scripts/` | `keygen.sh` (once) and `release.sh` |

## How Halo Deck trusts it

- **The catalog is signed.** `v1/catalog.json` is signed with an Ed25519 key. Halo Deck accepts a catalog only when the public key compiled into the app verifies its exact bytes. The private key is in the owner's login Keychain. It is not in this repository and not in any CI secret, so nothing that can push here can publish a catalog the app accepts.
- **Every download is checked.** The catalog gives the sha256 of each package and icon. Halo Deck downloads them only from this folder, refuses redirects, and installs only bytes that match.
- **Old catalogs are refused.** Each catalog has a sequence one higher than the last, and Halo Deck refuses one lower than it has seen. A catalog also expires (90 days after it was signed); an expired one offers no installs until it is signed again.
- **A published version never changes.** `release.sh` reuses the package already in `v1/` and refuses to replace it. A fix is a new version.
- **Plugins run sandboxed.** A widget's view has no network and never sees a credential. What a widget may reach is in its `widget.json`, and Halo Deck shows it before you install.

## Releasing a widget

On the Mac that holds the signing key:

```sh
# 1. Change plugins/<name>/ and raise "version" in its widget.json.
# 2. Pack it, write its listing, rebuild v1/ and sign the catalog:
scripts/release.sh <name>
# 3. Read what changed, then publish:
git status && git diff --stat
git add plugins listings v1 revoked.json
git commit -m "release(<name>): <version>"
git push
```

`release.sh` builds Halo Deck's package tool from a Halo Deck checkout, so a package is checked with the same rules the app applies. Name the checkout once: `export HALO_DECK_REPO=~/path/to/halo-deck`. Pages publishes the push within a minute or two.

- **Sign again before the catalog expires:** `scripts/release.sh --resign`, then commit and push `v1/`. Do it at least every 90 days, or installs pause in the app until you do.
- **Pull a version:** add `{"id": "plugin.halodeck.<name>", "version": "<version>", "reason": "<why, in a sentence>"}` to `revoked.json`, then `scripts/release.sh --resign`. Never delete a listing or a package: Halo Deck needs the catalog to say the version was pulled.
- **A new widget:** add `plugins/<name>/` with the ID `plugin.halodeck.<name>`, a `LICENSE`, and the manifest fields the catalog shows (`description` up to 140 characters, `category`, `icon`, `version`, `license`, `homepage`, `minAppVersion`), then release it.

## The signing key

`scripts/keygen.sh` makes the key once and stores the private half in the login Keychain as **Halo Deck catalog signing key**. It prints the public half and writes it to `catalog-public-key.txt`. That public key is also compiled into Halo Deck (`CATALOG_PUBLIC_KEYS` in `src-tauri/src/marketplace.rs`); until an app with it is released, the Marketplace says **Not available yet** and contacts nothing.

Keep a copy of the private key in a password manager. If it is lost, make a new one, add its public key to Halo Deck beside the old one, release the app, and only then sign with the new key: apps that don't have the new public key refuse the catalog.

## Licences

Everything here is under the MIT License unless a file says otherwise. `LICENSE` holds the licence and the copyright notice, which must stay with every copy; each package carries the same file. Some widgets include third-party parts under their own licences: fonts under the SIL Open Font License, a few project logos under the GPL, icons under MIT or Apache 2.0. Each package's `NOTICE.md` lists its own, and [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) lists them all.

The names and marks of the services these widgets talk to belong to their owners. A widget names a service only to say what it connects to. None of them is made or endorsed by that service.
