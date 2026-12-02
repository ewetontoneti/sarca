import 'dart:async';

import 'package:sarca/features/notifications/notifier_port.dart';
import 'package:timezone/timezone.dart' as tz;

typedef Scheduled = ({
  int id,
  tz.TZDateTime at,
  String channel,
  String title,
  String body,
  String route,
});

/// Notificações falsas: guardam o que foi agendado.
class FakeNotifier implements NotifierPort {
  FakeNotifier({this.granted = true, this.grantOnRequest = true});

  bool granted;
  bool grantOnRequest;
  int permissionRequests = 0;
  String? launch;
  final scheduled = <int, Scheduled>{};
  final _taps = StreamController<String>.broadcast();

  void tap(String route) => _taps.add(route);

  List<Scheduled> inChannel(String c) =>
      (scheduled.values.where((s) => s.channel == c).toList()
        ..sort((a, b) => a.at.compareTo(b.at)));

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    if (grantOnRequest) granted = true;
    return granted;
  }

  @override
  Future<bool> permissionGranted() async => granted;

  @override
  Future<void> cancelAll() async => scheduled.clear();

  @override
  Future<void> cancel(int id) async => scheduled.remove(id);

  @override
  Future<void> schedule({
    required int id,
    required tz.TZDateTime at,
    required String channel,
    required String title,
    required String body,
    required String route,
  }) async => scheduled[id] = (
    id: id,
    at: at,
    channel: channel,
    title: title,
    body: body,
    route: route,
  );

  @override
  Future<String?> launchRoute() async => launch;

  @override
  Stream<String> get taps => _taps.stream;
}
