import 'package:material_ui/material_ui.dart';
import 'package:nakservis_core/nakservis_core.dart';

import '../app.dart';
import 'availability_screen.dart';
import 'business_profile_screen.dart';
import 'services_offered_screen.dart';

/// Verification status, the set-up checklist and "Submit for verification".
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _submitting = false;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    final store = AppServices.of(context).profile;
    final fromSignIn = SessionScope.read(context).user?.supplierProfile;
    // The sign-in answer has no services or hours, so always load the full profile.
    if (fromSignIn != null && store.profile == null) store.set(fromSignIn);
    store.load();
  }

  Future<void> _open(Widget screen) async {
    setState(() => _submitError = null);
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  Future<void> _submit() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Submit for verification?'),
        content: const Text(
          'Our team will review your profile. While it is under review, your business name, '
          'type and SSM number cannot be changed.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Submit')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final services = AppServices.of(context);
    setState(() {
      _submitting = true;
      _submitError = null;
    });
    try {
      services.profile.set(await services.supplier.submit());
      // The submit answer has no services or hours; reload so the checklist stays right.
      await services.profile.load();
    } on ApiException catch (e) {
      if (!mounted) return;
      final missing = (e.body['missing'] as List?)?.map((m) => _fieldLabels['$m'] ?? '$m').toList();
      setState(() => _submitError = (missing == null || missing.isEmpty) ? e.message : '${e.message} Missing: ${missing.join(', ')}.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _signOut() async {
    final services = AppServices.of(context);
    await services.session.signOut();
    services.profile.clear();
  }

  @override
  Widget build(BuildContext context) {
    final services = AppServices.of(context);
    final user = SessionScope.of(context).user;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: NakColors.navy,
        foregroundColor: Colors.white,
        shape: const Border(),
        toolbarHeight: 68,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('NAKservis! Partner', style: TextStyle(fontSize: 12, color: Color(0xFFB9C7D2))),
            const SizedBox(height: 2),
            Text(
              user?.name?.isNotEmpty == true ? user!.name! : 'Your business',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white),
            ),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Menu',
            iconColor: Colors.white,
            onSelected: (v) => v == 'signout' ? _signOut() : null,
            itemBuilder: (_) => [
              if (user != null) PopupMenuItem(enabled: false, child: Text(formatMalaysianMobile(user.phone))),
              const PopupMenuItem(value: 'signout', child: Text('Sign out')),
            ],
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: services.profile,
        builder: (context, _) {
          final store = services.profile;
          final profile = store.profile;
          if (profile == null) {
            if (store.error != null) {
              final e = store.error;
              return LoadError(message: e is ApiException ? e.message : 'Could not load your profile.', onRetry: store.load);
            }
            return const Center(child: CircularProgressIndicator());
          }

          final status = profile.verificationStatus;
          final detailsDone = profile.missingDetails.isEmpty;
          final serviceCount = profile.services?.length ?? 0;
          final slotCount = profile.availability?.length ?? 0;
          final ready = detailsDone && serviceCount > 0;

          return RefreshIndicator(
            onRefresh: store.load,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
              children: [
                _StatusCard(profile: profile),
                const SizedBox(height: 20),
                Text(
                  status.canSubmit ? 'Set up your business' : 'Your business',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                _ChecklistTile(
                  icon: Icons.storefront_outlined,
                  title: 'Business details',
                  subtitle: detailsDone
                      ? (profile.businessName ?? '')
                      : 'Name, type, contact person and service area',
                  done: detailsDone,
                  onTap: () => _open(const BusinessProfileScreen()),
                ),
                _ChecklistTile(
                  icon: Icons.handyman_outlined,
                  title: 'Services you offer',
                  subtitle: serviceCount == 0
                      ? 'Choose at least one'
                      : '$serviceCount service${serviceCount == 1 ? '' : 's'} selected',
                  done: serviceCount > 0,
                  onTap: () => _open(const ServicesOfferedScreen()),
                ),
                _ChecklistTile(
                  icon: Icons.schedule_outlined,
                  title: 'Weekly working hours',
                  subtitle: slotCount == 0 ? 'Recommended: when customers can book you' : _hoursSummary(profile.availability!),
                  done: slotCount > 0,
                  optional: true,
                  onTap: () => _open(const AvailabilityScreen()),
                ),
                if (status.canSubmit) ...[
                  const SizedBox(height: 16),
                  if (_submitError != null) ...[ErrorNotice(_submitError!), const SizedBox(height: 12)],
                  PrimaryButton(
                    label: status == VerificationStatus.rejected ? 'Submit again' : 'Submit for verification',
                    loading: _submitting,
                    onPressed: ready ? _submit : null,
                  ),
                  if (!ready) ...[
                    const SizedBox(height: 8),
                    const Text(
                      'Complete your business details and choose at least one service to submit.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: NakColors.muted, fontSize: 13),
                    ),
                  ],
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

const _fieldLabels = {
  'business_name': 'business name',
  'business_type': 'business type',
  'ssm_number': 'SSM number',
  'contact_name': 'contact person',
  'service_area': 'service area',
  'services': 'services offered',
};

const dayShortNames = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

String _hoursSummary(List<AvailabilitySlot> slots) {
  final days = slots.map((s) => s.dayOfWeek).toSet();
  final ordered = [1, 2, 3, 4, 5, 6, 0].where(days.contains).map((d) => dayShortNames[d]);
  return ordered.join(', ');
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.profile});

  final SupplierProfile profile;

  @override
  Widget build(BuildContext context) {
    final (label, body, bg, fg, icon) = switch (profile.verificationStatus) {
      VerificationStatus.draft => (
          'Not yet submitted',
          'Complete the steps below, then submit your profile. Our team verifies every partner before they can take jobs.',
          NakColors.amberTint,
          NakColors.amberText,
          Icons.edit_note,
        ),
      VerificationStatus.pending => (
          'Under review',
          'Submitted${profile.submittedAt == null ? '' : ' on ${_date(profile.submittedAt!)}'}. '
              "We'll let you know once our team has reviewed your profile. You can still update your services and hours.",
          const Color(0xFFE8F0FB),
          const Color(0xFF1D4ED8),
          Icons.hourglass_top,
        ),
      VerificationStatus.approved => (
          'Verified partner',
          'Your profile is verified. Job invitations will appear here when booking opens.',
          NakColors.primaryTint,
          NakColors.primaryDark,
          Icons.verified,
        ),
      VerificationStatus.rejected => (
          'Not approved',
          '${profile.rejectionReason?.isNotEmpty == true ? 'Reason: ${profile.rejectionReason}\n\n' : ''}'
              'Update your details and submit again.',
          NakColors.errorTint,
          const Color(0xFF912018),
          Icons.error_outline,
        ),
      VerificationStatus.suspended => (
          'Suspended',
          'Your partner profile is suspended. Please contact NAKservis support.',
          NakColors.errorTint,
          const Color(0xFF912018),
          Icons.block,
        ),
    };

    return Semantics(
      container: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: fg),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: 16)),
                  const SizedBox(height: 4),
                  Text(body, style: TextStyle(color: fg, fontSize: 13, height: 1.45)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _date(DateTime d) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final local = d.toLocal();
    return '${local.day} ${months[local.month - 1]} ${local.year}';
  }
}

class _ChecklistTile extends StatelessWidget {
  const _ChecklistTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.done,
    required this.onTap,
    this.optional = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool done;
  final bool optional;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          leading: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: done ? NakColors.primaryTint : NakColors.background,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(done ? Icons.check : icon, color: done ? NakColors.primary : NakColors.muted),
          ),
          title: Text(
            optional ? '$title (optional)' : title,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          ),
          subtitle: Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
          trailing: const Icon(Icons.chevron_right, color: NakColors.muted),
          onTap: onTap,
        ),
      ),
    );
  }
}
