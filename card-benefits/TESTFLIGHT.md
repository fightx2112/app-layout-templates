# Getting Credvo onto an iPhone with TestFlight

The build runs on Codemagic, using `codemagic.yaml` in the repository root.
Menu names below were not checked against the live sites and may differ.
Keys and passwords go only into Apple's and Codemagic's own pages.

## Apple (developer.apple.com and App Store Connect)
1. Certificates, Identifiers & Profiles → Identifiers: add the App ID
   `com.credvo.app`, with In-App Purchase. If it is taken, pick another and
   change it in `codemagic.yaml` and the Xcode project. It cannot change after
   the first upload.
2. App Store Connect → Apps: create the app with that ID.
3. Users and Access → Integrations → App Store Connect API: create a key with
   the App Manager role. Download the `.p8` file; it is offered only once.

## Codemagic (codemagic.io)
4. Sign in with GitHub and add this repository.
5. Team settings → integrations: add the API key and name it `credvo_asc`.
6. Team settings → codemagic.yaml settings → Code signing identities: create
   or upload an Apple Distribution certificate, then fetch the App Store profile
   for `com.credvo.app` (create it in Apple's Profiles page if none is listed).
7. Start the workflow "Credvo to TestFlight" on the branch you want.

## On the phone
8. App Store Connect → the app → TestFlight: add yourself as an internal tester
   once the build has finished processing.
9. Install Apple's TestFlight app and accept the invitation.

## To try the paid unlock
Accept the Paid Apps agreement, then add a **non-consumable** in-app purchase
with product ID `full_unlock`, priced $14.99. TestFlight purchases are not
charged.
