import 'package:material_ui/material_ui.dart';
import 'package:nakservis_core/nakservis_core.dart';

import '../app.dart';
import '../supplier_api.dart';
import 'job_screen.dart';

/// Completed and cancelled jobs, latest first.
class PastJobsScreen extends StatefulWidget {
  const PastJobsScreen({super.key});

  @override
  State<PastJobsScreen> createState() => _PastJobsScreenState();
}

class _PastJobsScreenState extends State<PastJobsScreen> {
  late Future<List<Booking>> _future = AppServices.of(context).supplier.jobs(past: true);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Past jobs'))),
      body: FutureBuilder<List<Booking>>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) {
            final e = snap.error;
            return LoadError(
              message: e is ApiException ? e.message : tr('Could not load your jobs.'),
              onRetry: () => setState(() => _future = AppServices.of(context).supplier.jobs(past: true)),
            );
          }
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final jobs = snap.data!;
          if (jobs.isEmpty) {
            return Center(
              child: Text(tr('No past jobs yet.'), style: TextStyle(color: NakColors.muted)),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: jobs.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final b = jobs[i];
              return Card(
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  title: Text(b.service?.name ?? b.reference, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(
                    [
                      formatDay(b.preferredDate),
                      if (b.payout != null)
                        '${formatRinggit(b.payout!.netSen)} ${b.payout!.isPaid ? tr('paid to you') : tr('to be paid')}'
                      else if (b.finalAmountSen != null)
                        formatRinggit(b.finalAmountSen!),
                      b.reference,
                    ].join(' · '),
                  ),
                  trailing: BookingStatusChip(b.status),
                  onTap: () =>
                      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => JobScreen(initial: b))),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
