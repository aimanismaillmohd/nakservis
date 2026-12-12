import 'package:material_ui/material_ui.dart';
import 'package:nakservis_core/nakservis_core.dart';

import '../app.dart';

/// Pick the services this supplier offers, grouped by category.
class ServicesOfferedScreen extends StatefulWidget {
  const ServicesOfferedScreen({super.key});

  static const maxServices = 50;

  @override
  State<ServicesOfferedScreen> createState() => _ServicesOfferedScreenState();
}

class _ServicesOfferedScreenState extends State<ServicesOfferedScreen> {
  late Future<List<(ServiceCategory, List<Service>)>> _future;
  final Set<String> _selected = {};
  Set<String> _saved = {};
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<(ServiceCategory, List<Service>)>> _load() async {
    final services = AppServices.of(context);
    final results = await Future.wait([services.catalogue.services(), services.supplier.services()]);
    final all = results[0];
    _saved = {for (final s in results[1]) s.id};
    // A service the admin has since deactivated is dropped on the next save.
    final activeIds = {for (final s in all) s.id};
    _selected
      ..clear()
      ..addAll(_saved.where(activeIds.contains));

    final groups = <String, (ServiceCategory, List<Service>)>{};
    for (final s in all) {
      final category = s.category ?? ServiceCategory(id: s.categoryId, name: tr('Other'), slug: 'other');
      groups.putIfAbsent(category.id, () => (category, <Service>[])).$2.add(s);
    }
    return groups.values.toList();
  }

  void _reload() => setState(() => _future = _load());

  bool get _changed => _selected.length != _saved.length || !_selected.containsAll(_saved);

  void _toggle(String id, bool on) {
    setState(() {
      _error = null;
      if (on) {
        if (_selected.length >= ServicesOfferedScreen.maxServices) {
          _error = tr('You can offer up to {0} services.', [ServicesOfferedScreen.maxServices]);
          return;
        }
        _selected.add(id);
      } else {
        _selected.remove(id);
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
      await services.supplier.updateServices(_selected);
      await services.profile.load();
      messenger
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(tr('Services saved'))));
      navigator.pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Services you offer'))),
      body: FutureBuilder<List<(ServiceCategory, List<Service>)>>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) {
            final e = snap.error;
            return LoadError(message: e is ApiException ? e.message : tr('Could not load services.'), onRetry: _reload);
          }
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final groups = snap.data!;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              Text(
                tr('Customers are matched with partners who offer the service they book.'),
                style: TextStyle(color: NakColors.muted, fontSize: 14, height: 1.45),
              ),
              const SizedBox(height: 12),
              for (final (category, items) in groups)
                _CategoryGroup(category: category, services: items, selected: _selected, onToggle: _toggle),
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
                    : tr('Save {0} service{1}', [_selected.length, _selected.length == 1 ? '' : 's']),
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

class _CategoryGroup extends StatelessWidget {
  const _CategoryGroup({
    required this.category,
    required this.services,
    required this.selected,
    required this.onToggle,
  });

  final ServiceCategory category;
  final List<Service> services;
  final Set<String> selected;
  final void Function(String id, bool on) onToggle;

  @override
  Widget build(BuildContext context) {
    final count = services.where((s) => selected.contains(s.id)).length;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
          initiallyExpanded: count > 0,
          shape: const Border(),
          title: Text(category.name, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(
            count == 0 ? '${services.length} services' : tr('{0} of {1} selected', [count, services.length]),
          ),
          children: [
            for (final s in services)
              CheckboxListTile(
                value: selected.contains(s.id),
                onChanged: (v) => onToggle(s.id, v ?? false),
                title: Text(s.name),
                controlAffinity: ListTileControlAffinity.leading,
              ),
          ],
        ),
      ),
    );
  }
}
