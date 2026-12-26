# Rules for this repo

- The app is called Carglance. The owner chose the name on Dec 24, 2026. The old working name must not come back: a Mac app sells under it.

- The owner approved look 4, logo 5 and the plan on Dec 24, 2026. Price since Dec 24, 2026: $4.99 a month or $19.99 a year, no trial, no one-time price. Any price change needs their approval.
- Live sky is the unique feature and stays free (owner, Dec 24, 2026). Sound on connecting and weather stay out of version 1.
- Plus opens by itself once ever, on the main screen after the first widget is in place (`AppModel.mayShowPlusOnce`). The owner approved this on Dec 24, 2026.
- Plus gets one scene and one clock style every month, each as a real app update (owner, Dec 24, 2026). Nothing in the app is locked by date and nothing is announced as coming. The next ones wait in `Later/`, outside the app. Always keep two ready.
- Everything a person made can be saved and deleted in the app, free, also after Plus ends.
- When the saved file changes shape, raise `Setup.currentVersion`, bring older files up to date in `init(from:)`, and keep a test that opens the old file.
- When Plus ends, nothing a person made is deleted.
- Native SwiftUI, StoreKit 2 and Apple frameworks only. No server, account, ads, tracking, paid service or third-party package.
- This repo is public: no secrets, private notes or personal details in code, logs or commit messages.
- Batch changes before a Mac build. Never turn on paid overage.
- CarPlay removes widget backgrounds, so draw the photo and color as content. The simulator cannot add widgets to its car screen: check that with a real iPhone.
- No car makers' logos. "CarPlay" stays out of the app name, icon and keywords.
- Never put the owner's name or email in the app, its listing or its files.
- Submitting to the App Store needs the owner's go-ahead.
- No prices, ads or upgrade messages in widgets.
- `App/PrivacyInfo.xcprivacy` must match what the code uses.
- The app must stay ready for translation. Plain text in `Text`, `Button` and the page helpers translates by itself. Anything kept as a `String` goes through `String(localized:)`, or `localized()` in `Shared/Model.swift`, which also runs on Linux.
- Ten languages, Arabic included, wait in `Later/`, switched off in version 1 (owner, Dec 24, 2026). `scripts/check_translations.py` fails when a text is new or changed: add it in all ten. Arabic needs all six number forms. How to switch them on: `Later/README.md`.
