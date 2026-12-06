import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/features/notifications/notifier_port.dart';

void main() {
  test('o plugin de avisos é ligado também com o ajuste do iPhone, sem pedir '
      'permissão logo ao abrir o app', () {
    final s = notifInitSettings();
    expect(s.android, isNotNull);
    expect(s.iOS, isNotNull);
    expect(s.iOS!.requestAlertPermission, isFalse);
    expect(s.iOS!.requestSoundPermission, isFalse);
    expect(s.iOS!.requestBadgePermission, isFalse);
  });

  test(
    'cada aviso tem a versão do iPhone, silenciosa e sem número no ícone',
    () {
      final d = notifDetails(
        channel: NotifChannel.verse,
        channelName: 'Versículo',
        body: 'texto',
      );
      expect(d.android, isNotNull);
      expect(d.iOS, isNotNull);
      expect(d.iOS!.presentSound, isFalse);
      expect(d.iOS!.presentBadge, isFalse);
      expect(d.iOS!.presentAlert, isTrue);
    },
  );
}
