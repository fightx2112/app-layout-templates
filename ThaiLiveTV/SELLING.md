# Selling outside Thailand

## Content rights come first
Excluding Thailand does not license Thai channels for other countries. Before the
app includes or advertises any channel, get written permission from its owner that
covers app distribution and every country you sell in. Apple can ask for this proof
(App Review Guidelines, section 5.2).

## Two ways to sell
1. **Playlist player (what is built).** Users add their own playlist. Do not name,
   describe or screenshot it as providing Thai channels; it includes none, so
   consider a neutral name instead of "Thai Live TV".
2. **Thai channel service.** Needs licences from the broadcasters or a distributor,
   streams you host or are given, and country restrictions enforced by the stream
   server. A subscription would also need StoreKit, which is not built.

## Leaving out Thailand
App Store Connect → your app → Pricing and Availability → select all countries
except Thailand. This follows the buyer's App Store account country, not their
location, so licensed streams still need geo-blocking on the server.

## Before submitting
- Join the Apple Developer Program and accept the Paid Apps agreement (tax and bank details)
- Change the bundle identifier from `com.example.ThaiLiveTV`
- Add the tvOS App Icon and Top Shelf image, and screenshots
- Provide a privacy policy
- Declare trader status if selling in the EU
- Give App Review a working playlist you have rights to
- Explain or narrow `NSAllowsArbitraryLoads`
