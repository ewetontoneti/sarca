import 'package:sarca/features/review/review_prompter.dart';

/// Pedido de avaliação falso: conta quantas vezes a loja foi chamada.
class FakeReview implements ReviewPort {
  bool available = true;
  int requests = 0;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<void> requestReview() async => requests++;
}
