/// Parses customer-visible document links. Private R2 storage keys are never URLs.
Uri? customerDocumentUri(String? value) {
  if (value == null || value.trim().isEmpty) return null;
  final uri = Uri.tryParse(value.trim());
  if (uri == null || uri.scheme.toLowerCase() != 'https' || uri.host.isEmpty || uri.userInfo.isNotEmpty) {
    return null;
  }
  return uri;
}
