# Plys for Android

Android phone client of [Plys](https://github.com/Glideh/plys), the self-hosted media library. It is based on the
Plys Android TV app (`android-tv/` in the Plys repository) and offers the same features, laid out for a touch screen:

- the same custom splash screen and sign-in card;
- the same home page: continue watching, next up, library tiles (two per line on a phone), pinned libraries and the
  latest additions of each kind, with the global search on top;
- a catalog grid that keeps cards readable on small screens: as many columns of at least 100 dp as fit, two at least;
- responsive filters: the search takes the whole width, the filters, sort and library buttons scroll sideways, and
  the filters dialog shows one criterion per line on a narrow screen;
- the item page with the backdrop across the top of the screen; the poster thumbnail only shows on wide screens;
- the Media3 player with touch controls (tap to show or hide, double tap to move 10 seconds, draggable timeline);
- casting to the DLNA/UPnP renderers of the local network (Samsung TVs, NovaCast and other renderer apps): the cast
  button of the top bar and of the item page lists them, and while one is picked, every video started plays on it
  with the phone as its remote. The renderer receives an H.264/AAC HLS stream of at most 1080p, as the server
  produces it for any player; text subtitles are not shown on the renderer, image subtitles are burned in.

The app stays in portrait for now; the player rotates freely. The orientation is decided in one place
(`app/src/main/java/fr/plys/mobile/ui/Orientation.kt`) and the layouts adapt to their width, so landscape can be
enabled later. Navigation uses a bottom bar (home, search, movies, series, watchlist); "Other" videos are opened
from the home's library tiles. Sign out, the versions and an available update are in the top bar's menu.

Requires Android 8.0 (API 26) or newer and a running Plys server. Initialize the server and create an account
through the web client first, then sign in with the server's root URL. HTTP should only be used on a trusted local
network.

## Build

Only Docker with Compose is required:

```sh
printf 'UID=%s\nGID=%s\n' "$(id -u)" "$(id -g)" > .env
docker compose build android-build
docker compose run --rm android-build :app:assembleDebug
```

Output: `app/build/outputs/apk/debug/app-debug.apk`. The debug APK installs as **Plys Test** (`fr.plys.mobile.debug`),
next to the release application (`fr.plys.mobile`), and does not check for app updates.

The image includes JDK 17, Gradle 8.11.1 and SDK 35. It uses Linux/amd64; ARM hosts need Docker's amd64 emulation.
For native builds, use the same tool versions and set `ANDROID_HOME` or `sdk.dir` in `local.properties`. No Gradle
wrapper is included.

## Tests

```sh
docker compose run --rm android-build :app:testDebugUnitTest :app:lintDebug
```

## Updates

Release builds read the latest GitHub release of `Glideh/plys-android` (`plys.updateRepo` Gradle property) and offer
its APK from the top bar's menu. Android only accepts an update signed with the installed app's key.

## Signed build

```sh
PLYS_KEYSTORE_FILE=path/to/release.keystore ./scripts/build-signed.sh
```

The keystore defaults to `release.keystore` at the repository root (ignored by git). The key alias and passwords are
read from `PLYS_KEY_ALIAS`, `PLYS_KEYSTORE_PASSWORD` and `PLYS_KEY_PASSWORD`, or asked for. Output:
`app/build/outputs/apk/release/app-release.apk`.

## Versioning and release

`VERSION` holds the version (`x.y.z`, each number below 1000). It is the only place to change: Gradle reads it for
`versionName` and derives `versionCode` from it (`x * 1,000,000 + y * 1,000 + z`), so every release updates the
previous one.

The pipelines (`.github/workflows/`):

- **Tests** (`tests.yml`) runs on pushes to `develop`, on pull requests and by hand: unit tests and lint of the debug
  and release variants, and a debug APK uploaded as the `app-debug-apk` artifact.
- **Build** (`build.yml`) builds the APK signed with the pinned key and uploads it as the `app-release-apk` artifact.
  The Release workflow calls it; it can also be started by hand on any branch.
- **Release** (`release.yml`) only runs on `master`. It checks `VERSION`, calls Build, creates or moves the `x.y.z`
  tag to the commit, then creates or updates the GitHub release with the APK. Its notes list the commits since the
  previous version tag, grouped by the area of their `Area - Summary` message (`Area #12 - Summary` links issue #12).

To release, change `VERSION` on `develop` and push. When the Tests run of that push is green and `VERSION` differs
from `master`'s, it fast-forwards `master` to the tested commit (creating `master` the first time) and starts Release
on `master`. `master` only receives these promotions: never commit to it directly. If `master` has commits that are
not on `develop`, the promotion stops; merge `master` into `develop` first. To publish the current `VERSION` again
(for example after a failed release), start Release by hand on `master`.

### Setting up the repository

1. **Signing key.** Create the keystore once and keep it, with its passwords, somewhere safe: an APK signed with
   another key cannot update the installed app.

   ```sh
   keytool -genkeypair -keystore release.keystore -alias plys -keyalg RSA -keysize 4096 -validity 10000
   ```

   `keytool` comes with any JDK, including the build image:
   `docker compose run --rm --user "$(id -u):$(id -g)" --entrypoint keytool -v "$PWD:/out" -w /out android-build -genkeypair ...`.

2. **`release` environment.** In *Settings → Environments*, create an environment named `release` and add these
   secrets. The Build job reads them from this environment; required reviewers or a deployment branch rule
   (`master`) can be added to it to guard the key.

   | Secret | Value |
   |---|---|
   | `ANDROID_KEYSTORE_BASE64` | the keystore in base64: `base64 < release.keystore \| tr -d '\n'` (macOS: `base64 -i release.keystore`) |
   | `ANDROID_KEYSTORE_PASSWORD` | the keystore password |
   | `ANDROID_KEY_ALIAS` | the key alias (`plys` above) |
   | `ANDROID_KEY_PASSWORD` | the key password |

3. **Deploy key for `master`.** The job token cannot push commits that change `.github/workflows`, so the promotion
   pushes `master` with a deploy key:

   ```sh
   ssh-keygen -t ed25519 -N '' -C plys-android-promote -f main_deploy_key
   ```

   Add `main_deploy_key.pub` in *Settings → Deploy keys* with **Allow write access**, and the private key
   `main_deploy_key` as the repository secret `MAIN_DEPLOY_KEY` (*Settings → Secrets and variables → Actions*).
   Then delete both files. If `master` is protected, allow this deploy key to bypass the rule that blocks pushes.

4. **Actions permissions.** In *Settings → Actions → General*, keep Actions enabled for this repository. The
   workflows ask for the permissions they need (`contents: write` to tag and release, `actions: write` to start
   Release), which the default read-only token setting allows.

## Code layout

- `app/src/main/java/fr/plys/mobile/data/`: API client, models, sessions and pagination (shared with the TV app).
- `app/src/main/java/fr/plys/mobile/ui/`: screens, view models, theme, navigation and playback.
- `app/src/main/res/`: translations (`en`, `fr`, `pt-BR`), fonts and Android resources.
- `app/src/test/`: unit tests.
