// Where the JSON lives.
//  - iOS: the App Group container shared with the widget (path from Swift).
//  - Android: the app's documents folder.
//  - Web preview: the browser's local storage.
export 'storage_web.dart' if (dart.library.io) 'storage_io.dart';
