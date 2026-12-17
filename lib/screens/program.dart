import 'package:material_ui/material_ui.dart';

import '../main.dart';
import '../model.dart';
import '../theme.dart';

class ProgramScreen extends StatelessWidget {
  const ProgramScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Program')),
      body: ListView(children: [
        for (final day in store.data.program)
          ListTile(
            title: Text(day.longName, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text('${day.title} · ${day.exercises.length} exercises · ${day.totalSets} sets'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DayEditor(weekday: day.weekday))),
          ),
      ]),
    );
  }
}

class DayEditor extends StatelessWidget {
  const DayEditor({super.key, required this.weekday});
  final int weekday;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final di = store.data.program.indexWhere((d) => d.weekday == weekday);
    if (di < 0) return const Scaffold();
    final day = store.data.program[di];
    return Scaffold(
      appBar: AppBar(title: Text(day.longName)),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: T.lime,
        foregroundColor: T.bg,
        icon: const Icon(Icons.add),
        label: const Text('Add exercise'),
        onPressed: () async {
          final ex = Exercise(
            id: newId(),
            name: 'New exercise',
            section: day.exercises.isEmpty ? 'Main' : day.exercises.last.section,
            sets: 3,
            repLow: 8,
            repHigh: 12,
            restSeconds: 90,
            load: LoadKind.weight,
          );
          final edited = await editExercise(context, ex);
          if (edited != null) await store.change((d) => d.program[di].exercises.add(edited));
        },
      ),
      body: ReorderableListView.builder(
        padding: const EdgeInsets.only(bottom: 96),
        itemCount: day.exercises.length,
        onReorderItem: (from, to) => store.change((d) {
          final list = d.program[di].exercises;
          list.insert(to, list.removeAt(from));
        }),
        itemBuilder: (context, i) {
          final ex = day.exercises[i];
          return Dismissible(
            key: ValueKey('${ex.id}-$i'),
            direction: DismissDirection.endToStart,
            background: Container(
                color: Colors.red.shade900,
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 20),
                child: const Icon(Icons.delete)),
            onDismissed: (_) => store.change((d) => d.program[di].exercises.removeAt(i)),
            child: ListTile(
              title: Text(ex.name),
              subtitle: Text(
                  '${ex.section} · ${ex.sets} × ${ex.repText} · ${ex.startKg == null ? 'no weight yet' : '${fmtKg(ex.startKg)} ${ex.load.label}'}'),
              onTap: () async {
                final edited = await editExercise(context, ex.copy());
                if (edited != null) {
                  await store.change((d) {
                    final j = d.program[di].exercises.indexWhere((e) => e.id == edited.id);
                    if (j >= 0) d.program[di].exercises[j] = edited;
                  });
                }
              },
            ),
          );
        },
      ),
    );
  }
}

Future<Exercise?> editExercise(BuildContext context, Exercise ex) =>
    Navigator.push<Exercise>(context, MaterialPageRoute(builder: (_) => ExerciseEditor(exercise: ex)));

class ExerciseEditor extends StatefulWidget {
  const ExerciseEditor({super.key, required this.exercise});
  final Exercise exercise;

  @override
  State<ExerciseEditor> createState() => _ExerciseEditorState();
}

class _ExerciseEditorState extends State<ExerciseEditor> {
  late final Exercise e = widget.exercise;
  late final name = TextEditingController(text: e.name);
  late final section = TextEditingController(text: e.section);
  late final kg = TextEditingController(text: e.startKg == null ? '' : fmtKg(e.startKg));
  late bool failure = e.repHigh == null;

  Widget stepper(String label, int value, int min, int max, ValueChanged<int> set, {int step = 1}) => Row(children: [
        Expanded(child: Text(label)),
        IconButton(onPressed: value - step >= min ? () => setState(() => set(value - step)) : null, icon: const Icon(Icons.remove)),
        SizedBox(width: 48, child: Center(child: Text('$value', style: T.number(20)))),
        IconButton(onPressed: value + step <= max ? () => setState(() => set(value + step)) : null, icon: const Icon(Icons.add)),
      ]);

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(e.name), actions: [
          TextButton(
            onPressed: () {
              e.name = name.text.trim().isEmpty ? e.name : name.text.trim();
              e.section = section.text.trim().isEmpty ? e.section : section.text.trim();
              e.repHigh = failure ? null : (e.repHigh ?? e.repLow);
              if (e.repHigh != null && e.repHigh! < e.repLow) e.repHigh = e.repLow;
              e.startKg = e.load == LoadKind.bodyweight ? null : parseKg(kg.text);
              Navigator.pop(context, e);
            },
            child: const Text('Save'),
          ),
        ]),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          TextField(controller: name, decoration: const InputDecoration(labelText: 'Name')),
          TextField(controller: section, decoration: const InputDecoration(labelText: 'Section')),
          const SizedBox(height: 16),
          stepper('Sets', e.sets, 1, 10, (v) => e.sets = v),
          SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('To failure'), value: failure, onChanged: (v) => setState(() => failure = v)),
          stepper(failure ? 'Default reps' : 'Reps from', e.repLow, 1, 50, (v) => e.repLow = v),
          if (!failure) stepper('Reps to', e.repHigh ?? e.repLow, 1, 50, (v) => e.repHigh = v),
          stepper('Rest (s)', e.restSeconds, 0, 600, (v) => e.restSeconds = v, step: 15),
          const SizedBox(height: 16),
          DropdownButtonFormField<LoadKind>(
            initialValue: e.load,
            decoration: const InputDecoration(labelText: 'Weight counted as'),
            items: [for (final k in LoadKind.values) DropdownMenuItem(value: k, child: Text(k.label))],
            onChanged: (v) => setState(() => e.load = v ?? e.load),
          ),
          if (e.load != LoadKind.bodyweight)
            TextField(
              controller: kg,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Starting weight (kg)'),
            ),
        ]),
      );
}
