import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

const _channel = MethodChannel('workout/widget');

class Storage {
  File? _file;
  bool sharedWithWidget = false;

  Future<File> _target() async {
    if (_file != null) return _file!;
    String? dir;
    if (Platform.isIOS) {
      try {
        dir = await _channel.invokeMethod<String>('containerPath');
        sharedWithWidget = dir != null;
      } on PlatformException {
        dir = null;
      } on MissingPluginException {
        dir = null;
      }
    }
    dir ??= (await getApplicationDocumentsDirectory()).path;
    return _file = File('$dir/workout.json');
  }

  Future<String?> read() async {
    final f = await _target();
    return await f.exists() ? f.readAsString() : null;
  }

  Future<void> write(String json) async {
    final f = await _target();
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(json, flush: true);
    await tmp.rename(f.path);
    if (Platform.isIOS) {
      try {
        await _channel.invokeMethod('reloadWidgets');
      } catch (_) {}
    }
  }
}
