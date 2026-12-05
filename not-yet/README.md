# Not in the catalog yet

These widgets are prepared like the ones in `plugins/`, but Halo Deck's package rules refuse their `widget.json`, because each needs a piece of the app that Halo Deck does not have. They are not listed, not packed and not served.

| Widget | Version | What Halo Deck refuses |
| --- | --- | --- |
| `audiobookshelf` | 2.0.0 | the `audio` permission |
| `docker` | 1.1.0 | `connector.touchCommands` |
| `home-assistant` | 2.0.3 | `connector.touchCommands` |
| `sonos` | 1.1.0 | `connector.touchCommands` (and device discovery and the music-service sign-in it declares) |
| `status-wall` | 1.0.0 | the `ordered` field of a setting |
| `tautulli` | 1.0.0 | an image route with a query (`api/v2?cmd=pms_image_proxy`) |

To list one: add the missing piece to Halo Deck (with its validation, tests and docs), release the app, set the widget's `minAppVersion` to that release, move its folder to `plugins/`, and run `scripts/release.sh <name>`.
