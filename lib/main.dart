// lib/main.dart
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MarkUpApp());
}

class MarkUpApp extends StatelessWidget {
  const MarkUpApp({super.key});

  static const Color seaGreen = Color(0xFF2E8B57);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'markUp-ToDo',
      theme: ThemeData.light().copyWith(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: seaGreen),
        scaffoldBackgroundColor: seaGreen,
        appBarTheme: const AppBarTheme(
          backgroundColor: seaGreen,
          foregroundColor: Colors.white,
          elevation: 0.5,
          centerTitle: true,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            foregroundColor: Colors.white,
            backgroundColor: Colors.indigo,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        ),
      ),
      home: const DateChooserPage(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class DateChooserPage extends StatefulWidget {
  const DateChooserPage({super.key});

  @override
  State<DateChooserPage> createState() => _DateChooserPageState();
}

class _DateChooserPageState extends State<DateChooserPage> {
  DateTime? _selected;

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _selected ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 5),
      builder: (context, child) {
        // make the date picker use a light theme so it's readable on sea-green
        return Theme(data: ThemeData.light(), child: child!);
      },
    );
    if (d != null) {
      setState(() => _selected = d);
      // navigate to tasks page for that date
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => TaskListPage(selectedDate: DateTime(d.year, d.month, d.day)),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSmall = MediaQuery.of(context).size.width < 600;

    return Scaffold(
      appBar: AppBar(
        title: const Text('markUp-ToDo'), // only app name at top
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: isSmall ? MediaQuery.of(context).size.width : 700),
          child: Padding(
            padding: EdgeInsets.all(isSmall ? 16 : 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // **Choose a date** text (bolder)
                Text(
                  'Choose a date to add tasks for that day',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: isSmall ? 18 : 20,
                    fontWeight: FontWeight.w600,
                    color: Colors.white, // stands out on sea green
                  ),
                ),
                const SizedBox(height: 24),
                Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
                    child: Column(
                      children: [
                        ElevatedButton.icon(
                          onPressed: _pickDate,
                          icon: const Icon(Icons.calendar_today),
                          label: const Text('Pick a date'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.indigo,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (_selected != null)
                          Text(
                            'Selected: ${_selected!.toLocal().toIso8601String().split("T").first}',
                            style: const TextStyle(fontSize: 16),
                          ),
                        const SizedBox(height: 8),
                        const Text(
                          'You will be redirected to a page with that date at the top where you can add tasks with time.',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Simple Task model
class Task {
  final String id;
  final String title;
  final String? time; // stored as HH:MM or formatted
  final bool done;

  Task({required this.id, required this.title, this.time, this.done = false});

  factory Task.fromMap(Map<String, dynamic> m) => Task(
        id: m['id'] as String,
        title: m['title'] as String,
        time: m['time'] as String?,
        done: m['done'] as bool? ?? false,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'time': time,
        'done': done,
      };

  Task copyWith({String? title, String? time, bool? done}) {
    return Task(id: id, title: title ?? this.title, time: time ?? this.time, done: done ?? this.done);
  }
}

/// Local storage helper (shared_preferences)
class Storage {
  static const _key = 'markup_tasks_by_date';

  /// Stored structure: Map<String(dateKey) -> List<Map(task)>>
  static Future<Map<String, List<Task>>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return {};
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return decoded.map((k, v) {
      final list = (v as List<dynamic>).map((e) => Task.fromMap(Map<String, dynamic>.from(e))).toList();
      return MapEntry(k, list);
    });
  }

  static Future<void> saveAll(Map<String, List<Task>> data) async {
    final prefs = await SharedPreferences.getInstance();
    final enc = data.map((k, v) => MapEntry(k, v.map((t) => t.toMap()).toList()));
    await prefs.setString(_key, jsonEncode(enc));
  }
}

/// Helper that creates a stable key for a date: "YYYY-MM-DD"
String dateKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Format date to "DD MMM YYYY", e.g. "18 Nov 2025"
String formatDatePretty(DateTime d) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];
  final day = d.day.toString().padLeft(2, '0');
  final mon = months[d.month - 1];
  final year = d.year.toString();
  return '$day $mon $year';
}

class TaskListPage extends StatefulWidget {
  final DateTime selectedDate;
  const TaskListPage({required this.selectedDate, super.key});

  @override
  State<TaskListPage> createState() => _TaskListPageState();
}

class _TaskListPageState extends State<TaskListPage> {
  final _titleCtrl = TextEditingController();
  TimeOfDay? _pickedTime;
  Map<String, List<Task>> _all = {};
  List<Task> _tasksForDate = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    _all = await Storage.loadAll();
    setState(() {
      _tasksForDate = List.from(_all[dateKey(widget.selectedDate)] ?? []);
    });
  }

  Future<void> _save() async {
    _all[dateKey(widget.selectedDate)] = _tasksForDate;
    await Storage.saveAll(_all);
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(context: context, initialTime: TimeOfDay.now());
    if (t != null) setState(() => _pickedTime = t);
  }

  void _addTask() {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) return;
    final timeStr = _pickedTime == null ? null : _pickedTime!.format(context);
    final task = Task(id: DateTime.now().microsecondsSinceEpoch.toString(), title: title, time: timeStr);
    setState(() {
      _tasksForDate.insert(0, task);
      _titleCtrl.clear();
      _pickedTime = null;
    });
    _save();
  }

  void _toggleDone(Task t) {
    setState(() {
      final idx = _tasksForDate.indexWhere((e) => e.id == t.id);
      if (idx >= 0) _tasksForDate[idx] = t.copyWith(done: !t.done);
    });
    _save();
  }

  void _edit(Task t) async {
    _titleCtrl.text = t.title;
    _pickedTime = null;
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Task'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: _titleCtrl, decoration: const InputDecoration(labelText: 'Title')),
            const SizedBox(height: 8),
            Row(
              children: [
                ElevatedButton.icon(
                  onPressed: () async {
                    final tt = await showTimePicker(context: ctx, initialTime: TimeOfDay.now());
                    if (tt != null) setState(() => _pickedTime = tt);
                  },
                  icon: const Icon(Icons.access_time),
                  label: const Text('Pick time'),
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(_pickedTime == null ? 'No time' : _pickedTime!.format(ctx))),
              ],
            )
          ],
        ),
        actions: [
          TextButton(
              onPressed: () {
                _titleCtrl.clear();
                _pickedTime = null;
                Navigator.of(ctx).pop();
              },
              child: const Text('Cancel')),
          ElevatedButton(
              onPressed: () {
                final idx = _tasksForDate.indexWhere((e) => e.id == t.id);
                if (idx >= 0) {
                  final newTime = _pickedTime == null ? t.time : _pickedTime!.format(ctx);
                  _tasksForDate[idx] = t.copyWith(title: _titleCtrl.text.trim(), time: newTime);
                  _save();
                }
                _titleCtrl.clear();
                _pickedTime = null;
                Navigator.of(ctx).pop();
              },
              child: const Text('Save')),
        ],
      ),
    );
  }

  void _delete(Task t) {
    setState(() {
      _tasksForDate.removeWhere((e) => e.id == t.id);
    });
    _save();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Use pretty formatted date as AppBar title (only date shown now)
    final dateLabelPretty = formatDatePretty(widget.selectedDate);
    final total = _tasksForDate.length;
    final done = _tasksForDate.where((t) => t.done).length;
    final isSmall = MediaQuery.of(context).size.width < 600;

    return Scaffold(
      appBar: AppBar(
        // show only the date (bigger + bold)
        title: Text(
          dateLabelPretty,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: isSmall ? MediaQuery.of(context).size.width : 760),
          child: Padding(
            padding: EdgeInsets.all(isSmall ? 12 : 20),
            child: Column(
              children: [
                // header
                Row(
                  children: [
                    Expanded(
                        child: Text(
                      'Tasks: $done / $total',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    )),
                    IconButton(
                      tooltip: 'Clear all for this date',
                      onPressed: _tasksForDate.isEmpty
                          ? null
                          : () {
                              showDialog(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                        title: const Text('Clear all tasks?'),
                                        content: const Text('This will remove all tasks for this date.'),
                                        actions: [
                                          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
                                          ElevatedButton(
                                              onPressed: () {
                                                setState(() {
                                                  _tasksForDate.clear();
                                                });
                                                _save();
                                                Navigator.of(ctx).pop();
                                              },
                                              child: const Text('Clear')),
                                        ],
                                      ));
                            },
                      icon: const Icon(Icons.delete_sweep),
                    )
                  ],
                ),
                const SizedBox(height: 8),
                // form: title + time + add (white card over sea green)
                Card(
                  color: Colors.white,
                  elevation: 4,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    child: Column(
                      children: [
                        TextField(
                          controller: _titleCtrl,
                          decoration: const InputDecoration(labelText: 'Task title'),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            ElevatedButton.icon(
                              onPressed: _pickTime,
                              icon: const Icon(Icons.access_time),
                              label: Text(_pickedTime == null ? 'Pick start/time' : _pickedTime!.format(context)),
                            ),
                            const SizedBox(width: 12),
                            ElevatedButton.icon(
                              onPressed: _addTask,
                              icon: const Icon(Icons.add),
                              label: const Text(
                                'Add task',
                                style: TextStyle(fontWeight: FontWeight.w600), // slightly bold
                              ),
                            ),
                          ],
                        )
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Divider(),
                // list
                Expanded(
                  child: _tasksForDate.isEmpty
                      ? const Center(child: Text('No tasks yet for this date. Add tasks above.'))
                      : Scrollbar(
                          child: ListView.separated(
                            itemCount: _tasksForDate.length,
                            separatorBuilder: (_, __) => const Divider(height: 1),
                            itemBuilder: (ctx, idx) {
                              final t = _tasksForDate[idx];
                              return Dismissible(
                                key: Key(t.id),
                                background: Container(
                                    color: Colors.redAccent,
                                    alignment: Alignment.centerRight,
                                    padding: const EdgeInsets.only(right: 16),
                                    child: const Icon(Icons.delete, color: Colors.white)),
                                direction: DismissDirection.endToStart,
                                onDismissed: (_) => _delete(t),
                                child: ListTile(
                                  leading: Checkbox(value: t.done, onChanged: (_) => _toggleDone(t)),
                                  title: Text(t.title, style: TextStyle(decoration: t.done ? TextDecoration.lineThrough : null)),
                                  subtitle: t.time == null ? null : Text('Time: ${t.time}'),
                                  trailing: IconButton(icon: const Icon(Icons.edit), onPressed: () => _edit(t)),
                                ),
                              );
                            },
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
