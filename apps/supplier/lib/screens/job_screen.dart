import 'package:material_ui/material_ui.dart';
import 'package:nakservis_core/nakservis_core.dart';

import '../app.dart';
import '../supplier_api.dart';

/// An accepted booking: where, when and who.
class JobScreen extends StatefulWidget {
  const JobScreen({super.key, required this.initial, this.justAccepted = false});

  final Booking initial;
  final bool justAccepted;

  @override
  State<JobScreen> createState() => _JobScreenState();
}

class _JobScreenState extends State<JobScreen> {
  late Booking _job = widget.initial;
  String? _error;

  Future<void> _refresh() async {
    try {
      final job = await AppServices.of(context).supplier.job(_job.id);
      if (mounted) setState(() => _job = job);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = _job;
    final cancelled = b.status == BookingStatus.cancelled;

    return Scaffold(
      appBar: AppBar(title: Text(b.reference)),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (widget.justAccepted && !cancelled)
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: NakColors.primaryTint, borderRadius: BorderRadius.circular(12)),
                child: const Text(
                  'Booking accepted. The customer can now see your business name, phone number and visit time.',
                  style: TextStyle(color: NakColors.primaryDark, height: 1.45),
                ),
              ),
            if (cancelled)
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: NakColors.errorTint, borderRadius: BorderRadius.circular(12)),
                child: Text(
                  'This booking was cancelled${b.cancelledBy == 'admin' ? ' by NAKservis' : ' by the customer'}. '
                  'Please do not visit.',
                  style: const TextStyle(color: Color(0xFF912018), height: 1.45),
                ),
              ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            b.service?.name ?? 'Service',
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                          ),
                        ),
                        BookingStatusChip(b.status),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _Row(
                      'When',
                      [formatDay(b.preferredDate), if (b.visitTime != null) formatTime(b.visitTime!)].join(', '),
                    ),
                    if (b.address != null && !cancelled) _Row('Address', b.address!),
                    if (b.area != null) _Row('Area', b.area!.label),
                    if (b.notes != null) _Row('Customer note', b.notes!),
                  ],
                ),
              ),
            ),
            if (b.customer != null) ...[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Customer', style: TextStyle(color: NakColors.muted, fontSize: 13)),
                      const SizedBox(height: 4),
                      Text(b.customer!.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      if (b.customer!.phone != null) PhoneLink(b.customer!.phone!),
                    ],
                  ),
                ),
              ),
            ],
            if (_error != null) ...[const SizedBox(height: 12), ErrorNotice(_error!)],
            if (!cancelled) ...[
              const SizedBox(height: 14),
              const Text(
                'Quotations and job progress updates come in a later version of the app.',
                style: TextStyle(color: NakColors.muted, fontSize: 12, height: 1.5),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: const TextStyle(color: NakColors.muted, fontSize: 13)),
          ),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 14, height: 1.4))),
        ],
      ),
    );
  }
}
