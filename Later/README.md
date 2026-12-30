# Next monthly updates

Drawn and ready, but not part of the app: no target reads this folder. Each update brings one scene and one clock style.

To add one:
1. Move its drawing into `App/Scenes.swift` and `Shared/WidgetFaces.swift`, and add both cases with their titles in `Shared/Model.swift`.
2. Put a new `Drop` first in `Drop.all`. The app, the price page and the counts follow by themselves.
3. Add their names in every language and to `TourTests.testPlusWithTwentyPhotos`.
4. Say in “What’s New” and in the reviewer note exactly what was added.
5. Test the new version over data saved by the one before it.

# Ten languages

`Localizable.xcstrings` (every text) and `InfoPlist.xcstrings` (the photo question) hold Spanish for Mexico and for Spain, Portuguese for Brazil, Japanese, German, French, Italian, Korean, Traditional Chinese and Arabic. They are not part of version 1. `scripts/check_translations.py` runs on every push, so a new or changed text can't be forgotten.

To switch them on, in the first update after four weeks:
1. Move the first file to `Shared/`, the second and `AppShortcuts.xcstrings` (what people say to Siri) to `App/`, put the British and Canadian words that are in `Shared/` now into it, change `CATALOG` and `SPOKEN` in the check, and leave all of them out of `Package.swift`.
2. Add the languages to `knownRegions` in `scripts/make_project.py`.
3. Give each language its own `clockWords` for the Words clock, or leave that clock out there.
4. Run `TourTests` in each language and look at every picture for cut-off words.
5. Arabic reads from the right. `scripts/simulator.sh arabic` switches the languages on for that Mac only and walks through every screen. Clocks, rings and the car photo stay as they are, everything around them turns.
6. Let a fluent reader check the price page, and the weather lines at 1 o'clock in Spanish, Portuguese and Italian (“a las 1:00”).
7. The Drive page names buttons in Apple's Shortcuts app (Automation, New Automation, Connects, Disconnects, Run Immediately). Read Apple's own words for them on an iPhone in each language and copy them exactly.
8. The store pages wait in `store/`, one file per language, with their length limits checked. Read the search words again first. Store page, pictures and price names go live in the same update.

Arabic names of the waiting updates: Desert dusk غسق الصحراء, Words الكلمات, Moonlit coast ساحل مقمر, Dots النقاط, Light tunnel نفق الضوء, Horizon الأفق. The Words clock in Arabic is in `ArabicClockWords.swift`.
