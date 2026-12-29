import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../auth/auth_session.dart';

class PhoneNumberLoginScreen extends StatefulWidget {
  const PhoneNumberLoginScreen(
      {super.key,
      required this.role,
      this.signIn = signInPhone,
      this.initialPhone = '',
      this.passwordSetup = false,
      this.onSuccess,
      this.onCancel});
  final String role;
  final Future<void> Function(String role, String phone, String password)
      signIn;
  final String initialPhone;
  final bool passwordSetup;
  final VoidCallback? onSuccess;
  final VoidCallback? onCancel;

  @override
  State<PhoneNumberLoginScreen> createState() => _PhoneNumberLoginScreenState();
}

class _PhoneNumberLoginScreenState extends State<PhoneNumberLoginScreen> {
  final _form = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _showPassword = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _phone.text = widget.initialPhone;
  }

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.signIn(widget.role, _phone.text, _password.text);
      _password.clear();
      if (mounted) {
        if (widget.onSuccess != null) {
          setState(() => _saving = false);
          widget.onSuccess!();
        } else {
          Navigator.of(context).pop(true);
        }
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = error.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final owner = widget.role == 'owner';
    final accent = owner ? const Color(0xFFF6A01A) : const Color(0xFF2BD67A);
    return Scaffold(
      backgroundColor:
          owner ? const Color(0xFF1C0E0A) : const Color(0xFF071410),
      appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          title: Text(
              widget.passwordSetup ? 'Set Mobile Password' : 'Mobile Number')),
      body: SafeArea(
          child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: AutofillGroup(
            child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 24),
                    Icon(
                        owner ? Icons.storefront_rounded : Icons.person_rounded,
                        color: accent,
                        size: 54),
                    const SizedBox(height: 22),
                    Text(owner ? 'Shop Owner Login' : 'Customer Login',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 25,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 12),
                    Text(
                        widget.passwordSetup
                            ? 'Set a password to keep using your existing account.'
                            : 'Enter your mobile number and password.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 15)),
                    const SizedBox(height: 28),
                    TextFormField(
                      controller: _phone,
                      enabled: !_saving && !widget.passwordSetup,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [
                        AutofillHints.telephoneNumberNational
                      ],
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(10)
                      ],
                      style: const TextStyle(
                          color: Colors.white, fontSize: 21, letterSpacing: 2),
                      decoration: InputDecoration(
                          labelText: 'Mobile number',
                          hintText: '10-digit number',
                          labelStyle: const TextStyle(color: Colors.white70),
                          hintStyle: const TextStyle(
                              color: Colors.white38, fontSize: 15),
                          prefixIcon: Icon(Icons.phone_outlined, color: accent),
                          enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide:
                                  const BorderSide(color: Colors.white38)),
                          focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: accent, width: 2)),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14))),
                      validator: (value) =>
                          RegExp(r'^\d{10}$').hasMatch(value ?? '')
                              ? null
                              : 'Enter exactly 10 digits.',
                    ),
                    const SizedBox(height: 18),
                    TextFormField(
                        controller: _password,
                        enabled: !_saving,
                        obscureText: !_showPassword,
                        autocorrect: false,
                        enableSuggestions: false,
                        textInputAction: TextInputAction.done,
                        autofillHints: [
                          widget.passwordSetup
                              ? AutofillHints.newPassword
                              : AutofillHints.password
                        ],
                        style:
                            const TextStyle(color: Colors.white, fontSize: 18),
                        decoration: InputDecoration(
                            labelText: widget.passwordSetup
                                ? 'Create password'
                                : 'Password',
                            helperText: '8 to 128 characters',
                            labelStyle: const TextStyle(color: Colors.white70),
                            prefixIcon: Icon(Icons.lock_outline, color: accent),
                            suffixIcon: IconButton(
                                tooltip: _showPassword
                                    ? 'Hide password'
                                    : 'Show password',
                                onPressed: _saving
                                    ? null
                                    : () => setState(
                                        () => _showPassword = !_showPassword),
                                icon: Icon(
                                    _showPassword
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                    color: Colors.white70)),
                            enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide:
                                    const BorderSide(color: Colors.white38)),
                            focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide:
                                    BorderSide(color: accent, width: 2)),
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14))),
                        validator: (value) => value != null &&
                                value.length >= 8 &&
                                value.length <= 128
                            ? null
                            : 'Use 8 to 128 characters.',
                        onFieldSubmitted: (_) => _continue()),
                    const SizedBox(height: 12),
                    Text(
                        widget.passwordSetup
                            ? 'You will use this password the next time you sign in.'
                            : 'New number? Choose a password to create your account.\nExisting account? Enter your saved password. No OTP required.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.white60, fontSize: 12)),
                    if (_error != null) ...[
                      const SizedBox(height: 16),
                      Text(_error!,
                          style: const TextStyle(color: Colors.redAccent),
                          textAlign: TextAlign.center),
                    ],
                    const SizedBox(height: 26),
                    FilledButton(
                        onPressed: _saving ? null : _continue,
                        style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.black,
                            disabledBackgroundColor: Colors.white54,
                            padding: const EdgeInsets.symmetric(vertical: 16)),
                        child: _saving
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2))
                            : const Text('Continue',
                                style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700))),
                    if (widget.passwordSetup && widget.onCancel != null)
                      TextButton(
                          onPressed: _saving
                              ? null
                              : () async {
                                  try {
                                    await signOutGoogle();
                                    clearAuthProfile();
                                    if (mounted) widget.onCancel!();
                                  } catch (error) {
                                    if (mounted) {
                                      setState(() => _error = error.toString());
                                    }
                                  }
                                },
                          child: const Text('Use Google or another number')),
                  ],
                ))),
      )),
    );
  }
}
