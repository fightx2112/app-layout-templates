# Getting Credvo onto an iPhone with TestFlight

GitHub Actions builds and uploads the app (`.github/workflows/testflight.yml`).
Menu names below were not checked against the live sites and may differ.

## Once, on Apple's sites
1. developer.apple.com → Certificates, Identifiers & Profiles → Identifiers:
   add the App ID `com.credvo.app`, with In-App Purchase. It cannot change after
   the first upload.
2. App Store Connect → Apps: create the app with that ID.
3. App Store Connect → Users and Access → Integrations → App Store Connect API:
   create a **team** key with the **Admin** role. Download the `.p8` file (it is
   offered once). Note the Key ID and the Issuer ID.
4. developer.apple.com → Membership details: note the Team ID.

## Once, on GitHub
Repository → Settings → Secrets and variables → Actions → New repository secret:

| Name | Value |
|---|---|
| `APPSTORE_API_KEY` | The whole text of the `.p8` file |
| `APPSTORE_KEY_ID` | Key ID |
| `APPSTORE_ISSUER_ID` | Issuer ID |
| `APPLE_TEAM_ID` | Team ID |

Enter them only there, never in a chat or a file. An Admin key can change a lot
in your Apple account: revoke it if you stop using this build.

## Each build
Change `card-benefits/testflight-build.txt` on the branch and push.

## On the phone
App Store Connect → the app → TestFlight: add yourself as an internal tester,
then install from Apple's TestFlight app.

## To try the paid unlock
Accept the Paid Apps agreement, then add a **non-consumable** in-app purchase
with product ID `full_unlock`, priced $14.99. TestFlight purchases are not
charged.
