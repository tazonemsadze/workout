import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../logic.dart';
import '../main.dart';
import '../model.dart';
import '../theme.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final s = store.today;
    return ThermalBackground(
      progress: s.progress,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(s.plan?.longName ?? 'Today', style: const TextStyle(fontWeight: FontWeight.w600)),
          actions: [
            if (s.doneSets > 0)
              IconButton(
                tooltip: 'Undo last set',
                icon: const Icon(Icons.undo),
                onPressed: () => store.change((d) => d.undoLast()),
              ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            if (s.phase == PhaseKind.rest) _RestCard(s) else ...[
              _Hero(s),
              const SizedBox(height: 18),
              ..._exerciseList(context, s),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _exerciseList(BuildContext context, TodayState s) {
    final plan = s.plan!;
    final out = <Widget>[];
    for (var i = 0; i < plan.exercises.length; i++) {
      final ex = plan.exercises[i];
      if (i == 0 || plan.exercises[i - 1].section != ex.section) {
        out.add(Padding(
          padding: EdgeInsets.only(top: i == 0 ? 0 : 10, bottom: 8, left: 4),
          child: Text(ex.section.toUpperCase(), style: T.caption),
        ));
      }
      final logs = s.session?.logs.where((l) => l.exerciseID == ex.id).toList() ?? [];
      final current = s.pending?.exercise.id == ex.id;
      out.add(Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Glass(
          radius: 16,
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Text(ex.name,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: current ? FontWeight.w600 : FontWeight.w400,
                      color: logs.length >= ex.sets ? T.muted : T.fg,
                    )),
              ),
              Text('${logs.length}/${ex.sets} · ${ex.repText}', style: const TextStyle(fontSize: 12, color: T.muted)),
            ]),
            if (logs.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final l in logs)
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => _editSet(context, l),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                          color: T.lime.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(20)),
                      child: Text('${l.reps}${l.kg != null ? ' × ${fmtKg(l.kg)}' : ''}',
                          style: T.number(14, color: T.lime)),
                    ),
                  ),
              ]),
            ],
          ]),
        ),
      ));
    }
    return out;
  }

  Future<void> _editSet(BuildContext context, SetLog log) async {
    final store = StoreScope.of(context);
    var reps = log.reps;
    final kg = TextEditingController(text: log.kg == null ? '' : fmtKg(log.kg));
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF17171A),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${log.exerciseName} · set ${log.setIndex + 1}',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            Row(children: [
              const Text('Reps'),
              const Spacer(),
              IconButton.filledTonal(onPressed: () => set(() => reps = (reps - 1).clamp(0, 60)), icon: const Icon(Icons.remove)),
              SizedBox(width: 56, child: Center(child: Text('$reps', style: T.number(28)))),
              IconButton.filledTonal(onPressed: () => set(() => reps = (reps + 1).clamp(0, 60)), icon: const Icon(Icons.add)),
            ]),
            TextField(
              controller: kg,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'kg'),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
            ),
          ]),
        ),
      ),
    );
    if (ok == true) await store.change((d) => d.updateLog(log.id, reps, parseKg(kg.text)));
  }
}

class _Hero extends StatelessWidget {
  const _Hero(this.s);
  final TodayState s;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final plan = s.plan!;
    final p = s.pending;
    return Glass(
      padding: const EdgeInsets.all(18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(plan.title.toUpperCase(), style: T.caption),
        const SizedBox(height: 10),
        if (s.phase == PhaseKind.finished) ...[
          const Text('Workout done', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text('${s.doneSets} sets · ${s.session!.volume.round()} kg moved', style: const TextStyle(color: T.muted)),
        ] else if (s.phase == PhaseKind.before) ...[
          Text('${plan.exercises.length} exercises · ${plan.totalSets} sets',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: _BigButton(icon: Icons.play_arrow_rounded, label: 'Start workout', onTap: () => store.change((d) => d.startSession())),
          ),
        ] else if (p != null) ...[
          Text(p.exercise.name, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text('Set ${p.setIndex + 1} of ${p.exercise.sets} · ${p.exercise.repText} reps · rest ${restText(p.exercise.restSeconds)}',
              style: const TextStyle(color: T.muted)),
          const SizedBox(height: 14),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('${p.reps}', style: T.number(72)),
            const SizedBox(width: 8),
            const Padding(padding: EdgeInsets.only(bottom: 8), child: Text('reps', style: TextStyle(color: T.muted))),
            const Spacer(),
            if (p.exercise.load != LoadKind.bodyweight)
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => _editKg(context, p),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text(p.kg == null ? 'Set' : fmtKg(p.kg), style: T.number(34, color: p.kg == null ? T.lime : T.fg)),
                    const SizedBox(height: 2),
                    Text(p.exercise.load.label, style: const TextStyle(fontSize: 12, color: T.muted)),
                  ]),
                ),
              ),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            _Circle(icon: Icons.remove, onTap: () => store.change((d) => d.adjustReps(-1))),
            const SizedBox(width: 10),
            _Circle(icon: Icons.add, onTap: () => store.change((d) => d.adjustReps(1))),
            const SizedBox(width: 10),
            Expanded(
              child: _BigButton(
                icon: Icons.check_rounded,
                label: 'Done',
                onTap: () {
                  HapticFeedback.mediumImpact();
                  store.change((d) => d.logCurrent());
                },
              ),
            ),
          ]),
          const SizedBox(height: 14),
          GlowLine(progress: s.progress),
        ],
      ]),
    );
  }

  Future<void> _editKg(BuildContext context, Pending p) async {
    final store = StoreScope.of(context);
    final c = TextEditingController(text: p.kg == null ? '' : fmtKg(p.kg));
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(p.exercise.name),
        content: TextField(
          controller: c,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: p.exercise.load.label, helperText: 'Remembered for next time'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok == true) await store.change((d) => d.setCurrentKg(parseKg(c.text)));
  }
}

String restText(int seconds) {
  final m = seconds ~/ 60, s = seconds % 60;
  if (m == 0) return '${s}s';
  return s == 0 ? '${m}m' : '${m}m ${s}s';
}

class _BigButton extends StatelessWidget {
  const _BigButton({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 54,
        child: FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: T.lime, foregroundColor: T.bg, shape: const StadiumBorder()),
          onPressed: onTap,
          icon: Icon(icon),
          label: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        ),
      );
}

class _Circle extends StatelessWidget {
  const _Circle({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white.withValues(alpha: 0.1),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(width: 54, height: 54, child: Icon(icon, color: T.fg)),
        ),
      );
}

class _RestCard extends StatelessWidget {
  const _RestCard(this.s);
  final TodayState s;

  @override
  Widget build(BuildContext context) => Glass(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.nightlight_round, color: T.lime, size: 34),
          const SizedBox(height: 12),
          const Text('Rest day', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w600)),
          if (s.nextPlan != null) ...[
            const SizedBox(height: 4),
            Text('Next: ${s.nextPlan!.longName} · ${s.nextPlan!.title}', style: const TextStyle(color: T.muted)),
          ],
          const SizedBox(height: 20),
          const Text('LAST 14 DAYS', style: T.caption),
          const SizedBox(height: 10),
          StreakDots(streak: s.streak, dot: 14),
        ]),
      );
}
