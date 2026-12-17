import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants.dart';
import '../../l10n/l10n.dart';
import '../../models/station_model.dart';

/// Correo para que el dueño de una emisora pida cambiarla o retirarla, con los
/// datos de [station] ya escritos si se abre desde el reproductor.
Uri stationOwnerMail(AppLocalizations l10n, {Station? station}) {
  final subject = station == null
      ? l10n.stationOwnerSubject
      : '${l10n.stationOwnerSubject}: ${station.nombre}';
  final body = l10n.stationOwnerMail(station?.nombre ?? '', station?.id ?? '');
  return _supportMail(subject, body);
}

/// Correo para sugerir una radio que no está en el catálogo, con lo que el
/// usuario buscó.
Uri suggestStationMail(AppLocalizations l10n, String name) => _supportMail(
  '${l10n.suggestStationSubject}: $name',
  l10n.suggestStationMail(name),
);

Uri _supportMail(String subject, String body) => Uri(
  scheme: 'mailto',
  path: AppConstants.supportEmail,
  query:
      'subject=${Uri.encodeComponent(subject)}'
      '&body=${Uri.encodeComponent(body)}',
);

/// Abre la app de correo; si no hay ninguna, muestra la dirección.
Future<void> openSupportMail(BuildContext context, Uri mail) async {
  final messenger = ScaffoldMessenger.of(context);
  final failed = context.l10n.couldNotOpen(AppConstants.supportEmail);
  var opened = false;
  try {
    opened = await launchUrl(mail, mode: LaunchMode.externalApplication);
  } on Exception {
    opened = false;
  }
  if (!opened) messenger.showSnackBar(SnackBar(content: Text(failed)));
}

/// «¿Es tu emisora?»: aclara que Auralis es independiente y abre el correo
/// para pedir un cambio o el retiro.
Future<void> showStationOwner(BuildContext context, {Station? station}) async {
  final l10n = context.l10n;
  final accepted = await showDialog<bool>(
    context: context,
    useRootNavigator: true,
    builder: (dialogContext) => AlertDialog(
      title: Text(l10n.stationOwnerTitle),
      content: SingleChildScrollView(child: Text(l10n.stationOwnerBody)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(l10n.writeEmail),
        ),
      ],
    ),
  );
  if (accepted != true || !context.mounted) return;
  await openSupportMail(context, stationOwnerMail(l10n, station: station));
}
