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
11. GitHub Pages is off. After this branch is merged to `main`, turn Pages on yourself: Settings → Pages → Deploy from branch `main`, folder `/docs`. Do not point Pages at this pull-request branch. The site files are already in `docs/`. They are not live until that switch is on.
    - Privacy Policy URL: https://keremsek99-wq.github.io/prior/privacy.html
    - Support URL: https://keremsek99-wq.github.io/prior/support.html
    - Terms: https://keremsek99-wq.github.io/prior/terms.html
    - English copies live under https://keremsek99-wq.github.io/prior/en/

## Store listing (Turkish primary)

Paste these after the app record exists. Nothing here has been entered in App Store Connect. The privacy and support URLs in the description work only after Pages is on.

@@name-tr
PRIOR
@@
@@subtitle-tr
Sabah bahis, gece hesap
@@
@@keywords-tr
bahis,alışkanlık,adım,egzersiz,yürüyüş,günlük,puan,sabah,gece
@@
@@description-tr
PRIOR, kendini ne kadar tanıdığını ölçen özel bir günlüktür. Sabah kendi günün hakkında bahis oynarsın. Gece ne olduğunu, bahsini görmeden söylersin. Puan para değildir ve bozdurulamaz.

SABAH
Beş kart. Sağa evet, sola hayır. Ne kadar uzağa kaydırırsan o kadar emin dersin. Puan, söylediğin kesinlikle sonucun arasındaki farktan gelir.

GECE
Adım, egzersiz dakikası ve yürüme mesafesini telefon okur. Ölçüm varsa puanı ölçüm belirler; senin raporun ölçümle karşılaştırılır. Ölçüm yoksa kart ölçülemedi sayılır ve sıfır olarak puanlanmaz. Kendi söylediğin kartlarda sonucu sen söylersin.

HAFTADA BİR
Bir kartı çiftleyebilirsin. Tutar ise iki kat puan, tutmazsa iki kat kayıp.

HESAP YOK
Kayıtlar bu telefonda kalır. Sunucu, analiz, reklam ve uygulama içi satın alma yoktur. 07:00 bildirimi her gün çalar. 22:00 bildirimi yalnızca o günün raporu duruyorsa çalar. Widget sabahı, kapalı günü veya gece raporunu ve kasayı gösterir.

PRIOR tıbbi tavsiye vermez. Bahis kendinedir; kumar değildir.

Gizlilik: https://keremsek99-wq.github.io/prior/privacy.html
Destek: https://keremsek99-wq.github.io/prior/support.html
Koşullar (Apple standart EULA): https://www.apple.com/legal/internet-services/itunes/dev/stdeula/
@@

Optional English localization, if you add one:

@@name-en
PRIOR
@@
@@subtitle-en
Morning bets, night results
@@
@@keywords-en
habit,steps,exercise,walking,journal,score,morning,night
@@
@@description-en
PRIOR is a private self-knowledge log. In the morning you bet on your own day. At night you say what happened before you see the bet again. Points are not money and cannot be cashed.

MORNING
Five cards. Right is yes, left is no. The further you drag, the surer you say you are. Points come from the gap between that confidence and the outcome.

NIGHT
The phone reads steps, exercise minutes and walking distance. When a reading exists, it decides the points, and your report is compared with it. A missing reading closes the card as unmeasured and is not scored as zero. On self-reported cards, your report is the outcome.

ONCE A WEEK
You can double one card. A hit pays twice. A miss costs twice.

NO ACCOUNT
Records stay on this phone. There is no server, no analytics, no advertising and no in-app purchase. The 07:00 reminder fires every day. The 22:00 reminder fires only when that day's report is still open. The widget shows the morning, the locked day or the night report, and the running total.

PRIOR does not give medical advice. The bet is against yourself. It is not gambling.

Privacy: https://keremsek99-wq.github.io/prior/en/privacy.html
Support: https://keremsek99-wq.github.io/prior/en/support.html
Terms (Apple standard EULA): https://www.apple.com/legal/internet-services/itunes/dev/stdeula/
@@

Review note you can paste:

@@review-en
No account. The app is a private self-knowledge log in Turkish. Morning cards are bets against yourself; points are not money and cannot be cashed. Steps, exercise minutes and walking distance are read from Health to settle those cards and are never written back. If Health has no reading, the card is closed as unmeasured and is not scored as zero. There is no backend, no analytics and no in-app purchase. Privacy Policy and Support URLs are the GitHub Pages pages for this repo, once Pages is enabled from the docs folder on main.
@@
@@review-tr
Hesap yok. Uygulama Türkçe, özel bir kendini tanıma günlüğü. Sabah kartları kendine karşı bahis; puan para değildir ve bozdurulamaz. Adım, egzersiz dakikası ve yürüme mesafesi yalnızca o kartları sonuçlandırmak için okunur, Sağlık’a yazılmaz. Okuma yoksa kart ölçülemedi sayılır ve sıfır olarak puanlanmaz. Sunucu, analiz ve uygulama içi satın alma yoktur. Gizlilik ve Destek adresleri, main dalındaki docs klasöründen Pages açıldıktan sonra bu deponun GitHub Pages sayfalarıdır.
@@
