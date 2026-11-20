part of 'auth.dart';

/// Two steps: request a reset code by email, then set a new password with it.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  bool _codeSent = false;

  Future<bool> _sendCode() async {
    try {
      await _api.requestPasswordReset(_email.text.trim());
      if (mounted) showMessage(context, 'کد بازیابی به ایمیل شما ارسال شد');
      return true;
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e);
      return false;
    }
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (!_codeSent) {
      if (await _sendCode()) setState(() => _codeSent = true);
      return;
    }
    try {
      await _api.confirmPasswordReset(_email.text.trim(), _code.text, _password.text);
      if (!mounted) return;
      showMessage(context, 'رمز عبور تغییر کرد، با رمز جدید وارد شوید');
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _AuthScaffold(
      title: 'بازیابی رمز عبور',
      formKey: _form,
      children: [
        if (!_codeSent) ...[
          const Text('ایمیل حساب خود را وارد کنید تا کد بازیابی برایتان ارسال شود', textAlign: TextAlign.center),
          _emailField(_email),
          BusyButton(label: 'ارسال کد', onPressed: _submit),
        ] else ...[
          Text('کد ارسال‌شده به ${_email.text.trim()} و رمز جدید را وارد کنید', textAlign: TextAlign.center),
          _codeField(_code),
          _passwordField(_password, label: 'رمز عبور جدید'),
          BusyButton(label: 'ثبت رمز جدید', onPressed: _submit),
          CountdownButton(onPressed: _sendCode),
        ],
      ],
    );
  }
}
