import 'package:material_ui/material_ui.dart';
import 'package:nakservis_core/nakservis_core.dart';

import '../app.dart';

/// Profile form. With [setup] it is the first screen after a new sign-up.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.setup = false});

  final bool setup;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _email;
  late String _language;
  Map<String, String?> _fieldErrors = {};
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final profile = SessionScope.read(context).user?.customerProfile;
    _name = TextEditingController(text: profile?.fullName ?? '');
    _email = TextEditingController(text: profile?.email ?? '');
    _language = (profile?.isComplete ?? false) ? profile!.preferredLanguage : currentLanguage;
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _fieldErrors = {};
      _error = null;
    });
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    final services = AppServices.of(context);
    final session = services.session;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      final profile = await services.customer.updateProfile(
        fullName: _name.text.trim(),
        email: _email.text,
        preferredLanguage: _language,
      );
      final user = session.user;
      if (user != null) session.updateUser(user.copyWith(name: profile.fullName, customerProfile: profile));
      if (!widget.setup) {
        messenger
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(tr('Profile saved'))));
        navigator.pop();
      }
      // In setup the root screen switches to Home by itself.
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _fieldErrors = {
          'full_name': e.fieldError('full_name'),
          'email': e.fieldError('email'),
          'preferred_language': e.fieldError('preferred_language'),
        };
        _error = e.errors.isEmpty ? e.message : null;
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final session = SessionScope.of(context);
    final phone = session.user?.phone;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.setup ? tr('Your profile') : tr('Edit profile')),
        automaticallyImplyLeading: !widget.setup,
        actions: [
          if (widget.setup)
            TextButton(onPressed: session.signOut, child: Text(tr('Sign out'))),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (widget.setup) ...[
                Text(tr('Welcome to NAKservis!'), style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Text(
                  tr('Tell us your name so suppliers know who they are serving.'),
                  style: text.bodyMedium?.copyWith(color: NakColors.muted, height: 1.45),
                ),
                const SizedBox(height: 24),
              ],
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                autofillHints: const [AutofillHints.name],
                textInputAction: TextInputAction.next,
                maxLength: 120,
                decoration: InputDecoration(labelText: tr('Full name'), counterText: '', errorText: _fieldErrors['full_name']),
                validator: (v) => (v == null || v.trim().isEmpty) ? tr('Enter your full name.') : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  labelText: tr('Email (optional)'),
                  helperText: tr('For receipts. We never share it.'),
                  errorText: _fieldErrors['email'],
                ),
                validator: (v) {
                  final value = v?.trim() ?? '';
                  if (value.isEmpty) return null;
                  return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value) ? null : tr('Enter a valid email address.');
                },
              ),
              const SizedBox(height: 20),
              Text(tr('Preferred language'), style: text.labelLarge?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: [
                  ButtonSegment(value: 'ms', label: Text(tr('Bahasa Melayu'))),
                  ButtonSegment(value: 'en', label: Text(tr('English'))),
                ],
                selected: {_language},
                showSelectedIcon: false,
                onSelectionChanged: (s) => setState(() => _language = s.first),
              ),
              if (_fieldErrors['preferred_language'] != null) ...[
                const SizedBox(height: 6),
                Text(_fieldErrors['preferred_language']!, style: const TextStyle(color: NakColors.error, fontSize: 12)),
              ],
              const SizedBox(height: 6),
              Text(
                tr('Used for SMS and notifications.'),
                style: text.bodySmall?.copyWith(color: NakColors.muted),
              ),
              if (phone != null) ...[
                const SizedBox(height: 20),
                InputDecorator(
                  decoration: InputDecoration(
                    labelText: tr('Mobile number'),
                    helperText: tr('Your sign-in number. It cannot be changed here.'),
                    enabled: false,
                  ),
                  child: Text(formatMalaysianMobile(phone)),
                ),
              ],
              if (_error != null) ...[const SizedBox(height: 16), ErrorNotice(_error!)],
              const SizedBox(height: 28),
              PrimaryButton(label: widget.setup ? tr('Continue') : tr('Save'), loading: _saving, onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }
}
