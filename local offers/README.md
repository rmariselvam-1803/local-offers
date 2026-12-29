# Local Offers

The main app is the original Flutter project in `Mobile/`. Keep its images and UI intact.

## Google login backend

`npm run dev` / `npm start` now serves both Flutter and the Node.js Google sign-in API.
Node.js 24+ is required. The public Google Web Client ID is referenced from the existing
Learnly project. See [server/DEPLOY.md](server/DEPLOY.md) for Google authorized origins,
HTTPS reverse proxy setup, storage and live deployment requirements.

Google login verifies ID tokens with the official Google Auth Library and uses HttpOnly
server sessions backed by SQLite. Customer/shop owner roles are retained. Refresh restores
the session; logout revokes it. Mobile-number login is unavailable until OTP is integrated.
Never put Google ID tokens or session cookie values into local storage or source files.

## Preview the original app

Run `npm run dev` from this folder, then open http://127.0.0.1:5173/local-offers/.
This serves the existing `Mobile/build/web` output with its original assets and deployment base path.
It does not rebuild Dart changes or provide hot reload.

After editing Flutter sources, rebuild from `Mobile/`:

```powershell
& C:\Users\bala\flutter\bin\flutter.bat build web --base-href /local-offers/
```

The older SolidJS prototype is still available with `npm run dev:solid`.
`npm run build` builds that prototype, not the Flutter app.

## Profile settings

Customer and shop owner profiles both open the shared Settings screen from the top-right gear.
Account details, city/area, notification/privacy preferences and support drafts persist in browser
local storage separately for each role. Edit Profile uses the same validated account form.
Logout clears that role's demo subscription and post interaction session; saved settings remain.
Delete Account asks for confirmation, removes that role's local settings and returns to welcome.

This build has no remote authentication, push delivery, support inbox or account deletion API.
The settings screens explain those limits; support reports can be saved locally and copied.
About & Legal shows build notices until approved Terms and Privacy Policy are supplied.

Run Flutter checks from `Mobile/`: `flutter analyze --no-pub` and `flutter test --no-pub`.

## Post music (Flutter Web / PWA)

Add Post → Add Media has an optional Add Music card below the selected photos.
Choose an audio file from the device (up to 25 MB), change/remove it, and play/pause or seek.
The same selected track appears below the photos on Preview. Leaving a step pauses playback;
leaving the composer releases the player and its object URL. Start another post clears music.
Playback uses the first 30 seconds of a song and stops at the clip boundary. Shorter files keep
their actual length. The generated browser test audio is 30 seconds long.

Music is a local composer preview; no audio upload, remote music catalog or published-feed storage
is connected. Browser codec support determines which audio formats can play.
Run `node --test scripts/post-music.test.mjs` for browser audio adapter lifecycle checks.

## Home feed

Both account roles keep their original first post and include Burger Hub and Style Mart examples.
The home feed scrolls vertically; each photo has a subtle 2px progress bar over its bottom edge,
without a separate timer row. The most visible post starts its 30-second progress from zero. Tapping a
post opens that post alone; returning preserves the feed position. Example post likes, saves
and comments are independent per post and shared with its individual view during the session.
The visual progress is a demo preview timer. Each post has a small mute/unmute speaker overlay;
the bundled 30-second generated demo melody plays only for the active unmuted post. Moving to
another post or away from its route pauses it. Uploaded composer music is not yet published into
the feed. Like/comment/share/save controls work in the current session; sharing copies the offer
text and app link, and saved post state is shared with the individual view.
