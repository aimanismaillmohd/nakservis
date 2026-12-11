import 'package:material_ui/material_ui.dart';
import 'package:nakservis_core/nakservis_core.dart';

import '../app.dart';
import '../supplier_api.dart';

/// Tick the areas this supplier takes jobs in. Bookings are matched on these.
class AreasScreen extends StatefulWidget {
  const AreasScreen({super.key});

  @override
  State<AreasScreen> createState() => _AreasScreenState();
}

class _AreasScreenState extends State<AreasScreen> {
  late Future<List<Area>> _future;
  late final Set<String> _saved;
  final Set<String> _selected = {};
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
        ..showSnackBar(const SnackBar(content: Text('Areas saved')));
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
      appBar: AppBar(title: const Text('Areas you cover')),
      body: FutureBuilder<List<Area>>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) {
            final e = snap.error;
            return LoadError(
              message: e is ApiException ? e.message : 'Could not load areas.',
              onRetry: () => setState(() => _future = _load()),
            );
          }
          if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              const Text(
                "You'll be offered bookings in these areas, on days you have working hours.",
                style: TextStyle(color: NakColors.muted, fontSize: 14, height: 1.45),
              ),
              const SizedBox(height: 12),
              for (final (state, areas) in groupAreasByState(snap.data!))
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
                          onAll: (on) => _toggleState(areas, on),
                        ),
                        const Divider(),
                        for (final a in areas)
                          CheckboxListTile(
                            value: _selected.contains(a.id),
                            onChanged: (v) =>
                                setState(() => (v ?? false) ? _selected.add(a.id) : _selected.remove(a.id)),
                            title: Text(a.name),
                            controlAffinity: ListTileControlAffinity.leading,
                          ),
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
                    ? 'Choose at least one'
                    : 'Save ${_selected.length} area${_selected.length == 1 ? '' : 's'}',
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
  const _StateHeader({required this.state, required this.count, required this.total, required this.onAll});

  final String state;
  final int count;
  final int total;
  final void Function(bool on) onAll;

  @override
  Widget build(BuildContext context) {
    final all = count == total;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(state, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                Text('$count of $total selected', style: const TextStyle(color: NakColors.muted, fontSize: 13)),
              ],
            ),
          ),
          TextButton(
            onPressed: () => onAll(!all),
            child: Text(all ? 'Clear' : 'Select all', semanticsLabel: all ? 'Clear $state' : 'Select all in $state'),
          ),
        ],
      ),
    );
  }
}
