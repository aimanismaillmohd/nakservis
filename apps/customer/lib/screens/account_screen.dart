import 'package:material_ui/material_ui.dart';
import 'package:nakservis_core/nakservis_core.dart';

import '../app.dart';
import 'bookings_screen.dart';
import 'help.dart';
import 'profile_screen.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  Future<void> _signOut(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Sign out?')),
        content: Text(tr('You can sign in again with your mobile number.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('Cancel'))),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(tr('Sign out'))),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final session = SessionScope.read(context);
    Navigator.of(context).popUntil((r) => r.isFirst);
    await session.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final user = SessionScope.of(context).user;
    final profile = user?.customerProfile;
    final language = profile?.preferredLanguage == 'en' ? tr('English') : tr('Bahasa Melayu');

    return Scaffold(
      appBar: AppBar(title: Text(tr('Account'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Column(
              children: [
                _Row(label: tr('Name'), value: profile?.fullName ?? user?.name ?? '—'),
                const Divider(),
                _Row(label: tr('Mobile number'), value: user == null ? '—' : formatMalaysianMobile(user.phone)),
                const Divider(),
                _Row(label: tr('Email'), value: (profile?.email?.isNotEmpty ?? false) ? profile!.email! : tr('Not set')),
                const Divider(),
                _Row(label: tr('Language'), value: language),
              ],
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            icon: const Icon(Icons.receipt_long_outlined),
            label: Text(tr('My bookings')),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const BookingsScreen()),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.help_outline),
            label: Text(tr('Help & support')),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => HelpScreen(catalogue: AppServices.of(context).catalogue, faqs: customerFaqs),
              ),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.edit_outlined),
            label: Text(tr('Edit profile')),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const ProfileScreen()),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.logout),
            label: Text(tr('Sign out')),
            style: OutlinedButton.styleFrom(
              foregroundColor: NakColors.error,
              side: const BorderSide(color: NakColors.error),
            ),
            onPressed: () => _signOut(context),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 120, child: Text(label, style: const TextStyle(color: NakColors.muted, fontSize: 13))),
          Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }
}
