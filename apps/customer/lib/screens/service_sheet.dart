import 'package:material_ui/material_ui.dart';
import 'package:nakservis_core/nakservis_core.dart';

/// A tappable service row that opens its details.
class ServiceTile extends StatelessWidget {
  const ServiceTile({super.key, required this.service, this.categoryName});

  final Service service;
  final String? categoryName;

  @override
  Widget build(BuildContext context) {
    final subtitle = service.description ?? categoryName ?? service.category?.name;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          title: Text(service.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          subtitle: subtitle == null
              ? null
              : Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(subtitle, style: const TextStyle(color: NakColors.muted, fontSize: 13)),
                ),
          trailing: const Icon(Icons.chevron_right, color: NakColors.muted),
          onTap: () => showServiceSheet(context, service, categoryName: categoryName),
        ),
      ),
    );
  }
}

/// Service details. Booking arrives in Sprint 2, so the button says so.
Future<void> showServiceSheet(BuildContext context, Service service, {String? categoryName}) {
  final category = categoryName ?? service.category?.name;
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: NakColors.surface,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (category != null)
              Text(category, style: const TextStyle(color: NakColors.primaryDark, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(
              service.name,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            if (service.description != null) ...[
              const SizedBox(height: 8),
              Text(service.description!, style: const TextStyle(color: NakColors.body, height: 1.45)),
            ],
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: NakColors.amberTint, borderRadius: BorderRadius.circular(12)),
              child: const Text(
                'Booking opens soon. You will be able to book this service, get a quotation from a verified '
                'supplier and pay securely in the app.',
                style: TextStyle(color: NakColors.amberText, fontSize: 13, height: 1.45),
              ),
            ),
            const SizedBox(height: 16),
            const FilledButton(onPressed: null, child: Text('Book this service — coming soon')),
          ],
        ),
      ),
    ),
  );
}
