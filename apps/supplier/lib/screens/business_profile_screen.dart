import 'package:material_ui/material_ui.dart';
import 'package:nakservis_core/nakservis_core.dart';

import '../app.dart';

/// Business details. Name, type and SSM number lock while under review or once verified.
class BusinessProfileScreen extends StatefulWidget {
  const BusinessProfileScreen({super.key});

  @override
  State<BusinessProfileScreen> createState() => _BusinessProfileScreenState();
}

class _BusinessProfileScreenState extends State<BusinessProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final SupplierProfile? _initial;
  late final TextEditingController _businessName;
  late final TextEditingController _ssm;
  late final TextEditingController _contact;
  late final TextEditingController _area;
  late final TextEditingController _bio;
  late final TextEditingController _team;
  String? _type;
  Map<String, String?> _fieldErrors = {};
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final services = AppServices.of(context);
    _initial = services.profile.profile;
    _businessName = TextEditingController(text: _initial?.businessName ?? '');
    _ssm = TextEditingController(text: _initial?.ssmNumber ?? '');
    _contact = TextEditingController(text: _initial?.contactName ?? services.session.user?.name ?? '');
    _area = TextEditingController(text: _initial?.serviceArea ?? '');
    _bio = TextEditingController(text: _initial?.bio ?? '');
    _team = TextEditingController(text: _initial?.teamSize?.toString() ?? '');
    _type = _initial?.businessType;
  }

  @override
  void dispose() {
    for (final c in [_businessName, _ssm, _contact, _area, _bio, _team]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _identityLocked => !(_initial?.verificationStatus.allowsIdentityEdits ?? true);

  Future<void> _save() async {
    setState(() {
      _fieldErrors = {};
      _error = null;
    });
    final formOk = _formKey.currentState!.validate();
    if (_type == null) {
      setState(() => _fieldErrors = {'business_type': tr('Choose individual or company.')});
    }
    if (!formOk || _type == null) return;

    setState(() => _saving = true);
    final services = AppServices.of(context);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final profile = await services.supplier.updateProfile(
        businessName: _businessName.text.trim(),
        businessType: _type!,
        ssmNumber: _ssm.text.trim(),
        contactName: _contact.text.trim(),
        serviceArea: _area.text.trim(),
        bio: _bio.text,
        teamSize: int.parse(_team.text.trim()),
      );
      services.profile.set(profile);
      final user = services.session.user;
      if (user != null) services.session.updateUser(user.copyWith(name: profile.contactName));
      messenger
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(tr('Business details saved'))));
      navigator.pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _fieldErrors = {for (final k in e.errors.keys) k: e.fieldError(k)};
        _error = e.errors.isEmpty ? e.message : null;
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String? _required(String? v, String message) => (v == null || v.trim().isEmpty) ? message : null;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final locked = _identityLocked;

    return Scaffold(
      appBar: AppBar(title: Text(tr('Business details'))),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (locked) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: NakColors.amberTint, borderRadius: BorderRadius.circular(12)),
                  child: Text(
                    tr(
                      'Business name, type and SSM number are locked while your profile is under review or verified. Contact support to change them.',
                    ),
                    style: TextStyle(color: NakColors.amberText, fontSize: 13, height: 1.45),
                  ),
                ),
                const SizedBox(height: 20),
              ],
              Text(tr('Business type'), style: text.labelLarge?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: [
                  ButtonSegment(value: 'individual', label: Text(tr('Individual')), icon: Icon(Icons.person_outline)),
                  ButtonSegment(value: 'company', label: Text(tr('Company')), icon: Icon(Icons.business_outlined)),
                ],
                selected: {?_type},
                emptySelectionAllowed: true,
                showSelectedIcon: false,
                onSelectionChanged: locked ? null : (s) => setState(() => _type = s.isEmpty ? _type : s.first),
              ),
              if (_fieldErrors['business_type'] != null) ...[
                const SizedBox(height: 6),
                Text(_fieldErrors['business_type']!, style: const TextStyle(color: NakColors.error, fontSize: 12)),
              ],
              const SizedBox(height: 6),
              Text(
                _type == 'company'
                    ? tr('Registered with SSM as a company or partnership.')
                    : tr('Working on your own, with or without an SSM sole-proprietor registration.'),
                style: text.bodySmall?.copyWith(color: NakColors.muted),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _businessName,
                enabled: !locked,
                textCapitalization: TextCapitalization.words,
                maxLength: 150,
                decoration: InputDecoration(
                  labelText: tr('Business name'),
                  hintText: tr('As customers will see it'),
                  counterText: '',
                  errorText: _fieldErrors['business_name'],
                ),
                validator: (v) => _required(v, tr('Enter your business name.')),
              ),
              if (_type == 'company') ...[
                const SizedBox(height: 16),
                TextFormField(
                  controller: _ssm,
                  enabled: !locked,
                  textCapitalization: TextCapitalization.characters,
                  maxLength: 30,
                  decoration: InputDecoration(
                    labelText: tr('SSM registration number'),
                    hintText: tr('e.g. 202401012345'),
                    counterText: '',
                    errorText: _fieldErrors['ssm_number'],
                  ),
                  validator: (v) => _required(v, tr('Enter your SSM registration number.')),
                ),
              ],
              const SizedBox(height: 16),
              TextFormField(
                controller: _contact,
                textCapitalization: TextCapitalization.words,
                autofillHints: const [AutofillHints.name],
                maxLength: 120,
                decoration: InputDecoration(
                  labelText: tr('Contact person'),
                  helperText: tr('The person customers and our team will speak to.'),
                  counterText: '',
                  errorText: _fieldErrors['contact_name'],
                ),
                validator: (v) => _required(v, tr('Enter the contact person.')),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _team,
                keyboardType: TextInputType.number,
                maxLength: 3,
                decoration: InputDecoration(
                  labelText: tr('Team size (workers)'),
                  hintText: tr('e.g. 3'),
                  helperText: tr(
                    'How many people can do jobs, including you. NAKservis! uses this to plan bigger jobs.',
                  ),
                  helperMaxLines: 2,
                  counterText: '',
                  errorText: _fieldErrors['team_size'],
                ),
                validator: (v) {
                  final n = int.tryParse((v ?? '').trim());
                  return (n == null || n < 1 || n > 500) ? tr('Enter a number from 1 to 500.') : null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _area,
                maxLength: 150,
                decoration: InputDecoration(
                  labelText: tr('Coverage notes (optional)'),
                  hintText: tr('e.g. No high-rise jobs above 10th floor'),
                  helperText: tr('Choose your areas in "Areas you cover". This is just extra detail.'),
                  helperMaxLines: 2,
                  counterText: '',
                  errorText: _fieldErrors['service_area'],
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _bio,
                minLines: 3,
                maxLines: 6,
                maxLength: 1000,
                decoration: InputDecoration(
                  labelText: tr('About your business (optional)'),
                  hintText: tr('Experience, certifications, what you are known for'),
                  alignLabelWithHint: true,
                  errorText: _fieldErrors['bio'],
                ),
              ),
              if (_error != null) ...[const SizedBox(height: 16), ErrorNotice(_error!)],
              const SizedBox(height: 24),
              PrimaryButton(label: tr('Save'), loading: _saving, onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }
}
