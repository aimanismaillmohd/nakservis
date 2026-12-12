import 'package:material_ui/material_ui.dart';
import 'package:nakservis_core/nakservis_core.dart';

import '../app.dart';

/// Weekly working hours: zero or more time ranges per day.
class AvailabilityScreen extends StatefulWidget {
  const AvailabilityScreen({super.key});

  static const maxSlots = 42;

  @override
  State<AvailabilityScreen> createState() => _AvailabilityScreenState();
}

/// Monday first, as most Malaysian calendars show it. Values are API days (0 = Sunday).
const _weekOrder = [1, 2, 3, 4, 5, 6, 0];
const _dayNames = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];

/// One editable time range on a day.
class TimeRange {
  TimeRange(this.start, this.end);

  TimeOfDay start;
  TimeOfDay end;

  int get startMinutes => start.hour * 60 + start.minute;
  int get endMinutes => end.hour * 60 + end.minute;
}

String _hhmm(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

TimeOfDay _parse(String hhmm) {
  final parts = hhmm.split(':');
  return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
}

/// The problem with one day's ranges, or null. Ranges may touch (09:00–12:00, 12:00–15:00) but not overlap.
String? dayProblem(List<TimeRange> ranges) {
  for (final r in ranges) {
    if (r.endMinutes <= r.startMinutes) return tr('End time must be after start time.');
  }
  final sorted = [...ranges]..sort((a, b) => a.startMinutes.compareTo(b.startMinutes));
  for (var i = 1; i < sorted.length; i++) {
    if (sorted[i].startMinutes < sorted[i - 1].endMinutes) return tr('These hours overlap.');
  }
  return null;
}

class _AvailabilityScreenState extends State<AvailabilityScreen> {
  final Map<int, List<TimeRange>> _days = {for (final d in _weekOrder) d: <TimeRange>[]};
  late final List<AvailabilitySlot> _initial;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _initial = AppServices.of(context).profile.profile?.availability ?? const [];
    for (final s in _initial) {
      _days[s.dayOfWeek]?.add(TimeRange(_parse(s.startTime), _parse(s.endTime)));
    }
  }

  List<AvailabilitySlot> get _slots => [
    for (final d in _weekOrder)
      for (final r in [..._days[d]!]..sort((a, b) => a.startMinutes.compareTo(b.startMinutes)))
        AvailabilitySlot(dayOfWeek: d, startTime: _hhmm(r.start), endTime: _hhmm(r.end)),
  ];

  int get _slotCount => _days.values.fold(0, (n, l) => n + l.length);

  bool get _hasProblems => _days.values.any((l) => dayProblem(l) != null);

  bool get _changed {
    final now = _slots;
    final before = [..._initial]
      ..sort((a, b) {
        final byDay = _weekOrder.indexOf(a.dayOfWeek).compareTo(_weekOrder.indexOf(b.dayOfWeek));
        return byDay != 0 ? byDay : a.startTime.compareTo(b.startTime);
      });
    if (now.length != before.length) return true;
    for (var i = 0; i < now.length; i++) {
      if (now[i] != before[i]) return true;
    }
    return false;
  }

  void _add(int day) {
    if (_slotCount >= AvailabilityScreen.maxSlots) {
      setState(() => _error = tr('You can add up to {0} time ranges.', [AvailabilityScreen.maxSlots]));
      return;
    }
    final ranges = _days[day]!;
    // After the last range if there is one, else a normal working day.
    final range = ranges.isEmpty
        ? TimeRange(const TimeOfDay(hour: 9, minute: 0), const TimeOfDay(hour: 18, minute: 0))
        : TimeRange(
            ranges.last.end,
            TimeOfDay(hour: (ranges.last.end.hour + 2).clamp(0, 23), minute: ranges.last.end.minute),
          );
    setState(() {
      _error = null;
      ranges.add(range);
    });
  }

  void _copyMondayToWeekdays() {
    final monday = _days[1]!;
    final needed = monday.length * 4 + [0, 6].fold(0, (n, d) => n + _days[d]!.length);
    if (needed > AvailabilityScreen.maxSlots) {
      setState(() => _error = tr('That would be more than {0} time ranges.', [AvailabilityScreen.maxSlots]));
      return;
    }
    setState(() {
      _error = null;
      for (final d in [2, 3, 4, 5]) {
        _days[d] = [for (final r in monday) TimeRange(r.start, r.end)];
      }
    });
  }

  Future<void> _pick(TimeRange range, {required bool start}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: start ? range.start : range.end,
      helpText: start ? tr('Start time') : tr('End time'),
      initialEntryMode: TimePickerEntryMode.input,
    );
    if (picked == null) return;
    setState(() {
      _error = null;
      if (start) {
        range.start = picked;
      } else {
        range.end = picked;
      }
    });
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    final services = AppServices.of(context);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await services.supplier.updateAvailability(_slots);
      await services.profile.load();
      messenger
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(tr('Working hours saved'))));
      navigator.pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.errors.isEmpty ? e.message : e.errors.values.first.first);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final monday = _days[1]!;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Weekly working hours'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Text(
            tr('Customers can book you in these hours. Leave a day empty if you do not work that day.'),
            style: TextStyle(color: NakColors.muted, fontSize: 14, height: 1.45),
          ),
          if (monday.isNotEmpty && dayProblem(monday) == null) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                icon: const Icon(Icons.content_copy, size: 18),
                label: Text(tr("Copy Monday's hours to Tue–Fri")),
                onPressed: _copyMondayToWeekdays,
              ),
            ),
          ],
          const SizedBox(height: 8),
          for (final d in _weekOrder)
            _DayCard(
              day: d,
              ranges: _days[d]!,
              onAdd: () => _add(d),
              onRemove: (r) => setState(() => _days[d]!.remove(r)),
              onPick: _pick,
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: const BoxDecoration(
            color: NakColors.surface,
            border: Border(top: BorderSide(color: NakColors.border)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_error != null) ...[ErrorNotice(_error!), const SizedBox(height: 10)],
              PrimaryButton(
                label: _hasProblems ? tr('Fix the hours marked in red') : tr('Save hours'),
                loading: _saving,
                onPressed: (_changed && !_hasProblems) ? _save : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard({
    required this.day,
    required this.ranges,
    required this.onAdd,
    required this.onRemove,
    required this.onPick,
  });

  final int day;
  final List<TimeRange> ranges;
  final VoidCallback onAdd;
  final void Function(TimeRange) onRemove;
  final Future<void> Function(TimeRange, {required bool start}) onPick;

  @override
  Widget build(BuildContext context) {
    final problem = dayProblem(ranges);
    final name = tr(_dayNames[day]);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  ),
                  if (ranges.isEmpty) Text(tr('Not working'), style: TextStyle(color: NakColors.muted, fontSize: 13)),
                  IconButton(
                    tooltip: tr('Add hours on {0}', [name]),
                    icon: const Icon(Icons.add_circle_outline, color: NakColors.primary),
                    onPressed: onAdd,
                  ),
                ],
              ),
              for (final r in ranges)
                Row(
                  children: [
                    _TimeButton(
                      label: tr('Start time on {0}', [name]),
                      time: r.start,
                      onPressed: () => onPick(r, start: true),
                    ),
                    Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Text(tr('to'))),
                    _TimeButton(
                      label: tr('End time on {0}', [name]),
                      time: r.end,
                      onPressed: () => onPick(r, start: false),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: tr('Remove {0} to {1} on {2}', [_hhmm(r.start), _hhmm(r.end), name]),
                      icon: const Icon(Icons.delete_outline, color: NakColors.muted),
                      onPressed: () => onRemove(r),
                    ),
                  ],
                ),
              if (problem != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 4),
                  child: Text(problem, style: const TextStyle(color: NakColors.error, fontSize: 12)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TimeButton extends StatelessWidget {
  const _TimeButton({required this.label, required this.time, required this.onPressed});

  final String label;
  final TimeOfDay time;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(88, 44),
          padding: const EdgeInsets.symmetric(horizontal: 12),
        ),
        onPressed: onPressed,
        child: Text(_hhmm(time), style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()])),
      ),
    );
  }
}
