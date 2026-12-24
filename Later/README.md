# Next monthly updates

Drawn and ready, but not part of the app: no target reads this folder. Each update brings one scene and one clock style.

To add one:
1. Move its drawing into `App/Scenes.swift` and `Shared/WidgetFaces.swift`, and add both cases with their titles in `Shared/Model.swift`.
2. Put a new `Drop` first in `Drop.all`. The app, the price page and the counts follow by themselves.
3. Add their names in every language and to `TourTests.testPlusWithTwentyPhotos`.
4. Say in “What’s New” and in the reviewer note exactly what was added.
5. Test the new version over data saved by the one before it.
