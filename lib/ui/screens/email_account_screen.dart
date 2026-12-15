import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/validators.dart';
import '../../l10n/l10n.dart';
import '../../providers/account_provider.dart';
import '../../services/account_service.dart';
import '../widgets/account_fields.dart';
import '../widgets/account_widgets.dart';
import '../widgets/glass.dart';

/// Crear una cuenta con correo, o entrar con una que ya existe. Se cierra con
/// `true` si se inició sesión.
class EmailAccountScreen extends StatefulWidget {
  const EmailAccountScreen({super.key});

  @override
  State<EmailAccountScreen> createState() => _EmailAccountScreenState();
}

class _EmailAccountScreenState extends State<EmailAccountScreen> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _firstName = TextEditingController();
  final TextEditingController _lastName = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _age = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final TextEditingController _confirm = TextEditingController();

  bool _register = true;

  /// Los errores se muestran desde el primer intento de enviar.
  bool _submitted = false;
  String? _error;

  @override
  void dispose() {
    for (final field in [
      _firstName,
      _lastName,
      _email,
      _age,
      _password,
      _confirm,
    ]) {
      field.dispose();
    }
    super.dispose();
  }

  void _switchMode() => setState(() {
    _register = !_register;
    _submitted = false;
    _error = null;
    _password.clear();
    _confirm.clear();
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final glass = context.glass;
    final busy = context.select<AccountProvider, bool>((a) => a.busy);
    final error = _error;
    const gap = SizedBox(height: 12);
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: Text(_register ? l10n.signUp : l10n.signIn)),
        body: Form(
          key: _form,
          autovalidateMode: _submitted
              ? AutovalidateMode.always
              : AutovalidateMode.onUnfocus,
          child: AutofillGroup(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                20,
                8,
                20,
                MediaQuery.paddingOf(context).bottom + 24,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    _register ? l10n.signUpSubtitle : l10n.signInSubtitle,
                    style: TextStyle(color: glass.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  if (_register) ...[
                    NameField(
                      key: const ValueKey('nombre'),
                      controller: _firstName,
                      label: l10n.firstName,
                      autofillHint: AutofillHints.givenName,
                    ),
                    gap,
                    NameField(
                      key: const ValueKey('apellido'),
                      controller: _lastName,
                      label: l10n.lastName,
                      autofillHint: AutofillHints.familyName,
                    ),
                    gap,
                    AgeField(key: const ValueKey('edad'), controller: _age),
                    gap,
                  ],
                  _emailField(l10n),
                  gap,
                  PasswordField(
                    // Otro campo en cada modo: no se arrastra el error.
                    key: ValueKey('clave-$_register'),
                    controller: _password,
                    label: l10n.password,
                    helper: _register ? l10n.passwordHint : null,
                    isNew: _register,
                    last: !_register,
                    onSubmitted: _register ? null : _submit,
                    validator: (value) => _register
                        ? Validators.newPassword(
                            value,
                            personal: [
                              _firstName.text,
                              _lastName.text,
                              _email.text,
                            ],
                          )
                        : value.isEmpty
                        ? FieldError.required
                        : null,
                  ),
                  if (_register) ...[
                    gap,
                    PasswordField(
                      key: const ValueKey('confirmar'),
                      controller: _confirm,
                      label: l10n.confirmPassword,
                      isNew: true,
                      last: true,
                      onSubmitted: _submit,
                      validator: (value) => value.isEmpty
                          ? FieldError.required
                          : value != _password.text
                          ? FieldError.passwordsDiffer
                          : null,
                    ),
                  ] else
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: busy ? null : _resetPassword,
                        child: Text(l10n.forgotPassword),
                      ),
                    ),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          error,
                          style: TextStyle(color: glass.liveText),
                        ),
                      ),
                    ),
                  const SizedBox(height: 20),
                  Center(
                    child: busy
                        ? const CircularProgressIndicator()
                        : GradientButton(
                            icon: _register
                                ? Icons.person_add_alt_1_rounded
                                : Icons.login_rounded,
                            label: _register ? l10n.signUp : l10n.signIn,
                            onPressed: _submit,
                          ),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: busy ? null : _switchMode,
                    child: Text(
                      _register ? l10n.haveAccount : l10n.noAccountYet,
                    ),
                  ),
                  if (_register) ...[
                    const SizedBox(height: 8),
                    Text(
                      l10n.signUpLegal,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: glass.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                    Wrap(
                      alignment: WrapAlignment.center,
                      children: [
                        TextButton(
                          onPressed: () => _open(AppConstants.termsUrl),
                          child: Text(l10n.termsOfService),
                        ),
                        TextButton(
                          onPressed: () => _open(AppConstants.privacyPolicyUrl),
                          child: Text(l10n.privacyPolicy),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _emailField(AppLocalizations l10n) => TextFormField(
    key: const ValueKey('correo'),
    controller: _email,
    keyboardType: TextInputType.emailAddress,
    textInputAction: TextInputAction.next,
    autocorrect: false,
    autofillHints: const [AutofillHints.email],
    inputFormatters: [
      FilteringTextInputFormatter.deny(RegExp(r'\s')),
      LengthLimitingTextInputFormatter(Validators.maxEmailLength),
    ],
    decoration: InputDecoration(
      labelText: l10n.email,
      prefixIcon: const Icon(Icons.mail_outline_rounded),
      border: const OutlineInputBorder(),
      errorMaxLines: 3,
    ),
    validator: (value) => Validators.email(value ?? '')?.text(l10n),
  );

  Future<void> _submit() async {
    final account = context.read<AccountProvider>();
    if (account.busy) return;
    setState(() {
      _submitted = true;
      _error = null;
    });
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (_register) {
        await account.register(
          firstName: _firstName.text,
          lastName: _lastName.text,
          email: _email.text,
          age: int.parse(_age.text),
          password: _password.text,
        );
      } else {
        await account.signInWithEmail(
          email: _email.text,
          password: _password.text,
        );
      }
      TextInput.finishAutofillContext();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              account.needsVerification
                  ? '${l10n.verifyEmailTitle}. ${l10n.verifyEmailBody}'
                  : l10n.signedInAs(
                      account.profile.firstName.isNotEmpty
                          ? account.profile.firstName
                          : account.displayName,
                    ),
            ),
          ),
        );
      if (mounted) Navigator.of(context).pop(true);
    } on AccountException catch (error) {
      if (!mounted) return;
      setState(
        () => _error = error.reason == AccountError.configuration
            ? l10n.emailSignInUnavailable
            : accountErrorText(l10n, error.reason),
      );
    } on Object {
      if (mounted) setState(() => _error = l10n.accountActionFailed);
    }
  }

  Future<void> _resetPassword() async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final invalid = Validators.email(_email.text);
    if (invalid != null) {
      setState(() => _error = FieldError.emailInvalid.text(l10n));
      return;
    }
    setState(() => _error = null);
    try {
      await context.read<AccountProvider>().sendPasswordReset(_email.text);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.passwordResetSent)));
    } on AccountException catch (error) {
      if (!mounted) return;
      setState(
        () => _error = error.reason == AccountError.configuration
            ? l10n.emailSignInUnavailable
            : accountErrorText(l10n, error.reason),
      );
    }
  }

  Future<void> _open(String url) async {
    final messenger = ScaffoldMessenger.of(context);
    final message = context.l10n.couldNotOpen(url);
    if (!await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    )) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }
}
