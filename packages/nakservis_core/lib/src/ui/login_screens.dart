import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../phone.dart';
import 'theme.dart';
import 'widgets.dart';
import '../i18n.dart';

/// Step 1 of sign-in: enter a Malaysian mobile number.
class PhoneLoginScreen extends StatefulWidget {
  const PhoneLoginScreen({super.key, this.title, this.intro});

  /// Defaults to "Sign in".
  final String? title;

  /// Text under the heading, for example who this app is for.
  final String? intro;

  @override
  State<PhoneLoginScreen> createState() => _PhoneLoginScreenState();
}

class _PhoneLoginScreenState extends State<PhoneLoginScreen> {
  final _controller = TextEditingController();
  String? _fieldError;
  String? _error;
  bool _sending = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final phone = normalizeMalaysianMobile(_controller.text);
    setState(() {
      _fieldError = phone == null ? tr('Enter a valid Malaysian mobile number, for example 012-345 6789.') : null;
      _error = null;
    });
    if (phone == null) return;

    setState(() => _sending = true);
    final session = SessionScope.read(context);
    try {
      final result = await session.requestOtp(phone);
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => OtpScreen(phone: phone, initial: result),
      ));
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 429 && e.retryAfter != null) {
        // A code was sent recently: go on to enter it.
        await Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => OtpScreen(phone: phone, initial: OtpRequestResult(expiresIn: 300, resendIn: e.retryAfter!)),
        ));
      } else {
        setState(() {
          _fieldError = e.fieldError('phone');
          _error = _fieldError == null ? e.message : null;
        });
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title ?? tr('Sign in'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(tr('Your mobile number'), style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(
              widget.intro ?? tr("We'll send a 6-digit code by SMS. No password needed."),
              style: text.bodyMedium?.copyWith(color: NakColors.muted, height: 1.45),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _controller,
              autofocus: true,
              keyboardType: TextInputType.phone,
              autofillHints: const [AutofillHints.telephoneNumber],
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+\- ]')), LengthLimitingTextInputFormatter(16)],
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: tr('Mobile number'),
                hintText: '012-345 6789',
                prefixIcon: const Icon(Icons.phone_iphone),
                errorText: _fieldError,
                errorMaxLines: 2,
              ),
            ),
            if (_error != null) ...[const SizedBox(height: 16), ErrorNotice(_error!)],
            const SizedBox(height: 24),
            PrimaryButton(label: tr('Send code'), loading: _sending, onPressed: _submit),
            const SizedBox(height: 16),
            Text(
              tr('By continuing you agree to receive an SMS for verification. Standard SMS rates may apply.'),
              textAlign: TextAlign.center,
              style: text.bodySmall?.copyWith(color: NakColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

/// Step 2 of sign-in: enter the 6-digit code.
class OtpScreen extends StatefulWidget {
  const OtpScreen({super.key, required this.phone, required this.initial});

  /// E.164.
  final String phone;
  final OtpRequestResult initial;

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final _controller = TextEditingController();
  Timer? _timer;
  int _resendIn = 0;
  String? _fieldError;
  String? _error;
  String? _notice;
  bool _verifying = false;
  bool _resending = false;

  @override
  void initState() {
    super.initState();
    _startCountdown(widget.initial.resendIn);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _startCountdown(int seconds) {
    _timer?.cancel();
    setState(() => _resendIn = seconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_resendIn <= 1) t.cancel();
      setState(() => _resendIn = _resendIn > 0 ? _resendIn - 1 : 0);
    });
  }

  Future<void> _verify() async {
    final code = _controller.text.trim();
    if (code.length != 6) {
      setState(() => _fieldError = tr('Enter the 6-digit code.'));
      return;
    }
    setState(() {
      _verifying = true;
      _fieldError = null;
      _error = null;
      _notice = null;
    });
    final session = SessionScope.read(context);
    final navigator = Navigator.of(context);
    try {
      await session.verifyOtp(widget.phone, code);
      // Signed in: the app's root screen changes; drop the sign-in screens.
      navigator.popUntil((route) => route.isFirst);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _fieldError = e.fieldError('code');
        _error = _fieldError == null ? e.message : null;
        _verifying = false;
      });
    }
  }

  Future<void> _resend() async {
    setState(() {
      _resending = true;
      _error = null;
      _notice = null;
    });
    try {
      final result = await SessionScope.read(context).requestOtp(widget.phone);
      if (!mounted) return;
      _controller.clear();
      setState(() => _notice = tr('A new code is on its way.'));
      _startCountdown(result.resendIn);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 429 && e.retryAfter != null) _startCountdown(e.retryAfter!);
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Verify number'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(tr('Enter the code'), style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text.rich(
              TextSpan(text: tr('We sent a 6-digit code to '), children: [
                TextSpan(
                  text: formatMalaysianMobile(widget.phone),
                  style: const TextStyle(fontWeight: FontWeight.w700, color: NakColors.navy),
                ),
                TextSpan(text: tr('. It expires in 5 minutes.')),
              ]),
              style: text.bodyMedium?.copyWith(color: NakColors.muted, height: 1.45),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _controller,
              autofocus: true,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
              textAlign: TextAlign.center,
              style: text.headlineSmall?.copyWith(letterSpacing: 12, fontWeight: FontWeight.w700),
              onChanged: (v) {
                if (v.length == 6 && !_verifying) _verify();
              },
              decoration: InputDecoration(
                labelText: tr('6-digit code'),
                counterText: '',
                errorText: _fieldError,
              ),
            ),
            if (_error != null) ...[const SizedBox(height: 16), ErrorNotice(_error!)],
            if (_notice != null) ...[
              const SizedBox(height: 12),
              Text(_notice!, style: const TextStyle(color: NakColors.primaryDark, fontWeight: FontWeight.w600)),
            ],
            const SizedBox(height: 24),
            PrimaryButton(label: tr('Verify'), loading: _verifying, onPressed: _verify),
            const SizedBox(height: 8),
            TextButton(
              onPressed: (_resendIn > 0 || _resending) ? null : _resend,
              style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              child: Text(_resendIn > 0 ? tr('Resend code in {0}s', [_resendIn]) : tr('Resend code')),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              child: Text(tr('Use a different number')),
            ),
          ],
        ),
      ),
    );
  }
}
