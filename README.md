# Car widgets

An iPhone app that turns a photo of your car into widgets for the car screen and the Home Screen.
Name: Carglance (the owner picked it on Dec 24, 2026). Needs iOS 26.2, the lowest version our Macs can test.

- `App/` the app. `Widgets/` the seven widgets. `Shared/` the settings, rules and widget pictures both use.
- `Tests/` the rules, photos and purchases. `UITests/` a walk through the app and the real widgets.
- `design/` the approved look and all 17 screens.
- `scripts/make_project.py` writes the Xcode project. New Swift files need no change to it.
- `App/Scenes.swift` draws the scenes. `Drop.all` in `Shared/Model.swift` says which scene and clock arrive in which month.
- `docs/store-page.md` is the draft for the App Store page.
- `docs/promises.md` lists every promise the app makes and the test that proves it. `scripts/check_promises.py` checks the list.
- To test on Macs at GitHub, change `ci/mac-run.txt` and push. For one small set, write it in `ci/small-run.txt`. iOS 26.2 runs everything with test purchases, iOS 27 runs the rest.

## Before the App Store
- The privacy, terms and contact pages in `App/Links.swift` must stay true to what the app does.
- Try it on a real iPhone, on an iPad and in a car.
- Widgets never mention prices or Plus. Apple does not allow it.

The Sora font is under the SIL Open Font License (`Shared/Fonts/Sora-OFL.txt`). The sample car is a photo by [Bill Abbott](https://www.flickr.com/photos/wbaiv/34522220696/), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), with the background and every badge removed.
