# Workout

A Flutter app for logging a fixed weekly training split, with a native
SwiftUI Home Screen and Lock Screen widget on iPhone.

```
lib/                 Flutter app (Today, Program, History, Settings)
  model.dart         data types — same JSON as the widget's Swift types
  logic.dart         today's state, Done / − / + / Undo
ios/Runner/          Flutter iOS host + AppDelegate bridge to the widget
ios/WorkoutWidget/   SwiftUI + WidgetKit + App Intents widget extension
test/                logic and JSON-format tests
codemagic.yaml       builds an unsigned Workout.ipa for AltStore
```

## How the app and the widget share data

Both read and write one `workout.json` in the App Group container
`group.io.workoutwidget.shared`. The Flutter app gets that folder's path from
`AppDelegate.swift` over the `workout/widget` channel and asks it to reload the
widget after every change. The widget's buttons (Done, −, +, Undo, Start) run
App Intents in Swift that edit the same file. **If you change the data model,
change `lib/model.dart`, `lib/logic.dart` and `ios/WorkoutWidget/Model.swift`
together.**

AltStore renames App Groups when it re-signs with a free Apple ID; both sides
read the new name from the `ALTAppGroups` Info.plist key.

## Build

Push to `main` and Codemagic builds `Workout.ipa` (see `codemagic.yaml`).
Locally: `flutter test`, `flutter run -d chrome` for a quick look in a browser
(no widget there), `flutter build ios --no-codesign` on a Mac.

The widget target was added to the Xcode project with
`ruby scripts/add_widget_target.rb` (needs the `xcodeproj` gem).

## Install from Windows with a free Apple ID

1. Install AltServer from altstore.io (plus iTunes and iCloud from apple.com,
   not the Microsoft Store) and use it to put AltStore on the iPhone.
2. Download `Workout.ipa` from the Codemagic build onto the phone, then in
   AltStore › My Apps tap **+** and pick it.
3. In the app, Settings should say **Widget storage: Shared ✓**.

Geist font © Vercel, SIL Open Font License (`assets/fonts/Geist-OFL.txt`).
