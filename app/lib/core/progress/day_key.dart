/// Chave do dia: a data **local** do momento do evento, 'AAAA-MM-DD'.
/// Guardada como texto, uma mudança de fuso nunca reescreve o histórico.
String dayKey(DateTime localTime) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${localTime.year.toString().padLeft(4, '0')}-'
      '${two(localTime.month)}-${two(localTime.day)}';
}

/// Data da chave, à meia-noite UTC (somar dias em UTC não sofre com horário de verão).
DateTime dayFromKey(String key) {
  final d = DateTime.parse(key);
  return DateTime.utc(d.year, d.month, d.day);
}

/// Data válida da chave, ou null se a chave for inválida.
DateTime? tryDayFromKey(String key) {
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(key)) return null;
  try {
    return dayFromKey(key);
  } on FormatException {
    return null;
  }
}

/// Segunda-feira da semana do dia.
DateTime weekStart(DateTime day) => DateTime.utc(
  day.year,
  day.month,
  day.day,
).subtract(Duration(days: day.weekday - 1));
