import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../theme.dart';
import '../widgets/common.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _signUp = false;
  UserRole _role = UserRole.customer;
  bool _hidden = true;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    await runAction(context, action);
    if (mounted) setState(() => _busy = false);
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    TextInput.finishAutofillContext();
    final backend = AppScope.read(context).backend;
    final email = _email.text.trim();
    _run(
      () => _signUp
          ? backend.signUp(
              _name.text.trim(),
              email,
              _password.text,
              role: _role,
            )
          : backend.signIn(email, _password.text),
    );
  }

  void _forgot() {
    final email = _email.text.trim();
    if (_checkEmail(email) != null) {
      showMessage(context, 'Enter your email address first.');
      return;
    }
    _run(() async {
      await AppScope.read(context).backend.resetPassword(email);
      if (mounted) showMessage(context, 'Password reset email sent to $email.');
    });
  }

  static String? _checkEmail(String? v) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch((v ?? '').trim())
      ? null
      : 'Enter a valid email address';

  void _setMode(bool signUp) {
    _form.currentState?.reset();
    setState(() => _signUp = signUp);
  }

  @override
  Widget build(BuildContext context) {
    final backend = AppScope.read(context).backend;
    final action = _signUp ? 'Sign Up' : 'Login';
    final roboto = text(18, weight: medium, family: 'Roboto');
    final social = text(18, weight: medium, family: 'Poppins');

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: SingleChildScrollView(
          child: Stack(
            children: [
              const SizedBox(
                height: 419,
                child: AppImage(
                  'assets/images/lambo_night.jpg',
                  alignment: Alignment.bottomCenter,
                ),
              ),
              Container(
                margin: const EdgeInsets.only(top: 383),
                padding: const EdgeInsets.fromLTRB(16, 23, 16, 32),
                decoration: const ShapeDecoration(
                  color: Colors.white,
                  shape: RoundedSuperellipseBorder(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(40),
                    ),
                  ),
                ),
                child: Form(
                  key: _form,
                  child: AutofillGroup(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          _signUp ? 'Create Account' : 'Welcome Back',
                          textAlign: TextAlign.center,
                          style: text(22, weight: medium, family: 'Roboto'),
                        ),
                        const SizedBox(height: 28),
                        Row(
                          children: [
                            for (final signUp in [false, true]) ...[
                              if (signUp) const SizedBox(width: 17),
                              Expanded(
                                child: Semantics(
                                  selected: _signUp == signUp,
                                  child: PillButton(
                                    label: signUp ? 'Sign Up' : 'Login',
                                    height: 45,
                                    color: _signUp == signUp
                                        ? AppColors.navy
                                        : Colors.white,
                                    foreground: _signUp == signUp
                                        ? Colors.white
                                        : AppColors.navy,
                                    borderColor: _signUp == signUp
                                        ? null
                                        : AppColors.border,
                                    textStyle: roboto,
                                    onPressed: () => _setMode(signUp),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 37),
                        if (_signUp) ...[
                          SegmentedButton<UserRole>(
                            showSelectedIcon: false,
                            style: SegmentedButton.styleFrom(
                              selectedBackgroundColor: AppColors.yellow,
                              selectedForegroundColor: AppColors.navy,
                              side: const BorderSide(color: AppColors.border),
                              textStyle: text(
                                14,
                                weight: medium,
                                family: 'Roboto',
                              ),
                            ),
                            segments: const [
                              ButtonSegment(
                                value: UserRole.customer,
                                label: Text('Rent a car'),
                              ),
                              ButtonSegment(
                                value: UserRole.owner,
                                label: Text('List my car'),
                              ),
                            ],
                            selected: {_role},
                            onSelectionChanged: (v) =>
                                setState(() => _role = v.first),
                          ),
                          const SizedBox(height: 29),
                          _Field(
                            label: 'Full Name',
                            hint: 'Your name',
                            controller: _name,
                            autofill: AutofillHints.name,
                            capitalization: TextCapitalization.words,
                            validator: (v) => (v ?? '').trim().isEmpty
                                ? 'Enter your name'
                                : null,
                          ),
                          const SizedBox(height: 29),
                        ],
                        _Field(
                          label: 'Email Address',
                          hint: 'you@example.com',
                          controller: _email,
                          autofill: AutofillHints.email,
                          keyboard: TextInputType.emailAddress,
                          validator: _checkEmail,
                        ),
                        const SizedBox(height: 29),
                        _Field(
                          label: 'Password',
                          hint: 'At least 6 characters',
                          controller: _password,
                          autofill: _signUp
                              ? AutofillHints.newPassword
                              : AutofillHints.password,
                          obscure: _hidden,
                          onSubmitted: _submit,
                          validator: (v) => (v ?? '').length < 6
                              ? 'Use at least 6 characters'
                              : null,
                          suffix: IconButton(
                            tooltip: _hidden
                                ? 'Show password'
                                : 'Hide password',
                            onPressed: () => setState(() => _hidden = !_hidden),
                            icon: Icon(
                              _hidden
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              color: AppColors.grey,
                              size: 22,
                            ),
                          ),
                        ),
                        SizedBox(
                          height: 63,
                          child: _signUp
                              ? null
                              : Align(
                                  alignment: const Alignment(1, -0.25),
                                  child: InkWell(
                                    onTap: _forgot,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 6,
                                      ),
                                      child: Text(
                                        'Forgot Password',
                                        style:
                                            text(
                                              14,
                                              color: AppColors.grey,
                                              family: 'Roboto',
                                            ).copyWith(
                                              decoration:
                                                  TextDecoration.underline,
                                            ),
                                      ),
                                    ),
                                  ),
                                ),
                        ),
                        PillButton(
                          key: const Key('submit'),
                          label: action,
                          busy: _busy,
                          textStyle: roboto,
                          onPressed: _submit,
                        ),
                        SizedBox(
                          height: 72,
                          child: Row(
                            children: [
                              const Expanded(
                                child: Divider(color: AppColors.border),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child: Text(
                                  'Or',
                                  style: text(16, color: AppColors.grey),
                                ),
                              ),
                              const Expanded(
                                child: Divider(color: AppColors.border),
                              ),
                            ],
                          ),
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: PillButton(
                                label: 'Google',
                                color: const Color(0xFFF4F4F4),
                                textStyle: social,
                                icon: SvgPicture.string(_googleLogo, width: 27),
                                onPressed: _busy
                                    ? null
                                    : () => _run(backend.signInWithGoogle),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: PillButton(
                                label: 'Apple',
                                color: const Color(0xFFF4F4F4),
                                textStyle: social,
                                icon: const Icon(Icons.apple, size: 32),
                                onPressed: _busy
                                    ? null
                                    : () => _run(backend.signInWithApple),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pill text field with its label sitting on the top border.
class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.hint,
    required this.controller,
    required this.autofill,
    required this.validator,
    this.keyboard,
    this.capitalization = TextCapitalization.none,
    this.obscure = false,
    this.suffix,
    this.onSubmitted,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final String autofill;
  final FormFieldValidator<String> validator;
  final TextInputType? keyboard;
  final TextCapitalization capitalization;
  final bool obscure;
  final Widget? suffix;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(23),
      borderSide: BorderSide(color: color),
    );
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Semantics(
          label: label,
          child: TextFormField(
            controller: controller,
            validator: validator,
            keyboardType: keyboard,
            textCapitalization: capitalization,
            obscureText: obscure,
            autocorrect: false,
            autofillHints: [autofill],
            textInputAction: onSubmitted == null
                ? TextInputAction.next
                : TextInputAction.done,
            onFieldSubmitted: (_) => onSubmitted?.call(),
            style: text(14, family: 'Roboto'),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: text(14, color: AppColors.grey, family: 'Roboto'),
              isDense: true,
              constraints: const BoxConstraints(minHeight: 45),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 14,
              ),
              suffixIcon: suffix,
              suffixIconConstraints: const BoxConstraints(
                minWidth: 56,
                maxHeight: 45,
              ),
              enabledBorder: border(AppColors.border),
              focusedBorder: border(AppColors.navy),
              errorBorder: border(AppColors.danger),
              focusedErrorBorder: border(AppColors.danger),
            ),
          ),
        ),
        Positioned(
          left: 31,
          top: -9,
          child: ExcludeSemantics(
            child: IgnorePointer(
              child: Container(
                color: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: Text(
                  label,
                  style: text(14, weight: medium, family: 'Roboto'),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

const _googleLogo = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48">
<path fill="#EA4335" d="M24 9.5c3.54 0 6.71 1.22 9.21 3.6l6.85-6.85C35.9 2.38 30.47 0 24 0 14.62 0 6.51 5.38 2.56 13.22l7.98 6.19C12.43 13.72 17.74 9.5 24 9.5z"/>
<path fill="#4285F4" d="M46.98 24.55c0-1.57-.15-3.09-.38-4.55H24v9.02h12.94c-.58 2.96-2.26 5.48-4.78 7.18l7.73 6c4.51-4.18 7.09-10.36 7.09-17.65z"/>
<path fill="#FBBC05" d="M10.53 28.59c-.48-1.45-.76-2.99-.76-4.59s.27-3.14.76-4.59l-7.98-6.19C.92 16.46 0 20.12 0 24c0 3.88.92 7.54 2.56 10.78l7.97-6.19z"/>
<path fill="#34A853" d="M24 48c6.48 0 11.93-2.13 15.89-5.81l-7.73-6c-2.15 1.45-4.92 2.3-8.16 2.3-6.26 0-11.57-4.22-13.47-9.91l-7.98 6.19C6.51 42.62 14.62 48 24 48z"/>
</svg>''';
