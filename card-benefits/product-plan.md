# Product plan (25 December 2026)

## The short version
The market is crowded. CardPointers, MaxRewards and Kudos already recommend cards by location, and many small trackers skip the bank login. Win on **trustworthy data, deadline-first reminders and a great foldable experience**, not on having a feature list nobody else has.

## Selling points
1. **"$X expires in N days."** The home screen leads with money about to be lost.
2. **Dated, sourced data.** Every benefit shows when it was last checked and links to the terms. Inaccurate data is a recurring complaint about competitors.
3. **Reminders that say what and where.** "Use your $10 dining credit here, with this card."
4. **No bank login, no card numbers.** Location stays on the phone. (Others offer this too, so it supports the pitch but does not carry it.)
5. **Keep-or-cancel report** before each annual fee posts.
6. **Household sharing** under one purchase.
7. **Built for foldables:** list and detail side by side when unfolded.

## Pricing: buy once, no subscription
| | Price | Includes |
|---|---|---|
| Free | $0 | 2 cards, manual tracking, deadline reminders |
| Full app | $14.99 once (introductory launch price) | All cards, location reminders, keep-or-cancel report, household sharing, app updates and new features |

- Sold as a single in-app purchase (non-consumable), so people can try it free first. "Restore purchase" is required.
- At a 15% store fee, $14.99 leaves about $12.74 per buyer, before tax.
- Early buyers keep what they paid for if the price for new buyers goes up later.
- Verify card data in-house at first: a $199/month data service (unconfirmed vendor price) would need about 188 sales a year.
- That one payment must cover card-data upkeep for as long as the person uses the app, so income depends on new buyers. Keep running costs low: data as a downloaded file, everything else on the phone.
- Say what "lifetime" means in the terms: updates for as long as the app is offered.
- Bank linking costs money per user every month, so it is left out. Adding it later would need its own decision.

## Build order
1. **Version 1:** pick cards from the catalog, track credits, deadline reminders, location reminders, which card to use, phone and unfolded layouts, one-time purchase.
2. **Version 1.1:** home screen widgets, household sharing, keep-or-cancel report.
3. **Version 2:** more cards and features. Bank linking only if its monthly cost can be covered.

## Technology
- **Flutter** (one codebase for iOS and Android). Confirm early that it handles the foldable iPhone's screen changes and the Android hinge.
- Layout chosen by available width, never by device model.
- On-device storage and local notifications; geofences on the phone (iOS allows 20 at a time, so register the nearest).
- A small server only for card data updates and, later, household sharing.
- iOS builds need a Mac or a cloud build service.

## Before launch
- [ ] Verify launch cards against issuer terms (start with the 30 to 50 most popular).
- [ ] Register a company, then Apple and Google organization developer accounts.
- [ ] Legal review: card names and art, privacy policy, purchase terms.
- [ ] Check the app name for trademark conflicts ("Perkline" is a placeholder).

## State of the card data
Checked against issuer websites on 25 December 2026 (Amex, Chase, Capital One, Citi, Bank of America, Wells Fargo, U.S. Bank, Discover).

- 183 cards, 501 benefit entries, 382 of them confirmed by a quote from an official page.
- Annual fee confirmed for 125 cards. 99 cards have every entry confirmed.
- 137 of the confirmed benefits do not state when they reset. The app needs that before it can remind correctly.
- 33 cards from other issuers were not checked. Thousands of US cards exist; this is not all of them.
- A matching quote shows the text is on the page. It does not guarantee the value was read correctly, so spot-check launch cards by hand.
- Show users only entries marked `verified` in `data/cards.json`.
