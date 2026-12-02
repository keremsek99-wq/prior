# App Store Connect

The app record exists. No API key is stored in the repo. Uploads use Actions secrets `ASC_KEY_ID`, `ASC_ISSUER_ID`, and `ASC_KEY_P8`.

| Item | Value |
|---|---|
| Team | `Y2QMC43SDB` (Individual, same team as serum-ios) |
| Apple ID | `6841779451` |
| Name | PRIOR |
| Signing | Automatic |
| App bundle id | `com.keremsekerci.prior` |
| Widget bundle id | `com.keremsekerci.prior.widget` |
| App group | `group.com.keremsekerci.prior` |
| Marketing version | `0.1.0` |
| Build number | Set by `.github/workflows/testflight.yml` (`github.run_number + 100`, plus the attempt) |
| Encryption | `ITSAppUsesNonExemptEncryption` = false |
| Category | Lifestyle |
| Health | Read-only. Usage string is in Turkish. Nothing is written to Health. |
| Privacy manifest | UserDefaults only (`CA92.1`). `NSPrivacyCollectedDataTypes` is empty. No tracking. |
| Privacy URL | https://keremsek99-wq.github.io/prior/privacy.html |
| Support URL | https://keremsek99-wq.github.io/prior/support.html |

Simulator CI keeps passing `CODE_SIGNING_ALLOWED=NO`. That workflow is unchanged.

## What is already done

1. App ID `com.keremsekerci.prior` (HealthKit), widget App ID `com.keremsekerci.prior.widget`, and App Group `group.com.keremsekerci.prior` are registered.
2. The App Store Connect record exists: PRIOR, Apple ID `6841779451`, bundle `com.keremsekerci.prior`, team `Y2QMC43SDB`.
3. Metadata, App Privacy, age rating 4+, pricing Free, screenshots, and the review contact are filled in.
4. GitHub Pages is live from `main` `/docs`.
   - Privacy: https://keremsek99-wq.github.io/prior/privacy.html
   - Support: https://keremsek99-wq.github.io/prior/support.html
   - Terms: https://keremsek99-wq.github.io/prior/terms.html
   - English copies: https://keremsek99-wq.github.io/prior/en/

## What produces the build

`.github/workflows/testflight.yml` archives Release, exports with `Config/ExportOptions.plist` (`method` `app-store-connect`, `teamID` `Y2QMC43SDB`, `signingStyle` `automatic`, `destination` `export`), and uploads with `xcrun altool`. It runs on every push to `main` and from Actions → testflight → Run workflow. If `ASC_KEY_ID`, `ASC_ISSUER_ID`, or `ASC_KEY_P8` is missing, the job stops before the archive and does not fail.

A local archive, if you need one, is still:

```sh
xcodebuild -project Prior.xcodeproj -scheme Prior -configuration Release \
  -destination 'generic/platform=iOS' -archivePath build/Prior.xcarchive archive
xcodebuild -exportArchive -archivePath build/Prior.xcarchive \
  -exportPath build/export -exportOptionsPlist Config/ExportOptions.plist
```

## Store listing (Turkish primary)

Already entered on the PRIOR record. Kept here so the wording can be checked.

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
No account. The app is a private self-knowledge log in Turkish. Morning cards are bets against yourself; points are not money and cannot be cashed. Steps, exercise minutes and walking distance are read from Health to settle those cards and are never written back. If Health has no reading, the card is closed as unmeasured and is not scored as zero. There is no backend, no analytics and no in-app purchase. Privacy Policy: https://keremsek99-wq.github.io/prior/privacy.html Support: https://keremsek99-wq.github.io/prior/support.html
@@
@@review-tr
Hesap yok. Uygulama Türkçe, özel bir kendini tanıma günlüğü. Sabah kartları kendine karşı bahis; puan para değildir ve bozdurulamaz. Adım, egzersiz dakikası ve yürüme mesafesi yalnızca o kartları sonuçlandırmak için okunur, Sağlık’a yazılmaz. Okuma yoksa kart ölçülemedi sayılır ve sıfır olarak puanlanmaz. Sunucu, analiz ve uygulama içi satın alma yoktur. Gizlilik: https://keremsek99-wq.github.io/prior/privacy.html Destek: https://keremsek99-wq.github.io/prior/support.html
@@
