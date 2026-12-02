import 'dart:async';

import 'package:sarca/features/widget/home_widget_port.dart';

/// Widget falso: guarda o que foi gravado.
class FakeHomeWidget implements HomeWidgetPort {
  FakeHomeWidget({this.launched = false});

  bool launched;
  final data = <String, String>{};
  int refreshes = 0;
  final _opened = StreamController<void>.broadcast();

  void tap() => _opened.add(null);

  @override
  Future<void> save(Map<String, String?> values) async {
    values.forEach((k, v) => v == null ? data.remove(k) : data[k] = v);
  }

  @override
  Future<void> refresh() async => refreshes++;

  @override
  Stream<void> get opened => _opened.stream;

  @override
  Future<bool> launchedFromWidget() async => launched;
}
