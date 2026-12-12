import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:nakservis_core/nakservis_core.dart';

import '../app.dart';
import 'service_sheet.dart';

/// All services, with search by name.
class ServicesScreen extends StatefulWidget {
  const ServicesScreen({super.key, this.initialQuery});

  final String? initialQuery;

  @override
  State<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends State<ServicesScreen> {
  late final TextEditingController _query = TextEditingController(text: widget.initialQuery ?? '');
  late Future<List<Service>> _future;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  Future<List<Service>> _load() => AppServices.of(context).catalogue.services(query: _query.text);

  void _reload() => setState(() => _future = _load());

  void _onChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _reload);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Services'))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: TextField(
              controller: _query,
              autofocus: widget.initialQuery == null,
              textInputAction: TextInputAction.search,
              onChanged: _onChanged,
              onSubmitted: (_) => _reload(),
              maxLength: 100,
              decoration: InputDecoration(
                hintText: tr('Search services'),
                counterText: '',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: ListenableBuilder(
                  listenable: _query,
                  builder: (context, _) => _query.text.isEmpty
                      ? const SizedBox.shrink()
                      : IconButton(
                          tooltip: tr('Clear search'),
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            _query.clear();
                            _reload();
                          },
                        ),
                ),
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Service>>(
              future: _future,
              builder: (context, snap) {
                if (snap.hasError) {
                  final e = snap.error;
                  return LoadError(message: e is ApiException ? e.message : tr('Could not load services.'), onRetry: _reload);
                }
                if (snap.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                final services = snap.data ?? const <Service>[];
                if (services.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      _query.text.trim().isEmpty
                          ? tr('No services are available yet.')
                          : tr('No services match "{0}". Try another word.', [_query.text.trim()]),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: NakColors.body),
                    ),
                  );
                }
                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  children: [for (final s in services) ServiceTile(service: s, categoryName: s.category?.name)],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
