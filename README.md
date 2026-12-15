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
- the Media3 player with touch controls (tap to show or hide, double tap to move 10 seconds, draggable timeline).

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

## Code layout

- `app/src/main/java/fr/plys/mobile/data/`: API client, models, sessions and pagination (shared with the TV app).
- `app/src/main/java/fr/plys/mobile/ui/`: screens, view models, theme, navigation and playback.
- `app/src/main/res/`: translations (`en`, `fr`, `pt-BR`), fonts and Android resources.
- `app/src/test/`: unit tests.
