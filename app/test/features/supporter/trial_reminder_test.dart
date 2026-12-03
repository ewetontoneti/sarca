import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/features/notifications/notifier_port.dart';
import 'package:sarca/features/supporter/supporter.dart';
import 'package:sarca/features/supporter/trial_reminder.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../helpers/fake_notifier.dart';

void main() {
  final now = tz.TZDateTime(tz.UTC, 2026, 12, 1, 10);

  test('em teste e vai renovar: avisa 2 dias antes do fim', () async {
    final n = FakeNotifier();
    final exp = DateTime.utc(2026, 12, 8, 10);
    await syncTrialReminder(
      n,
      Supporter(active: true, inTrial: true, willRenew: true, expiresAt: exp),
      now,
    );
    final s = n.scheduled[kTrialEndingNotifId]!;
    expect(s.at.toUtc(), DateTime.utc(2026, 12, 6, 10));
    expect(s.channel, NotifChannel.supporter);
    expect(s.title, 'Seu teste termina em 2 dias');
    expect(s.body, 'Toque para ver ou cancelar sua assinatura.');
    expect(s.route, '/eu/assinatura');
  });

  test('teste cancelado não avisa', () async {
    final n = FakeNotifier();
    n.scheduled[kTrialEndingNotifId] = (
      id: kTrialEndingNotifId,
      at: now,
      channel: NotifChannel.supporter,
      title: '',
      body: '',
      route: '',
    );
    await syncTrialReminder(
      n,
      Supporter(
        active: true,
        inTrial: true,
        expiresAt: DateTime.utc(2026, 12, 8),
      ),
      now,
    );
    expect(n.scheduled, isEmpty);
  });

  test('aviso que cairia no passado não é agendado', () async {
    final n = FakeNotifier();
    await syncTrialReminder(
      n,
      Supporter(
        active: true,
        inTrial: true,
        willRenew: true,
        expiresAt: DateTime.utc(2026, 12, 2, 10),
      ),
      now,
    );
    expect(n.scheduled, isEmpty);
  });

  test('assinante pago (fora do teste) não recebe aviso', () async {
    final n = FakeNotifier();
    await syncTrialReminder(
      n,
      Supporter(active: true, willRenew: true, expiresAt: DateTime.utc(2027)),
      now,
    );
    expect(n.scheduled, isEmpty);
  });
}
