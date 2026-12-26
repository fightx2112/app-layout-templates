# Credvo (Flutter)

    flutter test
    flutter run

Working: a first-start welcome page, manual card and benefit tracking, deadline reminders, best card,
a Nearby tab (sample places only; do not ship until a live source replaces
`SamplePlaces`), phone and unfolded layouts, themes and app icons (paid), confetti (benefit used up, card added), a monthly challenge and streaks (paid), suggestions for new cards (compared against the rates on your own cards), one-time unlock (`full_unlock`, non-consumable).

Not built yet: live nearby places, arrival alerts, household sharing, keep-or-cancel report,
widgets, editing a benefit. The catalog holds 31 real cards with reward rates and the credits listed in
`../tools/credits.py`; rebuild with `python3 tools/build_suggestions.py`.

Untested: iOS and Android builds, real notifications and real purchases.

Before release: set your own bundle ID (now `com.example.card_benefits`),
and Android signing key. Check the name Credvo for trademarks.
