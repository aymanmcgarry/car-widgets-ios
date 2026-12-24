# Rules for this repo

- The app is called Carglance. The owner chose the name on Dec 24, 2026. The old working name must not come back: a Mac app sells under it.

- The owner approved look 4, logo 5 and the plan on Dec 24, 2026. Price since Dec 24, 2026: $4.99 a month, no trial, no yearly plan, no one-time price. Any price change needs their approval.
- Plus opens by itself once ever, on the main screen after the first widget is in place (`AppModel.mayShowPlusOnce`). The owner approved this on Dec 24, 2026.
- Plus adds one scene and one clock style every month (`Drop.all` in `Shared/Model.swift`). Everything promised is already in the app and listed openly. Add six more months in each update, before they run out.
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
- The first real update adds Spanish (Mexico), Portuguese (Brazil) and Japanese: app, paid screen, store page and screenshots together. The Words clock is written for English, so each language needs its own version of `clockWords`.
