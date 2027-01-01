String customerText(String language, {required String mr, required String hi, required String en}) {
  switch (language) {
    case 'हिंदी': return hi;
    case 'English': return en;
    default: return mr;
  }
}

/// Reads titleMr/titleHi/titleEn-style fields and falls back to the original field.
String customerContentText(Map<String, dynamic> payload, String field, String language) {
  final suffix = language == 'हिंदी' ? 'Hi' : language == 'English' ? 'En' : 'Mr';
  final translated = payload['$field$suffix']?.toString().trim() ?? '';
  if (translated.isNotEmpty) return translated;
  return payload[field]?.toString() ?? '';
}
