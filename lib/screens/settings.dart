import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../main.dart';
import '../program.dart';
import '../theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final ios = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

    Future<void> share(String name, String mime, String text) async {
      final file = XFile.fromData(Uint8List.fromList(utf8.encode(text)), name: name, mimeType: mime);
      await SharePlus.instance.share(ShareParams(files: [file], fileNameOverrides: [name]));
    }

    void toast(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(children: [
        if (ios)
          ListTile(
            leading: Icon(store.sharedWithWidget ? Icons.check_circle : Icons.error_outline,
                color: store.sharedWithWidget ? T.lime : Colors.orange),
            title: Text('Widget storage: ${store.sharedWithWidget ? 'Shared ✓' : 'Not shared'}'),
            subtitle: Text(store.sharedWithWidget
                ? 'The widget and the app read the same log.'
                : 'The App Group is missing, so the widget can\'t see your sets.'),
          ),
        const Padding(padding: EdgeInsets.fromLTRB(16, 16, 16, 4), child: Text('BACKUP', style: T.caption)),
        ListTile(
          leading: const Icon(Icons.ios_share),
          title: const Text('Export everything (JSON)'),
          onTap: () => share('workout-log.json', 'application/json', store.exportJson()),
        ),
        ListTile(
          leading: const Icon(Icons.table_chart_outlined),
          title: const Text('Export sets (CSV)'),
          onTap: () => share('workout-log.csv', 'text/csv', store.exportCsv()),
        ),
        ListTile(
          leading: const Icon(Icons.download_outlined),
          title: const Text('Import JSON backup'),
          onTap: () async {
            final picked = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['json']);
            if (picked == null) return;
            try {
              final n = await store.importJson(utf8.decode(await picked.readAsBytes()));
              toast('Imported $n sessions.');
            } catch (_) {
              toast('That file couldn\'t be read.');
            }
          },
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Text('There\'s no iCloud sync with a free Apple ID, so export now and then.',
              style: TextStyle(color: T.muted, fontSize: 13)),
        ),
        if (ios) ...[
          const Padding(padding: EdgeInsets.fromLTRB(16, 16, 16, 4), child: Text('WIDGET STYLE', style: T.caption)),
          const ListTile(
            title: Text('Long-press the widget, tap Edit Widget, and pick Thermal or Dot Matrix.'),
          ),
        ],
        const Divider(height: 32),
        ListTile(
          leading: const Icon(Icons.restart_alt, color: Colors.redAccent),
          title: const Text('Reset program to default', style: TextStyle(color: Colors.redAccent)),
          subtitle: const Text('Your logged sets are kept.'),
          onTap: () async {
            final ok = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Reset the program?'),
                content: const Text('Exercises and starting weights go back to the default. Logged sets are kept.'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                  FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Reset')),
                ],
              ),
            );
            if (ok == true) await store.change((d) => d.program = defaultProgram());
          },
        ),
      ]),
    );
  }
}
