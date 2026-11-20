import 'package:flutter/material.dart';

import '../data/api.dart';
import '../widgets.dart';
import 'shell.dart';

part 'reset_password.dart';

final _api = Api.instance;

void _goHome(BuildContext context) =>
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const HomeShell()), (_) => false);

/// Shared frame for the auth screens: centered, scrollable, max-width form.
class _AuthScaffold extends StatelessWidget {
  const _AuthScaffold({required this.title, required this.children, this.formKey});
  final String title;
  final List<Widget> children;
  final GlobalKey<FormState>? formKey;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.headlineSmall, textAlign: TextAlign.center),
                    const SizedBox(height: 28),
                    for (final c in children) Padding(padding: const EdgeInsets.only(bottom: 14), child: c),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Widget _emailField(TextEditingController c) => TextFormField(
  controller: c,
  validator: validateEmail,
  keyboardType: TextInputType.emailAddress,
  textDirection: TextDirection.ltr,
  decoration: const InputDecoration(labelText: 'ایمیل', prefixIcon: Icon(Icons.alternate_email)),
);

Widget _passwordField(TextEditingController c, {String label = 'رمز عبور'}) => TextFormField(
  controller: c,
  validator: validatePassword,
  obscureText: true,
  textDirection: TextDirection.ltr,
  decoration: InputDecoration(labelText: label, prefixIcon: const Icon(Icons.lock_outline)),
);

Widget _codeField(TextEditingController c) => TextFormField(
  controller: c,
  validator: (v) => RegExp(r'^\d{6}$').hasMatch(v ?? '') ? null : 'کد ۶ رقمی را وارد کنید',
  keyboardType: TextInputType.number,
  maxLength: 6,
  textAlign: TextAlign.center,
  textDirection: TextDirection.ltr,
  style: const TextStyle(fontSize: 24, letterSpacing: 12),
  decoration: const InputDecoration(counterText: '', hintText: '------'),
);

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  Future<void> _login() async {
    if (!_form.currentState!.validate()) return;
    final email = _email.text.trim();
    try {
      await _api.login(email, _password.text);
      if (mounted) _goHome(context);
    } on ApiException catch (e) {
      if (!mounted) return;
      showMessage(context, e);
      if (e.code == 'account_not_verified') {
        await _api.requestOtp(email).catchError((_) {});
        if (mounted) {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => OtpScreen(email: email, password: _password.text),
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return _AuthScaffold(
      title: 'ورود به Soundify',
      formKey: _form,
      children: [
        _emailField(_email),
        _passwordField(_password),
        BusyButton(label: 'ورود', onPressed: _login),
        TextButton(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ForgotPasswordScreen())),
          child: const Text('رمز عبور را فراموش کرده‌ام'),
        ),
        OutlinedButton(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RegisterScreen())),
          child: const Text('حساب ندارید؟ ثبت‌نام کنید'),
        ),
      ],
    );
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();

  Future<void> _register() async {
    if (!_form.currentState!.validate()) return;
    try {
      await _api.register(_email.text.trim(), _username.text.trim(), _password.text);
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => OtpScreen(email: _email.text.trim(), password: _password.text),
          ),
        );
      }
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _AuthScaffold(
      title: 'ساخت حساب جدید',
      formKey: _form,
      children: [
        _emailField(_email),
        TextFormField(
          controller: _username,
          textDirection: TextDirection.ltr,
          validator: (v) => (v ?? '').trim().length >= 3 ? null : 'نام کاربری حداقل ۳ کاراکتر باشد',
          decoration: const InputDecoration(labelText: 'نام کاربری', prefixIcon: Icon(Icons.person_outline)),
        ),
        _passwordField(_password),
        TextFormField(
          obscureText: true,
          textDirection: TextDirection.ltr,
          validator: (v) => v == _password.text ? null : 'تکرار رمز عبور یکسان نیست',
          decoration: const InputDecoration(labelText: 'تکرار رمز عبور', prefixIcon: Icon(Icons.lock_outline)),
        ),
        BusyButton(label: 'ثبت‌نام', onPressed: _register),
      ],
    );
  }
}

/// Email verification with the 6-digit code; logs in right after success.
class OtpScreen extends StatefulWidget {
  const OtpScreen({super.key, required this.email, this.password});
  final String email;
  final String? password;

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final _form = GlobalKey<FormState>();
  final _code = TextEditingController();

  Future<void> _verify() async {
    if (!_form.currentState!.validate()) return;
    try {
      await _api.verifyOtp(widget.email, _code.text);
      if (widget.password != null) {
        await _api.login(widget.email, widget.password!);
        if (mounted) _goHome(context);
      } else if (mounted) {
        showMessage(context, 'حساب تأیید شد، وارد شوید');
        Navigator.of(context).pop();
      }
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e);
    }
  }

  Future<bool> _resend() async {
    try {
      await _api.requestOtp(widget.email);
      if (mounted) showMessage(context, 'کد جدید ارسال شد');
      return true;
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e);
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return _AuthScaffold(
      title: 'تأیید ایمیل',
      formKey: _form,
      children: [
        Text('کد ۶ رقمی ارسال‌شده به ${widget.email} را وارد کنید', textAlign: TextAlign.center),
        _codeField(_code),
        BusyButton(label: 'تأیید', onPressed: _verify),
        CountdownButton(onPressed: _resend),
      ],
    );
  }
}
