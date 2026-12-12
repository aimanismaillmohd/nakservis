import 'package:material_ui/material_ui.dart';
import 'package:nakservis_core/nakservis_core.dart';

import '../app.dart';
import '../supplier_api.dart';

/// Tick the districts this supplier takes jobs in. Bookings are matched on these, once a district is open.
class AreasScreen extends StatefulWidget {
  const AreasScreen({super.key});

  @override
  State<AreasScreen> createState() => _AreasScreenState();
}

class _AreasScreenState extends State<AreasScreen> {
  late Future<List<Area>> _future;
  late final Set<String> _saved;
  final Set<String> _selected = {};

  /// States shown open. Starts with the states that hold a saved choice or an open district.
  final Set<String> _expanded = {};
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final services = AppServices.of(context);
    _saved = {for (final a in services.profile.profile?.areas ?? const <Area>[]) a.id};
    _future = _load();
  }

  Future<List<Area>> _load() => AppServices.of(context).catalogue.areas().then((all) {
    final active = {for (final a in all) a.id};
    _selected
      ..clear()
      ..addAll(_saved.where(active.contains));
    _expanded
      ..clear()
      ..addAll(all.where((a) => a.isOpen || _selected.contains(a.id)).map((a) => a.state));
    return all;
  });

  bool get _changed => _selected.length != _saved.length || !_selected.containsAll(_saved);

  void _toggleState(List<Area> areas, bool on) {
    setState(() {
      for (final a in areas) {
        on ? _selected.add(a.id) : _selected.remove(a.id);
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
      await services.supplier.updateAreas(_selected);
      await services.profile.load();
      messenger
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(tr('Areas saved'))));
      navigator.pop();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Areas you cover'))),
      body: FutureBuilder<List<Area>>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) {
            final e = snap.error;
            return LoadError(
              message: e is ApiException ? e.message : tr('Could not load areas.'),
              onRetry: () => setState(() => _future = _load()),
            );
          }
          if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              Text(
                tr(
                  'Tick the districts you work in. You\'ll be offered bookings in open districts, on days you have working hours. Districts marked "Coming soon" take no bookings yet, but you can choose them now.',
                ),
                style: TextStyle(color: NakColors.muted, fontSize: 14, height: 1.45),
              ),
              const SizedBox(height: 12),
              for (final (state, areas) in groupAreasOpenFirst(snap.data!))
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        _StateHeader(
                          state: state,
                          count: areas.where((a) => _selected.contains(a.id)).length,
                          total: areas.length,
                          openCount: areas.where((a) => a.isOpen).length,
                          expanded: _expanded.contains(state),
                          onToggle: () => setState(
                            () => _expanded.contains(state) ? _expanded.remove(state) : _expanded.add(state),
                          ),
                          onAll: (on) => _toggleState(areas, on),
                        ),
                        if (_expanded.contains(state)) ...[
                          const Divider(),
                          for (final a in areas)
                            CheckboxListTile(
                              value: _selected.contains(a.id),
                              onChanged: (v) =>
                                  setState(() => (v ?? false) ? _selected.add(a.id) : _selected.remove(a.id)),
                              title: Text(a.name),
                              secondary: a.isOpen ? null : const ComingSoonLabel(),
                              controlAffinity: ListTileControlAffinity.leading,
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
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
                label: _selected.isEmpty
                    ? tr('Choose at least one')
                    : tr('Save {0} area{1}', [_selected.length, _selected.length == 1 ? '' : 's']),
                loading: _saving,
                onPressed: (_changed && _selected.isNotEmpty) ? _save : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StateHeader extends StatelessWidget {
  const _StateHeader({
    required this.state,
    required this.count,
    required this.total,
    required this.openCount,
    required this.expanded,
    required this.onToggle,
    required this.onAll,
  });

  final String state;
  final int count;
  final int total;
  final int openCount;
  final bool expanded;
  final VoidCallback onToggle;
  final void Function(bool on) onAll;

  @override
  Widget build(BuildContext context) {
    final all = count == total;
    final open = openCount == 0 ? tr('coming soon') : '$openCount open';
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 8, 4),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              expanded: expanded,
              child: InkWell(
                onTap: onToggle,
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 6, 4, 6),
                  child: Row(
                    children: [
                      Icon(expanded ? Icons.expand_less : Icons.expand_more, color: NakColors.muted),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(state, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                            Text(
                              tr('{0} of {1} selected · {2}', [count, total, open]),
                              style: const TextStyle(color: NakColors.muted, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          TextButton(
            onPressed: () => onAll(!all),
            child: Text(
              all ? tr('Clear') : tr('Select all'),
              semanticsLabel: all ? tr('Clear {0}', [state]) : tr('Select all in {0}', [state]),
            ),
          ),
        ],
      ),
    );
  }
}
