import 'package:material_ui/material_ui.dart';
import 'package:nakservis_core/nakservis_core.dart';

import '../app.dart';
import 'service_sheet.dart';

/// One category and its services.
class CategoryScreen extends StatefulWidget {
  const CategoryScreen({super.key, required this.category});

  /// From the category list; its services are loaded here.
  final ServiceCategory category;

  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  late Future<ServiceCategory> _future;

  @override
  void initState() {
    super.initState();
    _future = AppServices.of(context).catalogue.category(widget.category.slug);
  }

  void _reload() => setState(() => _future = AppServices.of(context).catalogue.category(widget.category.slug));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.category.name)),
      body: FutureBuilder<ServiceCategory>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) {
            final e = snap.error;
            final message = (e is ApiException && e.statusCode == 404)
                ? tr('This category is no longer available.')
                : (e is ApiException ? e.message : tr('Could not load services.'));
            return LoadError(message: message, onRetry: _reload);
          }
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());

          final category = snap.data!;
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                category.description ?? tr('Choose what you need.'),
                style: const TextStyle(color: NakColors.muted, fontSize: 14, height: 1.45),
              ),
              const SizedBox(height: 6),
              Text(
                tr("The final price comes from the supplier's quotation, which you approve before paying."),
                style: TextStyle(color: NakColors.muted, fontSize: 13, height: 1.45),
              ),
              const SizedBox(height: 16),
              if (category.services.isEmpty)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Text(tr('No services in this category yet.'), textAlign: TextAlign.center),
                ),
              for (final service in category.services)
                ServiceTile(service: service, categoryName: category.name),
            ],
          );
        },
      ),
    );
  }
}
