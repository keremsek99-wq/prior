# PRIOR

Bet on yourself in the morning. Face it at night.

PRIOR is an iOS app that measures how well you know yourself. Each morning you swipe through five
cards about your own day: right for yes, left for no, and the further you drag, the surer you say
you are. At night you first report what happened, blind, and only then see what you predicted.
Bets about steps, exercise and distance are settled by the phone, not by you.

Status: early prototype. UI text is Turkish only.

## Layout

| Path | What |
|---|---|
| `PriorCore/` | Swift package with all rules: scoring, tiers, deck building, clock windows, calibration, trust. No UI, fully unit tested. |
| `App/` | SwiftUI app: theme tokens, store, HealthKit provider, the three windows (morning, locked, night). |
| `project.yml` | XcodeGen definition. The `.xcodeproj` is generated, never committed. |
| `scripts/screenshots.sh` | Captures every demo state from a simulator. |
| `.github/workflows/ci.yml` | Runs the core tests, builds the app for the simulator, uploads screenshots. |

## Building without a Mac

Every push to `main` runs CI on a GitHub-hosted macOS runner:

1. `swift test --package-path PriorCore`
2. `xcodegen generate` and `xcodebuild` for the iOS simulator
3. the app is launched in each demo state and the screenshots are uploaded as the `screenshots` artifact

Open the run under **Actions**, then download **screenshots** to see the current UI.

## Building on a Mac

```sh
brew install xcodegen
xcodegen generate
open Prior.xcodeproj
```

Demo states: add the launch argument `-demoState morning` (or `recover`, `locked`, `report`, `night`) to open the
app with frozen sample data and a fixed clock.

## Rules in one place

- Points: `100 × (1 − (outcome − p)² / 0.25)`. 50% is free and worthless; sure and wrong costs more than sure and right earns.
- Swipe tiers commit 55, 70, 85 or 97% confidence.
- Windows: bets 07:00–12:00, results from 22:00. 00:00–06:59 still belongs to the previous day.
- Deck: 2 measured cards with thresholds at the user's own 14-day median, 3 self-reported cards from different categories, no repeats within 2 days.
- Honesty anchor: at night every card is reported blind. On measured cards the report is compared with the phone (`Calibration.trust`), and the measurement always decides the points. A missing reading closes the card as unmeasured: no points, and it is not a trust check. A real reading of zero still scores.
- Anything meant to be shown to other people must use `BetSource.measured`.
- A skipped night can be closed for up to two days: the next launch opens with "what happened yesterday".
- Two local notifications, requested after the first full set of bets. 07:00 repeats every day. 22:00 fires only when that day has bets that still need a night report.

## Not done yet

- Fonts (Fraunces, Geist, Geist Mono) are not bundled; system serif / sans / mono stand in.
- No widget, onboarding beyond one permission screen, Duo mode, backend or analytics.
- The weekly "double" bet exists in the scoring code but has no UI.
- Bundle id `app.prior.ios` is a placeholder.
