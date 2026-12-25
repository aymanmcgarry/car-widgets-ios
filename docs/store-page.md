# App Store page (draft)

Nothing here is submitted. The owner approves it first. Every claim is in `promises.md`.

**Name:** Car Widgets: Carglance (22 of 30 letters). Chosen by the owner on December 24, 2026. The name under the icon stays Carglance
**Subtitle:** Dashboard photo, clock & dates (30 of 30)
**Keywords:** auto,vehicle,screen,drive,theme,garage,registration,reminder,oil,display,dash,night,glow,neon (93 of 100)
**Searches to aim for:** car widgets, car dashboard widgets, car dashboard. Small apps fill most of their top 10 (US App Store, December 24, 2026).

Searched again on December 25, 2026, after the fresh-eyes check passed: in all four countries, 6 to 10 of the first 10 apps for these searches have under 1,000 ratings. The App Store suggests “car widgets” and “car dashboard” in all four, and “car dashboard widgets” in the United States. Name, subtitle and keywords stay as they are.

**First screenshot:** the car screen with the owner's own car on it. Caption: “Your car on your car screen”, with Live sky below it. None of the 10 apps we compared on December 24, 2026 shows such a sky.

## United Kingdom, Australia and Canada
Same name. Every one of these searches leads with small apps there too (December 24, 2026). “Color” becomes “colour” in all three descriptions.

| Country | Subtitle | Keywords | First dates in the description |
|---|---|---|---|
| UK | Dashboard photo, clock & dates | auto,vehicle,screen,drive,theme,garage,mot,tax,service,insurance,reminder,display,dash,night,glow (97) | MOT, insurance, road tax, service |
| Australia | Dashboard photo, clock & dates | auto,vehicle,screen,drive,theme,garage,rego,service,insurance,reminder,display,dash,night,glow,ute (98) | rego, insurance, service, trips |
| Canada | Dashboard photo, clock & dates | auto,vehicle,screen,drive,theme,garage,registration,reminder,oil,tires,display,dash,night,glow (94) | registration, insurance, oil change, winter tires |

## Description
Put your own car on your car screen.

Choose one photo. Carglance cuts out your car on your iPhone and turns it into a widget for the car screen and the Home Screen. Nothing is uploaded.

LIVE SKY, FREE
Your car stands under a sky that follows the time of day: dawn, day, sunset, dusk and night. It changes by itself, also with the app closed.

FREE
• A widget with your own car, in 2 scenes and 6 glow colors
• A clock that fills through the day
• 1 date to remember, such as your registration. It counts the days and says when it is late
• No ads, no account, no time limit

PLUS
• 3 more scenes and 7 more clock styles
• 20 dates: registration, insurance, oil change, inspection, trips
• 20 photos that take turns, one an hour
• A widget with your car's name, and a color for each widget
• 1 new scene and 1 new clock style every month
Try the scenes, clocks and name in the app before you pay.

Plus is paid by the month or by the year. It renews until you cancel in your Apple Account settings. When it ends, your photos stay and the free widgets keep working.

Needs iOS 26 or later. Works with CarPlay, in cars that have it.

Terms: https://jobcatcherapp.com/terms
Privacy: https://jobcatcherapp.com/privacy/carglance

## Plan in App Store Connect
One group, “Plus”, with two auto-renewable subscriptions that give the same thing. No trial.

| Plan | Price | Shown as | Level |
|---|---|---|---|
| `com.carglance.app.plus.yearly` | $19.99 a year | Plus, yearly | 1 |
| `com.carglance.app.plus.monthly` | $4.99 a month | Plus, monthly | 2 |

Both say: All 4 widgets and something new every month. Extra days for failed cards: on, 16 days.

## Note to the reviewer
- No account is needed. Choose any photo with a car, then tap Looks good.
- What sets the app apart is Live sky, free: under Scene, tap Live sky, then Dawn, Day, Sunset, Dusk or Night.
- To add a widget: hold an empty spot on the Home Screen, Edit, Add Widget, Carglance.
- To see Plus: open Name, then Add it with Plus. It also opens by itself once ever, the first time someone is back on the main screen with a widget in place. The close button shows at once.
- Plus gets one scene and one clock style every month, each time in an app update. Settings, New every month shows what this version has. Nothing is locked by date or switched on from outside.
- Settings also has Save my picture and Delete everything I made. Apple's rating question can come once, after the third finished photo or date. Saving to the photo library is the only permission the app can ask for.
- The app has no server. Photos are cut out on the phone with Apple's Vision framework.
