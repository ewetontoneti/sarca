import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/features/listen/speaker.dart';

TtsVoice v(String name, String locale, {bool net = false, int q = 300}) =>
    TtsVoice(name: name, locale: locale, networkRequired: net, quality: q);

void main() {
  test('pickVoice: prefere pt-BR local de maior qualidade', () {
    final voices = [
      v('br-rede', 'pt-BR', net: true, q: 500),
      v('br-local-ruim', 'pt_BR', q: 200),
      v('br-local', 'pt-BR', q: 400),
      v('pt-local', 'pt-PT', q: 500),
      v('en', 'en-US', q: 500),
    ];
    expect(pickVoice(voices)!.name, 'br-local');
  });

  test('pickVoice: aceita por-BRA e não diferencia maiúsculas', () {
    expect(pickVoice([v('x', 'POR-bra')])!.name, 'x');
  });

  test(
    'pickVoice: mantém a voz escolhida se ainda existir; senão cai na melhor',
    () {
      final voices = [v('a', 'pt-BR', q: 400), v('b', 'pt-BR', q: 300)];
      expect(pickVoice(voices, preferred: 'b')!.name, 'b');
      expect(pickVoice(voices, preferred: 'sumiu')!.name, 'a');
    },
  );

  test('pickVoice: só rede → pt-BR com rede; só pt-PT → pt-PT', () {
    expect(pickVoice([v('r', 'pt-BR', net: true)])!.name, 'r');
    expect(pickVoice([v('p', 'pt-PT')])!.name, 'p');
  });

  test('pickVoice: nenhuma portuguesa → null', () {
    expect(pickVoice([v('en', 'en-US')]), isNull);
    expect(pickVoice(const []), isNull);
  });

  test('ttsRate: 1× → 0.5; 2× → 1.0; 0.5× → 0.25', () {
    expect(ttsRate(1), 0.5);
    expect(ttsRate(2), 1.0);
    expect(ttsRate(0.5), 0.25);
  });

  test('vozes de brincadeira do iPhone (Vovó, Vovô, Shelley...) ficam fora '
      'da lista; as vozes normais ficam', () {
    expect(isNoveltyVoice('Grandma'), isTrue);
    expect(isNoveltyVoice('Grandpa (Português (Brasil))'), isTrue);
    expect(isNoveltyVoice('Shelley'), isTrue);
    expect(isNoveltyVoice('Reed'), isTrue);
    expect(isNoveltyVoice('Eddy'), isTrue);
    expect(isNoveltyVoice('Luciana'), isFalse);
    expect(isNoveltyVoice('Felipe (Melhorada)'), isFalse);
    expect(isNoveltyVoice('pt-br-x-afs-local'), isFalse);
  });
}
