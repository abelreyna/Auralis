import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/validators.dart';
import '../../l10n/l10n.dart';

/// Aviso de cada error, en el idioma de la app.
extension FieldErrorText on FieldError {
  String text(AppLocalizations l10n) => switch (this) {
    FieldError.required => l10n.fieldRequired,
    FieldError.nameTooShort => l10n.fieldNameTooShort,
    FieldError.nameTooLong => l10n.fieldNameTooLong,
    FieldError.nameInvalid => l10n.fieldNameInvalid,
    FieldError.emailInvalid => l10n.fieldEmailInvalid,
    FieldError.ageInvalid => l10n.fieldAgeInvalid,
    FieldError.ageTooYoung => l10n.fieldAgeTooYoung,
    FieldError.passwordTooShort => l10n.fieldPasswordTooShort,
    FieldError.passwordTooLong => l10n.fieldPasswordTooLong,
    FieldError.passwordNeedsLetterAndNumber => l10n.fieldPasswordNeedsBoth,
    FieldError.passwordTooEasy => l10n.fieldPasswordTooEasy,
    FieldError.passwordsDiffer => l10n.fieldPasswordsDiffer,
  };
}

/// Nombre o apellido.
class NameField extends StatelessWidget {
  const NameField({
    super.key,
    required this.controller,
    required this.label,
    this.autofillHint,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final String? autofillHint;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    keyboardType: TextInputType.name,
    textCapitalization: TextCapitalization.words,
    textInputAction: TextInputAction.next,
    autofillHints: autofillHint == null ? null : [autofillHint!],
    inputFormatters: [
      LengthLimitingTextInputFormatter(Validators.maxNameLength),
    ],
    onChanged: (_) => onChanged?.call(),
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: const Icon(Icons.badge_outlined),
      border: const OutlineInputBorder(),
      errorMaxLines: 3,
    ),
    validator: (value) => Validators.name(value ?? '')?.text(context.l10n),
  );
}

/// Edad en años: el campo solo deja escribir números.
class AgeField extends StatelessWidget {
  const AgeField({
    super.key,
    required this.controller,
    this.optional = false,
    this.onChanged,
  });

  final TextEditingController controller;

  /// Las cuentas de Google no la dieron al registrarse: pueden dejarla vacía.
  final bool optional;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    keyboardType: TextInputType.number,
    textInputAction: TextInputAction.next,
    inputFormatters: [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(3),
    ],
    onChanged: (_) => onChanged?.call(),
    decoration: InputDecoration(
      labelText: context.l10n.age,
      prefixIcon: const Icon(Icons.cake_outlined),
      border: const OutlineInputBorder(),
      errorMaxLines: 3,
    ),
    validator: (value) => optional && (value ?? '').isEmpty
        ? null
        : Validators.age(value ?? '')?.text(context.l10n),
  );
}

/// Contraseña, oculta salvo que se toque el ojo.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.label,
    required this.validator,
    this.helper,
    this.isNew = false,
    this.last = false,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final String? helper;
  final FieldError? Function(String value) validator;

  /// Para que el gestor de contraseñas del teléfono ofrezca crear una.
  final bool isNew;
  final bool last;
  final VoidCallback? onSubmitted;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _visible = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return TextFormField(
      controller: widget.controller,
      obscureText: !_visible,
      enableSuggestions: false,
      autocorrect: false,
      keyboardType: TextInputType.visiblePassword,
      textInputAction: widget.last
          ? TextInputAction.done
          : TextInputAction.next,
      autofillHints: [
        widget.isNew ? AutofillHints.newPassword : AutofillHints.password,
      ],
      inputFormatters: [
        LengthLimitingTextInputFormatter(Validators.maxPasswordLength),
      ],
      onFieldSubmitted: (_) => widget.onSubmitted?.call(),
      decoration: InputDecoration(
        labelText: widget.label,
        helperText: widget.helper,
        helperMaxLines: 3,
        errorMaxLines: 3,
        prefixIcon: const Icon(Icons.lock_outline_rounded),
        suffixIcon: IconButton(
          tooltip: _visible ? l10n.hidePassword : l10n.showPassword,
          onPressed: () => setState(() => _visible = !_visible),
          icon: Icon(
            _visible
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
          ),
        ),
        border: const OutlineInputBorder(),
      ),
      validator: (value) => widget.validator(value ?? '')?.text(l10n),
    );
  }
}
