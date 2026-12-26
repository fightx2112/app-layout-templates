# Credvo (Flutter)

    flutter test
    flutter run

Working: a first-start welcome page, manual card and benefit tracking, deadline reminders, best card,
a Nearby tab (sample places only; do not ship until a live source replaces
`SamplePlaces`), phone and unfolded layouts, themes and app icons (paid), confetti (benefit used up, card added), a monthly challenge and streaks (paid), suggestions for new cards (compared against the rates on your own cards), one-time unlock (`full_unlock`, non-consumable).

Not built yet: live nearby places, arrival alerts, household sharing, keep-or-cancel report,
widgets, editing a benefit. The catalog holds 31 real cards with reward rates and the credits listed in
`../tools/credits.py`; rebuild with `python3 tools/build_suggestions.py`.

## Trying it on your own phone
`flutter run --release --dart-define=TEST_UNLOCK=true` opens the paid features
without a purchase. The unlock stays until the app is deleted. Never use this
flag for a store build.

## Updating cards without an app release
1. Change the data or `../tools/credits.py`, set `CHECKED` in the build script,
   and run it. The version number rises by itself.
2. Upload `assets/catalog.json` to the address the app was built with.

Build releases with `--dart-define=CATALOG_URL=https://.../catalog.json`.
Without it the app never downloads. Apps pick up a new list at the start after
they fetched it. Use a host only you can write to: whoever controls that file
controls what users are told. The privacy policy should say that the app
fetches it (the host sees the phone's IP address).

Untested: iOS and Android builds, real notifications and real purchases.

Before release: set your own bundle ID (now `com.example.card_benefits`),
and Android signing key. Check the name Credvo for trademarks.
