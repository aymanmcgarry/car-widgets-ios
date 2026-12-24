# Promise list (testing gate 1)

Everything the app, its plan and its store page may claim, with the test that proves it. A claim without a test comes out.
`scripts/check_promises.py` fails if a test named here is missing, or if quoted words are no longer in the app.
**Phone** means only a real iPhone, iPad or car can prove it (gates 4 and 5).

## What the app does
| Promise | Proof |
|---|---|
| “Turn one photo into a widget for the car screen and your iPhone.” | `TourTests.testNewPersonLooksAroundThenPicksAPhoto`, `WidgetTests.testHomeScreenWidgets`. Phone: the car screen |
| Cuts the car out and puts it in a glowing night scene | `TourTests.testFittingACarThatWasCutOut` (with a ready cut-out). Phone: the cutting itself, because Apple's finder does not run in the simulator |
| Suggests a glow color that suits the paint | `RulesTests.testGlowStandsOutFromThePaint` |
| “Turn off to keep your background” | `PhotoTests.testAPlainPhotoNeverShowsEmptyEdges`, `PhotoTests.testPhotoBecomesASmallSquare` |
| “No car was found in this photo, so your background stays. A photo of the whole car works best.” | `TourTests.testNewPersonLooksAroundThenPicksAPhoto`. Phone: photos with no car and with two cars |
| Wide, tall, tiny, huge and sideways photos all fit | `PhotoTests.testOddPhotosStillFit`, `PhotoTests.testAPhotoTakenSidewaysIsTurned` |
| A file that is no photo gives a message, not a crash | `PhotoTests.testAFileThatIsNotAPhotoIsRefused` |
| The preview is what the widget shows | Both use the same drawing code: `FaceTests.testEveryWidgetPaintsItsOwnBackground`, `WidgetTests.testHomeScreenWidgets` |
| Widgets keep their picture in the car, where Apple removes the background | `FaceTests.testEveryWidgetPaintsItsOwnBackground`. Phone: the car |
| Widgets stay readable in the Clear and Tinted looks | `FaceTests.testClearAndTintedLooksStayReadable`, `WidgetTests.testHomeScreenWidgets` |
| Tapping a widget opens the app | `WidgetTests.testHomeScreenWidgets` |
| The clock is right, in the phone's 12 or 24 hour style | `RulesTests.testClockFollowsTheTimeStyle`, `RulesTests.testClockUpdatesOnTheMinute`. Phone: over a day |
| The countdown counts whole days, says Today, then counts the days since | `RulesTests.testCountdownCountsWholeDays`, `RulesTests.testCountdownUpdatesAtMidnight`, `RulesTests.testTheRingFillsOverTheLastThirtyDays` |
| The date stays the same when traveling, and on phones with another calendar | `RulesTests.testTheDayStaysTheSameWhenTraveling`, `TourTests.testOtherPlaces` |
| Any name or title fits in its widget | `FaceTests.testOddWordsStayInside` |
| The four car steps and four phone steps are right | `TourTests.testEveryScreen` shows them. Phone: follow them |

## Free and Plus
| Promise | Proof |
|---|---|
| Free: 1 photo, changed as often as they like | `SavingTests.testFreeReplacesThePhotoAndPlusKeepsTwenty` |
| Free: the Ring clock and 6 colors, one for all widgets | `RulesTests.testFreeKeepsOnePhotoRingAndOneColor` |
| Plus: “Add more and they take turns, one an hour.” | `RulesTests.testPhotosTakeTurnsAndMatchTheWidgetUpdates` |
| Plus: 20 photos, then “All 20 photos added” | `SavingTests.testFreeReplacesThePhotoAndPlusKeepsTwenty`, `TourTests.testPlusWithTwentyPhotos` |
| Plus: 5 clock styles, all 4 widgets, a color for each | `RulesTests.testFreeKeepsOnePhotoRingAndOneColor`, `TourTests.testPlusWithTwentyPhotos` |
| “Try it as long as you like. Plus lets you add it to your car or phone.” | `TourTests.testEveryScreen` |
| The price comes from Apple: $19.99 | `PurchaseTests.testPrice`, `TourTests.testBuyingPlusFromTheCountdown` |
| “One payment, yours for good. No subscription.” | `PurchaseTests.testPrice`, `PurchaseTests.testPlusStaysOnWhenAppleSaysNothing` |
| Paying unlocks at once and leads back to the widget they wanted | `TourTests.testBuyingPlusFromTheCountdown` |
| Two quick taps pay once | `PurchaseTests.testTwoQuickTapsPayOnce` |
| Canceling changes nothing and says nothing | `PurchaseTests.testCancelingChangesNothing` |
| “The purchase did not go through. Please try again.” | `PurchaseTests.testAFailedPaymentCanBeTriedAgain` |
| “This purchase is waiting for approval. Plus turns on by itself once it is approved.” | `PurchaseTests.testAskToBuyWaitsThenTurnsOn`, `PurchaseTests.testAskToBuyRefusedStaysFree` |
| A purchase Apple interrupts finishes later and is paid once | `PurchaseTests.testAnInterruptedPurchaseFinishesLaterAndPaysOnce` |
| Restore works after reinstalling | `PurchaseTests.testRestoreBringsPlusBackAfterReinstalling`. Phone: P19 |
| “No earlier purchase was found for this Apple Account.” | `PurchaseTests.testRestoreWithNothingToRestoreSaysSo` |
| A refund locks Plus again and keeps everything the person made | `PurchaseTests.testBuyingTurnsOnAndARefundTurnsOff`, `SavingTests.testARefundKeepsEverythingThePersonMade` |
| Without a connection Plus stays on, and others can “Try again” | `PurchaseTests.testPlusStaysOnWhenAppleSaysNothing`, `PurchaseTests.testNoStoreOffersToTryAgain`, `TourTests.testNoStore` |
| Closing Plus leads back to where they were | `TourTests.testEveryScreen` |

## Private and safe
| Promise | Proof |
|---|---|
| “No account, no ads, no tracking. Everything is saved on this phone.” | `check_promises.py`: no internet code, no outside packages, privacy file matches |
| “The app only sees the photos you pick. Cutting out your car happens on your iPhone, and nothing is uploaded.” | `SavingTests.testTheAppAsksForNoPermission`, `check_promises.py` |
| “Use Delete my photo in Settings, or delete the app, and everything is gone.” | `SavingTests.testDeletingPhotosRemovesTheFiles`. Phone: P21 |
| Works offline, except buying | `check_promises.py`, `TourTests.testNoStore`. Phone: P9 |
| No prices or selling in widgets | `check_promises.py`, `check_release.sh` |
| Nothing made for testing is in the version customers get | `check_release.sh` |
| Every link opens | `check_release.sh` |

## Works every time
| Promise | Proof |
|---|---|
| Everything comes back after closing the app, also words not saved yet | `SavingTests.testEverythingComesBack`, `TourTests.testWordsSurviveClosingTheApp` |
| A damaged file never costs the photos or the rest | `SavingTests.testOneDamagedPartDoesNotCostTheRest`, `SavingTests.testAHalfWrittenFileKeepsThePhotos` |
| Later versions open what version 1.0 saved | `SavingTests.testVersionOneFileOpens` |
| Every screen has a way back, and random tapping never breaks it | `TourTests.testEveryScreen`, `RandomTapTests.testFiveMinutes` |
| Usable with the largest text and with VoiceOver | `TourTests.testEveryScreenWithTheLargestText`, `AuditTests.testEveryScreen`, `AuditTests.testFirstOpenAndNoPhoto`, `AuditTests.testFitAndPlus`. Phone: P11, P12 |

## Limits
| Limit | At the limit | One past it |
|---|---|---|
| 1 photo (free) | It shows on the widget | “Change photo” takes its place. “Add up to” 20 opens Plus |
| 20 photos (Plus) | “All 20 photos added”, the button is off | Not possible until one is removed |
| 18 letters in a name, 20 in a countdown title | Shown in full, smaller if needed | Typing stops |

## First open to first widget
| Step | Why it is there |
|---|---|
| 1. “Choose a photo” | The one thing the app needs. “Look around first” skips it |
| 2. Tap a photo in Apple's picker | No permission needed |
| 3. “Looks good” | Shows the result and lets them fix the fit |
| 4. “Add to my car or phone” | Apps may not add widgets themselves |
| 5. Pick car or phone, follow four steps | The two places work differently |

A photo that is picked but not yet confirmed with “Looks good” is not kept if iPhone closes the app. Picking it again takes two taps.

## Not ready for the App Store
- `App/Links.swift` has no contact address and no privacy page yet.
- Everything marked Phone.
