/// Chave do conteúdo do dia ('MM-DD') pela data LOCAL do aparelho: todos
/// leem o mesmo devocional no mesmo dia do calendário.
String contentDayKey(DateTime local) =>
    '${_two(local.month)}-${_two(local.day)}';

/// As 366 chaves do ano (com 02-29), em ordem.
List<String> allContentDayKeys() => [
  // 2024 é bissexto: serve só para gerar as 366 datas.
  for (
    var d = DateTime.utc(2024, 1, 1);
    d.year == 2024;
    d = d.add(const Duration(days: 1))
  )
    contentDayKey(d),
];

String _two(int n) => n.toString().padLeft(2, '0');
