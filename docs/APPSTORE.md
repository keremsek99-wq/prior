# App Store Connect

Nothing in this file has been created in App Store Connect. No upload has been made. No Apple API key is stored in this repo.

Prepared in the project:

| Item | Value |
|---|---|
| Team | `Y2QMC43SDB` (Individual, same team as serum-ios) |
| Signing | Automatic |
| App bundle id | `com.keremsekerci.prior` |
| Widget bundle id | `com.keremsekerci.prior.widget` |
| App group | `group.com.keremsekerci.prior` |
| Version | `0.1.0` (`1`) |
| Encryption | `ITSAppUsesNonExemptEncryption` = false |
| Category | Lifestyle |
| Health | Read-only. Usage string is in Turkish. Nothing is written to Health. |
| Privacy manifest | UserDefaults only (`CA92.1`). `NSPrivacyCollectedDataTypes` is empty. No tracking. |

Simulator CI keeps passing `CODE_SIGNING_ALLOWED=NO`, the same way serum does.

## What Kerem has to do

1. In the Apple Developer account for team `Y2QMC43SDB`, register the App ID `com.keremsekerci.prior` and enable HealthKit.
2. Register the App ID `com.keremsekerci.prior.widget`.
3. Register the App Group `group.com.keremsekerci.prior` and add it to both App IDs.
4. On a Mac, `xcodegen generate`, open `Prior.xcodeproj`, and let Automatic signing create the profiles for team `Y2QMC43SDB`. Do not commit profiles.
5. In App Store Connect, create the app by hand. This repo has no App Store Connect API key, so it cannot create the record.
   - Name: PRIOR
   - Bundle ID: `com.keremsekerci.prior`
   - SKU: `prior-ios`
   - Primary language: Turkish
6. App Privacy: Data Not Collected. Health samples stay on the phone. No analytics SDK, no account, no tracking.
7. Age rating: not made for kids. Gambling: none. The points have no money value. Medical or treatment information: none.
8. Export compliance: answer No. The plist already says the app does not use non-exempt encryption.
9. Archive and export, still without uploading if you only want the ipa:

```sh
xcodebuild -project Prior.xcodeproj -scheme Prior -configuration Release \
  -destination 'generic/platform=iOS' -archivePath build/Prior.xcarchive archive
xcodebuild -exportArchive -archivePath build/Prior.xcarchive \
  -exportPath build/export -exportOptionsPlist Config/ExportOptions.plist
```

10. Upload that ipa with Xcode Organizer or Transporter, then turn on TestFlight and add yourself as an internal tester.
11. Before App Review, not before creating the record: a Privacy Policy URL and a Support URL. This repo does not host either. A public page has to exist first.

Review note you can paste:

> No account. The app is a private self-knowledge log in Turkish. Morning cards are bets against yourself; points are not money and cannot be cashed. Steps, exercise and walking distance are read from Health to settle those cards. If Health has no reading, the card is not scored as zero. There is no backend and no analytics.
