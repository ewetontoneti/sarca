import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../l10n/app_localizations.dart';

/// Canais de notificação.
abstract final class NotifChannel {
  static const verse = 'verse';
  static const devotional = 'devotional';
  static const supporter = 'supporter';
  static const prayer = 'prayer';
}

/// As notificações do aparelho. Nos testes entra uma versão falsa.
abstract class NotifierPort {
  Future<bool> requestPermission();
  Future<bool> permissionGranted();
  Future<void> cancelAll();
  Future<void> cancel(int id);
  Future<void> schedule({
    required int id,
    required tz.TZDateTime at,
    required String channel,
    required String title,
    required String body,
    required String route,
  });

  /// A rota da notificação que abriu o app, se foi uma.
  Future<String?> launchRoute();

  /// Rotas das notificações tocadas com o app aberto.
  Stream<String> get taps;
}

/// Ajustes de partida do plugin. No iPhone a permissão NÃO é pedida ao abrir
/// o app: só quando a pessoa liga um aviso (requestPermission).
InitializationSettings notifInitSettings() => const InitializationSettings(
  android: AndroidInitializationSettings('@drawable/ic_stat_sarca'),
  iOS: DarwinInitializationSettings(
    requestAlertPermission: false,
    requestSoundPermission: false,
    requestBadgePermission: false,
  ),
);

/// Como cada aviso aparece: silencioso no Android e no iPhone.
NotificationDetails notifDetails({
  required String channel,
  required String channelName,
  required String body,
}) => NotificationDetails(
  android: AndroidNotificationDetails(
    channel,
    channelName,
    importance: Importance.defaultImportance,
    priority: Priority.defaultPriority,
    playSound: false,
    enableVibration: false,
    styleInformation: BigTextStyleInformation(body),
  ),
  iOS: const DarwinNotificationDetails(
    presentAlert: true,
    presentBanner: true,
    presentList: true,
    presentSound: false,
    presentBadge: false,
  ),
);

/// Notificações locais (Android e iPhone): silenciosas, de importância padrão (nada
/// por cima de outros apps) e com alarme inexato.
class FlutterLocalNotifier implements NotifierPort {
  final _plugin = FlutterLocalNotificationsPlugin();
  final _taps = StreamController<String>.broadcast();
  Future<void>? _ready;

  AppLocalizations get _l => lookupAppLocalizations(const Locale('pt'));

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  IOSFlutterLocalNotificationsPlugin? get _ios => _plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  // Se falhar, a próxima chamada tenta de novo (não guarda o erro).
  Future<void> _init() => _ready ??= _initOnce().catchError((Object e) {
    _ready = null;
    throw e;
  });

  Future<void> _initOnce() async {
    await _plugin.initialize(
      settings: notifInitSettings(),
      onDidReceiveNotificationResponse: (r) {
        final route = r.payload;
        if (route != null && route.isNotEmpty) _taps.add(route);
      },
    );
    for (final (id, name) in [
      (NotifChannel.verse, _l.verseChannel),
      (NotifChannel.devotional, _l.devotionalChannel),
      (NotifChannel.supporter, _l.supporterChannel),
      (NotifChannel.prayer, _l.prayerChannel),
    ]) {
      await _android?.createNotificationChannel(
        AndroidNotificationChannel(
          id,
          name,
          importance: Importance.defaultImportance,
          playSound: false,
          enableVibration: false,
        ),
      );
    }
  }

  @override
  Future<bool> requestPermission() async {
    await _init();
    final ios = _ios;
    if (ios != null) {
      return await ios.requestPermissions(alert: true, sound: true) ?? false;
    }
    return await _android?.requestNotificationsPermission() ?? false;
  }

  @override
  Future<bool> permissionGranted() async {
    await _init();
    final ios = _ios;
    if (ios != null) {
      return (await ios.checkPermissions())?.isEnabled ?? false;
    }
    return await _android?.areNotificationsEnabled() ?? false;
  }

  @override
  Future<void> cancelAll() async {
    await _init();
    await _plugin.cancelAll();
  }

  @override
  Future<void> cancel(int id) async {
    await _init();
    await _plugin.cancel(id: id);
  }

  @override
  Future<void> schedule({
    required int id,
    required tz.TZDateTime at,
    required String channel,
    required String title,
    required String body,
    required String route,
  }) async {
    await _init();
    await _plugin.zonedSchedule(
      id: id,
      scheduledDate: at,
      title: title,
      body: body,
      payload: route,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      notificationDetails: notifDetails(
        channel: channel,
        channelName: channel == NotifChannel.verse
            ? _l.verseChannel
            : _l.devotionalChannel,
        body: body,
      ),
    );
  }

  @override
  Future<String?> launchRoute() async {
    await _init();
    final d = await _plugin.getNotificationAppLaunchDetails();
    if (d == null || !d.didNotificationLaunchApp) return null;
    return d.notificationResponse?.payload;
  }

  @override
  Stream<String> get taps => _taps.stream;
}

final notifierProvider = Provider<NotifierPort>(
  (ref) => FlutterLocalNotifier(),
);

/// Se as notificações estão liberadas no Android. Invalidar depois de pedir
/// a permissão e ao voltar do segundo plano.
final notificationPermissionProvider = FutureProvider<bool>(
  (ref) => ref.watch(notifierProvider).permissionGranted(),
);
