import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:home_widget/home_widget.dart';

/// Nome completo do receptor Kotlin do widget da tela inicial.
const kVerseWidgetProvider = 'app.sarca.biblia.VerseWidgetProvider';

/// Ponte com o widget da tela inicial (o quadradinho do versículo do dia).
abstract class HomeWidgetPort {
  /// Grava os textos que o widget lê. Valor null apaga a chave.
  Future<void> save(Map<String, String?> data);

  /// Pede ao Android para redesenhar o widget.
  Future<void> refresh();

  /// Toques no widget com o app já aberto.
  Stream<void> get opened;

  /// Se o app foi aberto agora por um toque no widget.
  Future<bool> launchedFromWidget();
}

class RealHomeWidget implements HomeWidgetPort {
  @override
  Future<void> save(Map<String, String?> data) async {
    for (final e in data.entries) {
      await HomeWidget.saveWidgetData<String>(e.key, e.value);
    }
  }

  @override
  Future<void> refresh() =>
      HomeWidget.updateWidget(qualifiedAndroidName: kVerseWidgetProvider);

  @override
  Stream<void> get opened =>
      HomeWidget.widgetClicked.where((uri) => uri != null);

  @override
  Future<bool> launchedFromWidget() async =>
      await HomeWidget.initiallyLaunchedFromHomeWidget() != null;
}

final homeWidgetProvider = Provider<HomeWidgetPort>((ref) => RealHomeWidget());
