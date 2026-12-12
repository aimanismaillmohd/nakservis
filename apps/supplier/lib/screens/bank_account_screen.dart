import 'package:material_ui/material_ui.dart';
import 'package:nakservis_core/nakservis_core.dart';

import '../app.dart';

/// Where NAKservis! transfers the supplier's earnings. Customers pay in the app only (ADR 0007).
class BankAccountScreen extends StatefulWidget {
  const BankAccountScreen({super.key});

  @override
  State<BankAccountScreen> createState() => _BankAccountScreenState();
}

class _BankAccountScreenState extends State<BankAccountScreen> {
  final _form = GlobalKey<FormState>();
  late final BankAccount? _current = AppServices.of(context).profile.profile?.bankAccount;
  late final _bank = TextEditingController(text: _current?.bankName ?? '');
  late final _holder = TextEditingController(
    text: _current?.accountHolder ?? AppServices.of(context).profile.profile?.businessName ?? '',
  );
  final _number = TextEditingController();
  bool _saving = false;
  String? _error;
  Map<String, String> _fieldErrors = {};

  @override
  void dispose() {
    _bank.dispose();
    _holder.dispose();
    _number.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _fieldErrors = {});
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final services = AppServices.of(context);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await services.supplier.updateBankAccount(
        bankName: _bank.text,
        accountHolder: _holder.text,
        accountNumber: _number.text,
      );
      await services.profile.load();
      messenger
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(tr('Bank account saved'))));
      navigator.pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _fieldErrors = {
          for (final f in ['bank_name', 'account_holder', 'account_number'])
            if (e.fieldError(f) != null) f: e.fieldError(f)!,
        };
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Bank account'))),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              tr(
                "Customers pay for jobs in the app by FPX or Touch 'n Go. After each job, NAKservis! transfers your earnings to this account.",
              ),
              style: TextStyle(color: NakColors.muted, height: 1.45),
            ),
            if (_current != null) ...[
              const SizedBox(height: 12),
              Text(
                tr('Current: {0} ····{1}. Enter the full account number again to change it.', [
                  _current.bankName,
                  _current.last4,
                ]),
                style: const TextStyle(fontSize: 13, height: 1.45),
              ),
            ],
            const SizedBox(height: 16),
            TextFormField(
              controller: _bank,
              maxLength: 80,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: tr('Bank'),
                hintText: tr('e.g. the bank name on your statement'),
                errorText: _fieldErrors['bank_name'],
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? tr('Enter your bank.') : null,
            ),
            TextFormField(
              controller: _holder,
              maxLength: 120,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: tr('Account holder name'),
                helperText: tr('As shown by your bank'),
                errorText: _fieldErrors['account_holder'],
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? tr('Enter the account holder name.') : null,
            ),
            TextFormField(
              controller: _number,
              keyboardType: TextInputType.number,
              autofillHints: const [],
              decoration: InputDecoration(labelText: tr('Account number'), errorText: _fieldErrors['account_number']),
              validator: (v) {
                final digits = (v ?? '').replaceAll(RegExp(r'[\s-]'), '');
                return RegExp(r'^[0-9]{6,20}$').hasMatch(digits) ? null : tr('Enter 6 to 20 digits.');
              },
            ),
            const SizedBox(height: 16),
            if (_error != null && _fieldErrors.isEmpty) ...[ErrorNotice(_error!), const SizedBox(height: 12)],
            PrimaryButton(label: tr('Save bank account'), loading: _saving, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
