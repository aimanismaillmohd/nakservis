import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:nakservis_core/nakservis_core.dart';

import '../app.dart';
import '../supplier_api.dart';
import 'areas_screen.dart';
import 'past_jobs_screen.dart';
import 'earnings_screen.dart';
import 'help.dart';
import 'bank_account_screen.dart';
import 'availability_screen.dart';
import 'invitation_screen.dart';
import 'job_screen.dart';
import 'business_profile_screen.dart';
import 'services_offered_screen.dart';

/// Verification status, the set-up checklist and "Submit for verification".
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  /// How often to look for new invitations while the dashboard is open.
  static const refreshEvery = Duration(seconds: 30);

  bool _submitting = false;
  String? _submitError;
  List<Invitation> _invitations = const [];
  List<Booking> _jobs = const [];
  String? _workError;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    final store = AppServices.of(context).profile;
    final fromSignIn = SessionScope.read(context).user?.supplierProfile;
    // The sign-in answer has no services or hours, so always load the full profile.
    if (fromSignIn != null && store.profile == null) store.set(fromSignIn);
    store.load().then((_) => _loadWork());
    _timer = Timer.periodic(refreshEvery, (_) => _loadWork());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  bool get _approved => AppServices.of(context).profile.profile?.verificationStatus == VerificationStatus.approved;

  /// Invitations and upcoming jobs, for verified suppliers.
  Future<void> _loadWork() async {
    if (!mounted || !_approved) return;
    final supplier = AppServices.of(context).supplier;
    try {
      final results = await Future.wait([supplier.invitations(), supplier.jobs()]);
      if (!mounted) return;
      setState(() {
        _invitations = results[0] as List<Invitation>;
        _jobs = (results[1] as List<Booking>).where((b) => b.status == BookingStatus.accepted).toList();
        _workError = null;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _workError = e.message);
    }
  }

  Future<void> _refreshAll() async {
    await AppServices.of(context).profile.load();
    await _loadWork();
  }

  /// Invitations and verification news are on the dashboard; job news opens the job.
  Future<void> _openNotification(BuildContext context, AppNotification n) async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final id = n.bookingId;
    if (id == null || const {'invitation', 'verified', 'not_verified'}.contains(n.kind)) {
      navigator.popUntil((route) => route.isFirst);
      await AppServices.of(this.context).profile.load();
      _loadWork();
      return;
    }
    try {
      final job = await AppServices.of(context).supplier.job(id);
      await navigator.push(MaterialPageRoute<void>(builder: (_) => JobScreen(initial: job)));
      _loadWork();
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  /// Switches between Bahasa Melayu and English and saves it, so notifications follow too.
  Future<void> _switchLanguage() async {
    final services = AppServices.of(context);
    final next = currentLanguage == 'ms' ? 'en' : 'ms';
    setAppLanguage(next);
    try {
      services.profile.set(await services.supplier.setLanguage(next));
    } on ApiException {
      // Shown in the new language already; it is saved again next time.
    }
  }

  Future<void> _open(Widget screen) async {
    setState(() => _submitError = null);
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
    _loadWork();
  }

  Future<void> _submit() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Submit for verification?')),
        content: Text(
          tr(
            'Our team will review your profile. While it is under review, your business name, type and SSM number cannot be changed.',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('Cancel'))),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(tr('Submit'))),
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
      final missing = (e.body['missing'] as List?)?.map((m) => tr(_fieldLabels['$m'] ?? '$m')).toList();
      setState(
        () => _submitError = (missing == null || missing.isEmpty)
            ? e.message
            : tr('{0} Missing: {1}.', [e.message, missing.join(', ')]),
      );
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
            Text(tr('NAKservis! Partner'), style: TextStyle(fontSize: 12, color: Color(0xFFB9C7D2))),
            const SizedBox(height: 2),
            Text(
              user?.name?.isNotEmpty == true ? user!.name! : tr('Your business'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white),
            ),
          ],
        ),
        actions: [
          NotificationBell(api: services.notifications, onOpen: _openNotification, color: Colors.white),
          PopupMenuButton<String>(
            tooltip: tr('Menu'),
            iconColor: Colors.white,
            onSelected: (v) => switch (v) {
              'signout' => _signOut(),
              'bank' => _open(const BankAccountScreen()),
              'language' => _switchLanguage(),
              'help' => _open(
                HelpScreen(
                  catalogue: services.catalogue,
                  faqs: supplierFaqs(payoutPercent: services.profile.profile?.payoutPercent ?? 75),
                ),
              ),
              _ => null,
            },
            itemBuilder: (_) => [
              if (user != null) PopupMenuItem(enabled: false, child: Text(formatMalaysianMobile(user.phone))),
              PopupMenuItem(value: 'bank', child: Text(tr('Bank account for payouts'))),
              PopupMenuItem(value: 'help', child: Text(tr('Help & support'))),
              PopupMenuItem(value: 'language', child: Text(currentLanguage == 'ms' ? 'English' : 'Bahasa Melayu')),
              PopupMenuItem(value: 'signout', child: Text(tr('Sign out'))),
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
              return LoadError(
                message: e is ApiException ? e.message : tr('Could not load your profile.'),
                onRetry: store.load,
              );
            }
            return const Center(child: CircularProgressIndicator());
          }

          final status = profile.verificationStatus;
          final detailsDone = profile.missingDetails.isEmpty;
          final serviceCount = profile.services?.length ?? 0;
          final slotCount = profile.availability?.length ?? 0;
          final areaCount = profile.areas?.length ?? 0;
          final openAreaCount = profile.areas?.where((a) => a.isOpen).length ?? 0;
          final bankDone = profile.bankAccount != null;
          final ready = detailsDone && serviceCount > 0 && areaCount > 0 && bankDone;
          final approved = status == VerificationStatus.approved;

          return RefreshIndicator(
            onRefresh: _refreshAll,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
              children: [
                _StatusCard(profile: profile),
                if (approved && profile.ratingCount > 0) ...[
                  const SizedBox(height: 10),
                  Semantics(
                    label: tr('Rated {0} out of 5 from {1} reviews', [profile.ratingAverage, profile.ratingCount]),
                    child: ExcludeSemantics(
                      child: Row(
                        children: [
                          const Icon(Icons.star_rounded, color: Color(0xFFE8A317)),
                          const SizedBox(width: 4),
                          Text(
                            tr('{0} · {1} review{2}', [
                              profile.ratingAverage!.toStringAsFixed(1),
                              profile.ratingCount,
                              profile.ratingCount == 1 ? '' : 's',
                            ]),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                if (!bankDone) ...[
                  const SizedBox(height: 12),
                  Card(
                    color: NakColors.amberTint,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            tr('Add your bank account'),
                            style: TextStyle(color: NakColors.amberText, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            tr(
                              "Customers pay in the app by FPX or Touch 'n Go. NAKservis! transfers your earnings to this account. It is needed to submit your profile.",
                            ),
                            style: TextStyle(color: NakColors.amberText, height: 1.45),
                          ),
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: FilledButton.icon(
                              onPressed: () => _open(const BankAccountScreen()),
                              icon: const Icon(Icons.account_balance_outlined),
                              label: Text(tr('Add bank account')),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                if (profile.teamSize == null) ...[
                  const SizedBox(height: 12),
                  Card(
                    color: NakColors.amberTint,
                    child: ListTile(
                      leading: const Icon(Icons.groups_outlined, color: NakColors.amberText),
                      title: Text(
                        tr('Add your team size'),
                        style: TextStyle(color: NakColors.amberText, fontWeight: FontWeight.w800),
                      ),
                      subtitle: Text(
                        tr('Tell us how many workers you have for jobs.'),
                        style: TextStyle(color: NakColors.amberText),
                      ),
                      trailing: const Icon(Icons.chevron_right, color: NakColors.amberText),
                      onTap: () => _open(const BusinessProfileScreen()),
                    ),
                  ),
                ],
                if (approved && areaCount == 0) ...[
                  const SizedBox(height: 12),
                  ErrorNotice(tr('Choose the areas you cover below, or you will not receive any bookings.')),
                ],
                if (approved && areaCount > 0 && openAreaCount == 0) ...[
                  const SizedBox(height: 12),
                  ErrorNotice(
                    tr(
                      'None of your areas are open for bookings yet. You will get invitations once NAKservis! opens one of them, or add an open area below.',
                    ),
                  ),
                ],
                if (approved) ...[
                  const SizedBox(height: 20),
                  _SectionTitle(tr('New invitations'), count: _invitations.length),
                  if (_workError != null) ErrorNotice(_workError!),
                  if (_invitations.isEmpty)
                    _EmptyNote(tr('No invitations right now. New bookings in your areas will appear here.')),
                  for (final inv in _invitations)
                    _InvitationTile(
                      invitation: inv,
                      onTap: () => _open(InvitationScreen(invitation: inv)),
                    ),
                  const SizedBox(height: 16),
                  _SectionTitle(tr('Your jobs'), count: _jobs.length),
                  if (_jobs.isEmpty) _EmptyNote(tr('No open jobs. Accepted bookings appear here until they are done.')),
                  for (final job in _jobs)
                    _JobTile(
                      job: job,
                      onTap: () => _open(JobScreen(initial: job)),
                    ),
                  Wrap(
                    spacing: 4,
                    children: [
                      TextButton.icon(
                        onPressed: () => _open(const PastJobsScreen()),
                        icon: const Icon(Icons.history),
                        label: Text(tr('Past jobs')),
                      ),
                      TextButton.icon(
                        onPressed: () => _open(const EarningsScreen()),
                        icon: const Icon(Icons.account_balance_wallet_outlined),
                        label: Text(tr('Earnings')),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 20),
                Text(
                  status.canSubmit ? tr('Set up your business') : tr('Your business'),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                _ChecklistTile(
                  icon: Icons.storefront_outlined,
                  title: tr('Business details'),
                  subtitle: detailsDone
                      ? '${profile.businessName ?? ''} · ${profile.teamSize == 1 ? tr('1 worker') : tr('{0} workers', [profile.teamSize])}'
                      : tr('Name, type, contact person and team size'),
                  done: detailsDone,
                  onTap: () => _open(const BusinessProfileScreen()),
                ),
                _ChecklistTile(
                  icon: Icons.handyman_outlined,
                  title: tr('Services you offer'),
                  subtitle: serviceCount == 0
                      ? tr('Choose at least one')
                      : tr('{0} service{1} selected', [serviceCount, serviceCount == 1 ? '' : 's']),
                  done: serviceCount > 0,
                  onTap: () => _open(const ServicesOfferedScreen()),
                ),
                _ChecklistTile(
                  icon: Icons.map_outlined,
                  title: tr('Areas you cover'),
                  subtitle: areaCount == 0
                      ? tr('Choose where you take jobs')
                      : tr(areaCount == 1 ? '1 area: {1}' : '{0} areas: {1}', [
                          areaCount,
                          '${profile.areas!.take(3).map((a) => a.name).join(', ')}${areaCount > 3 ? '…' : ''}',
                        ]),
                  done: areaCount > 0,
                  onTap: () => _open(const AreasScreen()),
                ),
                _ChecklistTile(
                  icon: Icons.account_balance_outlined,
                  title: tr('Bank account for payouts'),
                  subtitle: bankDone
                      ? '${profile.bankAccount!.bankName} ····${profile.bankAccount!.last4}'
                      : tr('Customers pay in the app; we transfer your earnings here'),
                  done: bankDone,
                  onTap: () => _open(const BankAccountScreen()),
                ),
                _ChecklistTile(
                  icon: Icons.schedule_outlined,
                  title: tr('Weekly working hours'),
                  subtitle: slotCount == 0
                      ? tr('You are only offered bookings on days you work')
                      : _hoursSummary(profile.availability!),
                  done: slotCount > 0,
                  optional: true,
                  onTap: () => _open(const AvailabilityScreen()),
                ),
                if (status.canSubmit) ...[
                  const SizedBox(height: 16),
                  if (_submitError != null) ...[ErrorNotice(_submitError!), const SizedBox(height: 12)],
                  PrimaryButton(
                    label: status == VerificationStatus.rejected ? tr('Submit again') : tr('Submit for verification'),
                    loading: _submitting,
                    onPressed: ready ? _submit : null,
                  ),
                  if (!ready) ...[
                    const SizedBox(height: 8),
                    Text(
                      tr('Complete your business details, and choose at least one service and one area, to submit.'),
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
  'team_size': 'team size',
  'business_type': 'business type',
  'ssm_number': 'SSM number',
  'contact_name': 'contact person',
  'services': 'services offered',
  'areas': 'areas covered',
  'bank_account': 'bank account for payouts',
};

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, {required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        count == 0 ? title : '$title ($count)',
        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _EmptyNote extends StatelessWidget {
  const _EmptyNote(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: NakColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: NakColors.inputBorder),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(color: NakColors.muted, fontSize: 13),
      ),
    );
  }
}

class _InvitationTile extends StatelessWidget {
  const _InvitationTile({required this.invitation, required this.onTap});

  final Invitation invitation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = invitation.booking;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        [
                          if (b.service?.category != null) b.service!.category!.name,
                          b.service?.name ?? b.reference,
                        ].join(' · '),
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: NakColors.amberTint, borderRadius: BorderRadius.circular(8)),
                      child: Text(
                        tr('{0} left', [formatRemaining(invitation.expiresAt)]),
                        style: const TextStyle(color: NakColors.amberText, fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  [if (b.area != null) b.area!.label, formatDay(b.preferredDate)].join(' · '),
                  style: const TextStyle(color: NakColors.body, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _JobTile extends StatelessWidget {
  const _JobTile({required this.job, required this.onTap});

  final Booking job;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: NakColors.primary, width: 1.5),
        ),
        color: NakColors.primaryTint,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  job.service?.name ?? job.reference,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
                const SizedBox(height: 4),
                Text(
                  [formatDay(job.preferredDate), if (job.visitTime != null) formatTime(job.visitTime!)].join(', '),
                  style: const TextStyle(color: NakColors.primaryDark, fontWeight: FontWeight.w600, fontSize: 13),
                ),
                if (job.area != null)
                  Text(job.area!.label, style: const TextStyle(color: NakColors.body, fontSize: 13)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

const dayShortNames = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

String _hoursSummary(List<AvailabilitySlot> slots) {
  final days = slots.map((s) => s.dayOfWeek).toSet();
  final ordered = [1, 2, 3, 4, 5, 6, 0].where(days.contains).map((d) => tr(dayShortNames[d]));
  return ordered.join(', ');
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.profile});

  final SupplierProfile profile;

  @override
  Widget build(BuildContext context) {
    final (label, body, bg, fg, icon) = switch (profile.verificationStatus) {
      VerificationStatus.draft => (
        tr('Not yet submitted'),
        tr(
          'Complete the steps below, then submit your profile. Our team verifies every partner before they can take jobs.',
        ),
        NakColors.amberTint,
        NakColors.amberText,
        Icons.edit_note,
      ),
      VerificationStatus.pending => (
        tr('Under review'),
        tr(
          "Submitted{0}. We'll let you know once our team has reviewed your profile. You can still update your services and hours.",
          [profile.submittedAt == null ? '' : ' on ${_date(profile.submittedAt!)}'],
        ),
        const Color(0xFFE8F0FB),
        const Color(0xFF1D4ED8),
        Icons.hourglass_top,
      ),
      VerificationStatus.approved => (
        tr('Verified partner'),
        tr(
          'Your profile is verified. Bookings in your areas appear below as invitations. Open the app regularly: each invitation expires after 2 hours.',
        ),
        NakColors.primaryTint,
        NakColors.primaryDark,
        Icons.verified,
      ),
      VerificationStatus.rejected => (
        tr('Not approved'),
        tr('{0}Update your details and submit again.', [
          profile.rejectionReason?.isNotEmpty == true ? tr('Reason: {0}\n\n', [profile.rejectionReason]) : '',
        ]),
        NakColors.errorTint,
        const Color(0xFF912018),
        Icons.error_outline,
      ),
      VerificationStatus.suspended => (
        tr('Suspended'),
        tr('Your partner profile is suspended. Please contact NAKservis support.'),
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
                  Text(
                    label,
                    style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: 16),
                  ),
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
    return '${local.day} ${tr(months[local.month - 1])} ${local.year}';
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
            optional ? tr('{0} (optional)', [title]) : title,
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
