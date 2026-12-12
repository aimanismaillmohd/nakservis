import 'package:material_ui/material_ui.dart';
import 'package:nakservis_core/nakservis_core.dart';

import '../app.dart';
import '../supplier_api.dart';
import 'job_screen.dart';

const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// What NAKservis! has paid you and still owes you, and each job's payout.
class EarningsScreen extends StatefulWidget {
  const EarningsScreen({super.key});

  @override
  State<EarningsScreen> createState() => _EarningsScreenState();
}

class _EarningsScreenState extends State<EarningsScreen> {
  Earnings? _earnings;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final e = await AppServices.of(context).supplier.earnings();
      if (!mounted) return;
      setState(() {
        _earnings = e;
        _error = null;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _openJob(EarningsPayout p) async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final job = await AppServices.of(context).supplier.job(p.bookingId);
      await navigator.push(MaterialPageRoute<void>(builder: (_) => JobScreen(initial: job)));
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = _earnings;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Earnings'))),
      body: e == null
          ? (_error != null
                ? LoadError(message: _error!, onRetry: _load)
                : const Center(child: CircularProgressIndicator()))
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _Stat(label: tr('Paid to your bank'), value: formatRinggit(e.paidSen), strong: true),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _Stat(label: tr('To be paid'), value: formatRinggit(e.dueSen)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _Stat(
                    label: tr('{0} so far', [_monthName(e.month)]),
                    value: formatRinggit(e.thisMonth.earnedSen),
                    detail:
                        '${e.thisMonth.jobs == 1 ? tr('1 job') : tr('{0} jobs', [e.thisMonth.jobs])}'
                        '${e.thisMonth.jobs == 0 ? '' : tr(' · customers paid {0}', [formatRinggit(e.thisMonth.customersPaidSen)])}',
                  ),
                  const SizedBox(height: 8),
                  Text(
                    tr(
                      'You receive {0}% of what each customer pays; {1}% is NAKservis! commission. Payouts reach your bank within 3 working days of the job being done.',
                      [e.payoutPercent.toStringAsFixed(0), (100 - e.payoutPercent).toStringAsFixed(0)],
                    ),
                    style: const TextStyle(color: NakColors.muted, fontSize: 13, height: 1.45),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    tr('Payouts ({0})', [e.totals.jobs]),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  if (e.payouts.isEmpty)
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        tr('No payouts yet. When you mark a paid job as done, its payout appears here.'),
                        style: TextStyle(color: NakColors.muted),
                      ),
                    )
                  else
                    for (final p in e.payouts) _PayoutTile(item: p, onTap: () => _openJob(p)),
                ],
              ),
            ),
    );
  }

  static String _monthName(String ym) {
    final m = int.tryParse(ym.split('-').last) ?? 0;
    return (m >= 1 && m <= 12) ? tr(_months[m - 1]) : ym;
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, this.detail, this.strong = false});

  final String label;
  final String value;
  final String? detail;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: strong ? NakColors.primaryTint : NakColors.surface,
        border: Border.all(color: strong ? NakColors.primaryTint : NakColors.border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: NakColors.body, fontSize: 13)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          if (detail != null) ...[
            const SizedBox(height: 2),
            Text(detail!, style: const TextStyle(color: NakColors.muted, fontSize: 12)),
          ],
        ],
      ),
    );
  }
}

class _PayoutTile extends StatelessWidget {
  const _PayoutTile({required this.item, required this.onTap});

  final EarningsPayout item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = item.payout;
    final status = p.isPaid
        ? tr('Paid{0}{1}', [
            p.paidAt == null ? '' : ' ${formatDay(toYmd(p.paidAt!))}',
            p.reference == null ? '' : tr(' · ref {0}', [p.reference]),
          ])
        : tr('Due by {0}', [p.dueBy == null ? '—' : formatDay(p.dueBy!)]);
    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: ListTile(
        onTap: onTap,
        title: Text(
          '${item.serviceName ?? tr('Job')} · ${item.bookingReference}',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          tr('Customer paid {0} · commission {1}\n{2}', [
            formatRinggit(p.grossSen),
            formatRinggit(p.commissionSen),
            status,
          ]),
          style: TextStyle(color: p.isPaid ? NakColors.body : NakColors.amberText, height: 1.4),
        ),
        isThreeLine: true,
        trailing: Text(formatRinggit(p.netSen), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
      ),
    );
  }
}
