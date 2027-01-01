import 'package:flutter_test/flutter_test.dart';
import 'package:nimo/staging/customer_documents.dart';

void main() {
  group('Customer document links', () {
    test('accepts secure HTTPS document URLs', () {
      expect(customerDocumentUri('https://files.example.gov.in/form.pdf')?.scheme, 'https');
    });

    test('rejects non-HTTPS and malformed document URLs', () {
      expect(customerDocumentUri('http://files.example.gov.in/form.pdf'), isNull);
      expect(customerDocumentUri('javascript:alert(1)'), isNull);
      expect(customerDocumentUri('not a url'), isNull);
      expect(customerDocumentUri(null), isNull);
    });
  });
}
