# Promise list (testing gate 1)

Everything the app, its plan and its store page may claim, with the test that proves it. A claim without a test comes out.
`scripts/check_promises.py` fails if a test named here is missing, or if quoted words are no longer in the app.
**Phone** means only a real iPhone, iPad or car can prove it (gates 4 and 5).

## What the app does
| Promise | Proof |
|---|---|
| “Turn one photo into a widget for the car screen and your iPhone.” | `TourTests.testNewPersonLooksAroundThenPicksAPhoto`, `WidgetTests.testHomeScreenWidgets`, `StoreTests.testHomeScreenForTheStore`, `StoreTests.testScreensForEachCountry`. Phone: the car screen |
| Cuts the car out and puts it in a glowing scene | `TourTests.testFittingACarThatWasCutOut` (with a ready cut-out). Phone: the cutting itself, because Apple's finder does not run in the simulator |
| “Change the scene or fit” works later, without picking the photo again | `SavingTests.testTheSceneCanBeChangedLater`, `TourTests.testFittingACarThatWasCutOut` |
| “Live sky”: “The sky over your car follows the time of day.” It changes at 5, 8, 17, 19 and 21 o'clock, also with the app closed | `RulesTests.testTheSkyFollowsTheTimeOfDay`, `FaceTests.testEverySky`, `SavingTests.testASkyThatFollowsTheClockKeepsAPictureForEachTime`. Phone: over a day |
| Suggests a glow color that suits the paint | `PhotoTests.testGlowStandsOutFromThePaint` |
| “My own” keeps the photo's background | `TourTests.testFittingACarThatWasCutOut`, `PhotoTests.testAPlainPhotoNeverShowsEmptyEdges`, `PhotoTests.testPhotoBecomesASmallSquare` |
| “No car was found in this photo, so your background stays. A photo of the whole car works best.” | `TourTests.testNewPersonLooksAroundThenPicksAPhoto`. Phone: photos with no car and with two cars |
| Wide, tall, tiny, huge and sideways photos all fit | `PhotoTests.testOddPhotosStillFit`, `PhotoTests.testAPhotoTakenSidewaysIsTurned` |
| A file that is no photo gives a message, not a crash | `PhotoTests.testAFileThatIsNotAPhotoIsRefused` |
| The preview is what the widget shows | Both use the same drawing code: `FaceTests.testEveryWidgetPaintsItsOwnBackground`, `WidgetTests.testHomeScreenWidgets` |
| Widgets keep their picture in the car, where Apple removes the background | `FaceTests.testEveryWidgetPaintsItsOwnBackground`. Phone: the car |
| Widgets stay readable in the Clear and Tinted looks | `FaceTests.testClearAndTintedLooksStayReadable`, `WidgetTests.testHomeScreenWidgets` |
| The photo shows the time, the date and the car's name, each as the person chooses. They can be read on a bright photo too | `RulesTests.testTheTimeAndDateOnThePhotoStayRight`, `FaceTests.testWordsAndWeatherOnThePhoto`, `TourTests.testWordsSurviveClosingTheApp`. Phone: over a day |
| 15 photos of places to put the car in. “From the side” and “From the front” choose the road that fits | `FaceTests.testEveryPlaceHasItsPictures`, `RulesTests.testTheRoadFitsTheWayTheCarStands`, `TourTests.testFittingACarThatWasCutOut` |
| A tall car, such as an SUV, keeps clear of the time, the date and the weather | `RulesTests.testNoCarRunsIntoTheWords`. Phone: seen on an SUV on Dec 30, 2026, before the change |
| “Your car in the weather outside: how warm it is and what changes next. When it rains or snows, it does so on your widget too.” | `RulesTests.testTheWeatherSaysWhatChangesNext`, `FaceTests.testWordsAndWeatherOnThePhoto`, `TourTests.testWeather`. Phone: real weather, because Apple gives none to a simulator |
| Old weather is never shown as new: “No weather right now” | `RulesTests.testOldWeatherIsNeverShown` |
| “It is checked again every 3 hours.” | `RulesTests.testAppleIsAskedOnlyNowAndThen`, `SavingTests.testTheWeatherIsKeptAndDeleted` |
| “The app asks for it only when you tap Show my weather.” Saying no leaves the rest working. Apple gets a place rounded to about a kilometer | `SavingTests.testTheWeatherIsKeptAndDeleted`, `TourTests.testWeather`, `SavingTests.testTheAppAsksForTwoThingsOnly` |
| Tapping a widget opens the app | `WidgetTests.testHomeScreenWidgets` |
| British, Australian and Canadian spelling in the app | `SavingTests.testColourAndTyresInOtherEnglishCountries`, `check_translations.py` |
| Arabic, once the languages are switched on: every screen reads from the right and no English is left | `ArabicTests.testEveryScreenIsArabicAndMirrored`, on a Mac with `scripts/simulator.sh arabic`. Version 1 has no Arabic: `check_release.sh` |
| Numbers are written the way the person writes them | `RulesTests.testNumbersFollowThePlace` |
| The clock is right, in the phone's 12 or 24 hour style | `RulesTests.testClockFollowsTheTimeStyle`, `RulesTests.testClockUpdatesOnTheMinute`. Phone: over a day |
| Dates counts whole days, says Today, then counts how late something is, or the days since a trip | `RulesTests.testCountdownCountsWholeDays`, `RulesTests.testCountdownUpdatesAtMidnight`, `RulesTests.testTheRingFillsOverTheLastThirtyDays` |
| The date stays the same when traveling, and on phones with another calendar | `RulesTests.testTheDayStaysTheSameWhenTraveling`, `TourTests.testOtherPlaces` |
| Dates shows what is due next. Something that comes back stays until “Mark as done”, then moves to its next time. A trip makes way once it is over | `RulesTests.testTheWidgetShowsWhatIsDueNext`, `RulesTests.testDoneMovesADateToItsNextTime`, `TourTests.testDates` |
| Drive: one tap starts it, the next one stops it. It shows how long the drive has lasted, “Break at” two hours after the start, then “Time for a break” | `RulesTests.testADriveCountsUpToTheBreak`, `WidgetTests.testTheDriveWidgetStartsWithOneTap`, `TourTests.testADriveAndAParkedCar`. Phone: a tap on the car screen, also with the iPhone locked |
| “Let it start and stop by itself”: Apple's Shortcuts can start a drive when the iPhone connects to the car, and stop it when the connection ends | `RoadTests.testTheButtonsOnTheWidgetsChangeWhatTheAppShows`, `ShortcutsTests.testTheStepsForAnAutomation` shows Apple's buttons. Phone: follow the steps in a car |
| Start drive and Stop drive stand under Carglance in Shortcuts, and Siri knows both | `ShortcutsTests.testTheStepsForAnAutomation` walks the way there, `scripts/simulator.sh` checks that Apple's build tool found both. Phone: find them in Shortcuts, say one to Siri |
| “A stop of less than 10 minutes counts as the same drive.” Parking ends it | `RulesTests.testAShortStopIsPartOfTheSameDrive`, `RoadTests.testTheButtonsOnTheWidgetsChangeWhatTheAppShows` |
| Parking: the spot and the minutes left. “The widget counts down. There is no alarm. Starting a drive clears it.” | `RulesTests.testTheMeterCountsDown`, `RoadTests.testTheButtonsOnTheWidgetsChangeWhatTheAppShows`, `TourTests.testADriveAndAParkedCar` |
| A tap on a widget and a change in the app never undo each other | `RoadTests.testATapOnAWidgetIsNotLostInTheApp` |
| Car card: the mileage and the day of the next service, tire pressure, fuel and height, only what was filled in | `RulesTests.testServiceAndFactsShowWhatWasTyped`, `TourTests.testServiceAndCarFacts` |
| Plus widgets can be tried before anything is typed, and filled in after paying | `TourTests.testNothingHasToBeTypedBeforePlus`, `RoadTests.testBuyingPlusForAnEmptyWidgetOpensIt`, `RoadTests.testTheServicePreviewKeepsTheExample` |
| Any name or title fits in its widget | `FaceTests.testOddWordsStayInside` |
| The four car steps and four phone steps are right | `TourTests.testEveryScreen` shows them. Phone: follow them |

## Free and Plus
| Promise | Proof |
|---|---|
| Free: 1 photo, changed as often as they like | `SavingTests.testFreeReplacesThePhotoAndPlusKeepsTwenty` |
| Free: 5 scenes, the ones without a lock: Night glow, Live sky, Track day, Dry lake and White garage. Plus: all 20 | `RulesTests.testTheListOfNewThingsIsWhatIsInTheApp` |
| Free: the Ring clock and 6 colors, one for all widgets | `RulesTests.testFreeKeepsOnePhotoRingAndOneColor` |
| Free: 1 date. Plus: “All 20 dates added” | `RulesTests.testOneDateIsFreeAndPlusKeepsTwenty` |
| Plus: “Add more and they take turns, one an hour.” | `RulesTests.testPhotosTakeTurnsAndMatchTheWidgetUpdates` |
| Plus: 20 photos, then “All 20 photos added” | `SavingTests.testFreeReplacesThePhotoAndPlusKeepsTwenty`, `TourTests.testPlusWithTwentyPhotos` |
| Plus: 7 more clock styles, all 7 widgets, a color for each. Free has 5 widgets | `RulesTests.testFreeKeepsOnePhotoRingAndOneColor`, `TourTests.testPlusWithTwentyPhotos` |
| “Try it as long as you like. Plus lets you add it to your car or phone.” | `TourTests.testEveryScreen` |
| “Plus gets a new scene for your car and a new clock style every month, in an app update.” | `FaceTests.testEveryScene`. The next ones are drawn in `Later/`; `check_promises.py` warns when fewer than two are ready |
| “New in this version” and “Already here” show exactly what is in the app. Nothing is announced or locked by date | `RulesTests.testTheListOfNewThingsIsWhatIsInTheApp`, `TourTests.testEveryScreen` |
| The prices come from Apple: $4.99 a month or $19.99 a year, with no trial | `PurchaseTests.testPrices`, `TourTests.testBuyingPlusFromTheCarCard` |
| The yearly plan gives the same Plus for a year. Going from the month to the year keeps Plus on | `PurchaseTests.testTheYearlyPlanTurnsPlusOnForAYear`, `PurchaseTests.testSwitchingFromTheMonthToTheYearKeepsPlusOn` |
| “Renews every month until you cancel.”, “Renews every year until you cancel.” | `PurchaseTests.testRenewingKeepsPlusOn`, `PurchaseTests.testCanceledPlusStaysUntilThePaidMonthEnds` |
| “Manage plan” opens Apple's own page to cancel | `TourTests.testBuyingPlusFromTheCarCard` shows it, `TourTests.testCancelingWorksWhenApplesPageDoesNotCome`. Phone: cancel there |
| After canceling, Plus stays until the paid month ends | `PurchaseTests.testCanceledPlusStaysUntilThePaidMonthEnds`, `RulesTests.testPlusFollowsWhatAppleSays` |
| “Apple could not charge your card. Update it in your Apple Account to keep Plus.” | `PurchaseTests.testAFailedCardGetsTheExtraDaysAndThenEnds`, `PurchaseTests.testAFailedCardWithoutExtraDaysEndsPlus` |
| When Plus ends, widgets go back to the free look by themselves and nothing is deleted | `RulesTests.testWidgetsGoBackToFreeWhenPlusEnds`. Phone: with the app closed |
| Paying unlocks at once and leads back to the widget they wanted | `TourTests.testBuyingPlusFromTheCarCard` |
| Two quick taps pay once | `PurchaseTests.testTwoQuickTapsPayOnce` |
| Canceling changes nothing and says nothing | `PurchaseTests.testCancelingChangesNothing` |
| “The purchase did not go through. Please try again.” | `PurchaseTests.testAFailedPaymentCanBeTriedAgain` |
| “This purchase is waiting for approval. Plus turns on by itself once it is approved.” | `PurchaseTests.testAskToBuyWaitsThenTurnsOn`, `PurchaseTests.testAskToBuyRefusedStaysFree`, `TourTests.testARefusedAskToBuyStaysFree`, `PurchaseTests.testAStateThatIsNoneOfApplesDoesNotCount` |
| A purchase Apple interrupts finishes later and is paid once | `PurchaseTests.testAnInterruptedPurchaseFinishesLaterAndPaysOnce` |
| Restore works after reinstalling | `PurchaseTests.testRestoreBringsPlusBackAfterReinstalling`. Phone: P19 |
| “No active plan was found for this Apple Account.” | `PurchaseTests.testRestoreWithNothingToRestoreSaysSo` |
| A refund locks Plus again and keeps everything the person made | `PurchaseTests.testBuyingTurnsOnAndARefundTurnsOff`, `SavingTests.testARefundKeepsEverythingThePersonMade` |
| Without a connection Plus stays on, and others can “Try again” | `PurchaseTests.testPlusStaysOnWhenAppleSaysNothing`, `PurchaseTests.testNoStoreOffersToTryAgain`, `TourTests.testNoStore` |
| Plus opens by itself once ever, after the first widget is in place. Never without a price, during a task or for people who pay | `TourTests.testPlusOpensByItselfOnlyOnce`, `TourTests.testPlusDoesNotOpenByItselfWithoutAPrice`, `SavingTests.testPlusOpensByItselfOnlyWhenNobodyIsBusy` |
| Closing Plus leads back to where they were | `TourTests.testEveryScreen` |

## Private and safe
| Promise | Proof |
|---|---|
| “No account, no ads, no tracking. Everything is saved on this phone.” | `check_promises.py`: no internet code, no outside packages, privacy file matches |
| “The app only sees the photos you pick. Cutting out your car happens on your iPhone, and no photo is uploaded.” | `SavingTests.testTheAppAsksForTwoThingsOnly`, `check_promises.py` |
| “Use Delete everything I made in Settings, or delete the app, and it is all gone.” | `SavingTests.testDeletingEverythingRemovesTheFilesAndKeepsPlus`, `TourTests.testDeletingEverythingAsksFirst`. Phone: P21 |
| “Save my pictures” is free, also after Plus ends | `SavingTests.testEveryPictureCanBeSavedWithoutPlus`, `TourTests.testEveryScreen`. Phone: save one to Photos |
| “Save what I typed” gives everything typed as plain text, free, also after Plus ends | `SavingTests.testDatesAndNameCanBeSavedWithoutPlus`, `TourTests.testEveryScreen` |
| “Sample car photo by Bill Abbott, CC BY 4.0, edited” credits the photo the app starts with. No car maker's name or badge shows | `TourTests.testEveryScreen` shows it |
| Without a date, Dates says “Add a date” and shows no made-up deadline | `TourTests.testNewPersonLooksAroundThenPicksAPhoto` |
| Works offline, except buying | `check_promises.py`, `TourTests.testNoStore`. Phone: P9 |
| No prices or selling in widgets | `check_promises.py`, `check_release.sh` |
| Nothing made for testing is in the version customers get | `check_release.sh` |
| “Send feedback”, “Read the full policy” and the terms open the right page | `check_release.sh` |

## Works every time
| Promise | Proof |
|---|---|
| Everything comes back after closing the app, also words not saved yet | `SavingTests.testEverythingComesBack`, `TourTests.testWordsSurviveClosingTheApp`, `TourTests.testATypedDateSurvivesClosingTheApp` |
| A damaged file never costs the photos or the rest | `RulesTests.testOneDamagedPartDoesNotCostTheRest`, `SavingTests.testAHalfWrittenFileKeepsThePhotos` |
| Later versions open what version 1.0 saved. The file says which version it is | `RulesTests.testVersionOneFileOpens`, `RulesTests.testVersionTwoFileOpens`, `RulesTests.testVersionThreeFileOpens`, `SavingTests.testLooksFromVersionOneOpen` |
| Every screen has a way back, and random tapping never breaks it | `TourTests.testEveryScreen`, `TourTests.testGoingBackQuickly`, `TourTests.testATapAtTheTopScrollsUp`, `RandomTapTests.testFiveMinutes` |
| Apple's rating question comes once, after the third thing they finish. Never next to Plus or during a task | `SavingTests.testTheRatingQuestionComesOnceAfterTheThirdThingTheyFinish` |
| Usable with the largest text and with VoiceOver | `TourTests.testEveryScreenWithTheLargestText`, `AuditTests.testEveryScreen`, `AuditTests.testFirstOpenAndNoPhoto`, `AuditTests.testFitAndPlus`. Phone: P11, P12 |
| The last thing on every page comes clear of the buttons at the bottom, also with the largest text | `TourTests.testEveryScreen`, `TourTests.testEveryScreenWithTheLargestText`, `TourTests.testFittingACarThatWasCutOut` |

## When something gets in the way
| What happens | Proof | What the person sees |
|---|---|---|
| No internet | `TourTests.testNoStore` | Everything works except buying. “The App Store could not be reached.” |
| A phone call or another app | `TourTests.testFittingACarThatWasCutOut` | The same screen, with their changes |
| iPhone closes the app halfway | `TourTests.testWordsSurviveClosingTheApp`, `TourTests.testATypedDateSurvivesClosingTheApp` | Typed words are kept. A photo not yet confirmed has to be picked again |
| Photo saving is refused | `SavingTests.testTheAppAsksForTwoThingsOnly`. Phone: refuse it | iPhone says so. The picture stays in the app. Nothing else needs a permission |
| The phone is full | `SavingTests.testAFullPhoneSaysSoAndKeepsWhatWasThere` | “Your last change could not be saved. Free up some space and try again.” What was there stays |
| The card fails | `RulesTests.testPlusFollowsWhatAppleSays`, `TourTests.testAFailedCardWithoutExtraDaysTurnsPlusOff`, `TourTests.testAFailedCardKeepsPlusDuringTheExtraDays` | Plus stays on during Apple's extra days, then stops |
| Paying again after Plus ended | `TourTests.testPayingAgainAfterPlusEnded` | Plus is on again |
| Plus ends | `RulesTests.testWidgetsGoBackToFreeWhenPlusEnds`, `PurchaseTests.testPlusStopsAtItsEndWhileTheAppIsOpen`, `SavingTests.testEveryPictureCanBeSavedWithoutPlus` | The free look, nothing deleted, everything can be saved |
| Low Power Mode | `RulesTests.testClockUpdatesOnTheMinute`. Phone: an hour with it on | iPhone may refresh widgets less often. The clock has two hours of times ready |

## Limits
| Limit | At the limit | One past it |
|---|---|---|
| Night glow, Live sky and My own (free) | All three work | Other scenes can be tried on the photo. “Use it with Plus” opens Plus |
| 1 photo (free) | It shows on the widget | “Change photo” takes its place. “Add up to” 20 opens Plus |
| 1 date (free) | It shows on the widget and can be changed | “Add more with Plus” opens Plus |
| 20 dates (Plus) | “All 20 dates added”, the button is off | Not possible until one is removed |
| 20 photos (Plus) | “All 20 photos added”, the button is off | Not possible until one is removed |
| 18 letters in a name, 20 in the title of a date | Shown in full, smaller if needed | Typing stops |

## First open to first widget
| Step | Why it is there |
|---|---|
| 1. “Choose a photo” | The one thing the app needs. “Look around first” skips it |
| 2. Tap a photo in Apple's picker | No permission needed |
| 3. “Looks good” | Shows the result and lets them fix the fit |
| 4. “Add to my car or phone” | Apps may not add widgets themselves |
| 5. Pick car or phone, follow four steps | The two places work differently |
| 6. Back in the app, Plus opens by itself, once ever | They have seen their widget. The close button shows at once and leads back to the main screen |

The first three steps take less than two minutes: `TourTests.testNewPersonLooksAroundThenPicksAPhoto` measures it.

A photo that is picked but not yet confirmed with “Looks good” is not kept if iPhone closes the app. Picking it again takes two taps.

## Not ready for the App Store
- Everything marked Phone.
- In App Store Connect: turn on Apple's extra days for failed cards (16 days).
