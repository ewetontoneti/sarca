import 'package:flutter/widgets.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../l10n/app_localizations.dart';
import '../notifications/notifier_port.dart';
import 'supporter.dart';

const kTrialEndingNotifId = 9001;

/// Aviso do 5º dia do teste: 2 dias antes do fim, só se a pessoa está no
/// teste e ele vai virar assinatura paga. Em qualquer outro caso, cancela.
Future<void> syncTrialReminder(
  NotifierPort n,
  Supporter s,
  tz.TZDateTime now,
) async {
  final exp = s.expiresAt;
  if (!s.active || !s.inTrial || !s.willRenew || exp == null) {
    await n.cancel(kTrialEndingNotifId);
    return;
  }
  final at = tz.TZDateTime.from(
    exp.subtract(const Duration(days: 2)),
    now.location,
  );
  if (!at.isAfter(now)) {
    await n.cancel(kTrialEndingNotifId);
    return;
  }
  final l = lookupAppLocalizations(const Locale('pt'));
  await n.schedule(
    id: kTrialEndingNotifId,
    at: at,
    channel: NotifChannel.supporter,
    title: l.trialEndingTitle,
    body: l.trialEndingBody,
    route: '/eu/assinatura',
  );
}
