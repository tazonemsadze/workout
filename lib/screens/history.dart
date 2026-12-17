import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../main.dart';
import '../model.dart';
import '../theme.dart';

String _prettyDay(String key) {
  final d = dayFromKey(key);
  if (d == null) return key;
  const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${d.day} ${m[d.month - 1]} ${d.year}';
}

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final sessions = store.data.sessions.where((s) => s.logs.isNotEmpty).toList()..sort((a, b) => b.day.compareTo(a.day));
    final names = <String, String>{};
    for (final s in sessions) {
      for (final l in s.logs) {
        names.putIfAbsent(l.exerciseID, () => l.exerciseName);
      }
    }
    final exercises = names.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
    return Scaffold(
      appBar: AppBar(title: const Text('History')),
      body: sessions.isEmpty
          ? const Center(child: Text('Your logged workouts will show here.', style: TextStyle(color: T.muted)))
          : ListView(children: [
              const Padding(padding: EdgeInsets.fromLTRB(16, 8, 16, 4), child: Text('PROGRESS BY EXERCISE', style: T.caption)),
              for (final e in exercises)
                ListTile(
                  title: Text(e.value),
                  trailing: const Icon(Icons.show_chart, color: T.lime),
                  onTap: () => Navigator.push(
                      context, MaterialPageRoute(builder: (_) => ExerciseChart(exerciseID: e.key, name: e.value))),
                ),
              const Padding(padding: EdgeInsets.fromLTRB(16, 16, 16, 4), child: Text('SESSIONS', style: T.caption)),
              for (final s in sessions)
                ListTile(
                  title: Text(_prettyDay(s.day), style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text('${s.title} · ${s.logs.length} sets · ${s.volume.round()} kg'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SessionDetail(session: s))),
                ),
            ]),
    );
  }
}

class SessionDetail extends StatelessWidget {
  const SessionDetail({super.key, required this.session});
  final Session session;

  @override
  Widget build(BuildContext context) {
    final ids = <String>[];
    for (final l in session.logs) {
      if (!ids.contains(l.exerciseID)) ids.add(l.exerciseID);
    }
    return Scaffold(
      appBar: AppBar(title: Text(_prettyDay(session.day))),
      body: ListView(children: [
        for (final id in ids) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text(session.logs.firstWhere((l) => l.exerciseID == id).exerciseName.toUpperCase(), style: T.caption),
          ),
          for (final l in session.logs.where((l) => l.exerciseID == id))
            ListTile(
              dense: true,
              title: Text('Set ${l.setIndex + 1}'),
              trailing: Text('${l.reps} reps${l.kg != null ? ' × ${fmtKg(l.kg)} kg' : ''}', style: T.number(16)),
            ),
        ],
      ]),
    );
  }
}

class _Point {
  _Point(this.day, this.value, this.reps, this.kg);
  final String day;
  final double value;
  final int reps;
  final double? kg;
}

class ExerciseChart extends StatelessWidget {
  const ExerciseChart({super.key, required this.exerciseID, required this.name});
  final String exerciseID;
  final String name;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final raw = <(String, SetLog)>[];
    for (final s in store.data.sessions) {
      final logs = s.logs.where((l) => l.exerciseID == exerciseID).toList();
      if (logs.isEmpty) continue;
      logs.sort((a, b) {
        final c = (a.kg ?? 0).compareTo(b.kg ?? 0);
        return c != 0 ? c : a.reps.compareTo(b.reps);
      });
      raw.add((s.day, logs.last));
    }
    raw.sort((a, b) => a.$1.compareTo(b.$1));
    final usesKg = raw.any((r) => (r.$2.kg ?? 0) > 0);
    final points = [
      for (final r in raw) _Point(r.$1, usesKg ? (r.$2.kg ?? 0) : r.$2.reps.toDouble(), r.$2.reps, r.$2.kg),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(name)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(usesKg ? 'TOP SET WEIGHT (KG)' : 'TOP SET REPS', style: T.caption),
        const SizedBox(height: 12),
        Glass(child: SizedBox(height: 200, child: CustomPaint(painter: _LinePainter(points), size: Size.infinite))),
        const SizedBox(height: 16),
        for (final p in points.reversed)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(_prettyDay(p.day)),
            trailing: Text(usesKg ? '${p.reps} × ${fmtKg(p.kg)} kg' : '${p.reps} reps', style: T.number(16)),
          ),
      ]),
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.points);
  final List<_Point> points;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final values = points.map((p) => p.value);
    var lo = values.reduce(math.min), hi = values.reduce(math.max);
    if (hi - lo < 1) {
      lo -= 1;
      hi += 1;
    }
    Offset at(int i) => Offset(
          points.length == 1 ? size.width / 2 : size.width * i / (points.length - 1),
          size.height - (points[i].value - lo) / (hi - lo) * size.height,
        );
    final grid = Paint()..color = T.faint;
    for (var g = 0; g <= 3; g++) {
      final y = size.height * g / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    final path = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < points.length; i++) {
      path.lineTo(at(i).dx, at(i).dy);
    }
    canvas.drawPath(
        path,
        Paint()
          ..color = T.lime.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
    canvas.drawPath(
        path,
        Paint()
          ..color = T.lime
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
    for (var i = 0; i < points.length; i++) {
      canvas.drawCircle(at(i), 3.5, Paint()..color = T.lime);
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) => old.points != points;
}
