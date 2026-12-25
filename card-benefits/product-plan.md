# Product plan (25 December 2026)

## The short version
The market is crowded. CardPointers, MaxRewards and Kudos already recommend cards by location, and many small trackers skip the bank login. Win on **trustworthy data, deadline-first reminders and a great foldable experience**, not on having a feature list nobody else has.

## Selling points
1. **"$X expires in N days."** The home screen leads with money about to be lost.
2. **Dated, sourced data.** Every benefit shows when it was last checked and links to the terms. Inaccurate data is a recurring complaint about competitors.
3. **Reminders that say what and where.** "Use your $10 dining credit here, with this card."
4. **No bank login, no card numbers.** Location stays on the phone. (Others offer this too, so it supports the pitch but does not carry it.)
5. **Keep-or-cancel report** before each annual fee posts.
6. **Household sharing** under one subscription.
7. **Built for foldables:** list and detail side by side when unfolded.

## Pricing to test
| Tier | Price | Includes |
|---|---|---|
| Free | $0 | 2 cards, manual tracking, basic reminders |
| Plus | $4.99/month or $39.99/year, 7-day trial | All cards, location reminders, keep-or-cancel report, household |
| Later: Sync | priced above Plus | Automatic detection through bank linking |

A paid-upfront app is the alternative, but a subscription fits better because the card data needs continuous upkeep.

## Build order
1. **Version 1:** pick cards from the catalog, track credits, deadline reminders, location reminders, which card to use, phone and unfolded layouts, subscription.
2. **Version 1.1:** home screen widgets, household sharing, keep-or-cancel report.
3. **Version 2:** bank linking, if users ask and will pay for it.

## Technology
- **Flutter** (one codebase for iOS and Android). Confirm early that it handles the foldable iPhone's screen changes and the Android hinge.
- Layout chosen by available width, never by device model.
- On-device storage and local notifications; geofences on the phone (iOS allows 20 at a time, so register the nearest).
- A small server only for card data updates and, later, household sharing.
- iOS builds need a Mac or a cloud build service.

## Before launch
- [ ] Verify launch cards against issuer terms (start with the 30 to 50 most popular).
- [ ] Register a company, then Apple and Google organization developer accounts.
- [ ] Legal review: card names and art, privacy policy, subscription rules.
- [ ] Check the app name for trademark conflicts ("Perkline" is a placeholder).

## State of the card data
183 cards, 398 benefit entries. None were checked against issuer pages (those sites were blocked). 12 cards are marked unverified, 47 contain at least one value recalled from memory or unconfirmed, and about a quarter of benefits have an unknown reset rule. It is not every US card: thousands exist.
