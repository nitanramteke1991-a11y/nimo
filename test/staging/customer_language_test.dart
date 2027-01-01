import 'package:flutter_test/flutter_test.dart';
import 'package:nimo/staging/customer_language.dart';

void main() {
  group('Customer language selection', () {
    test('uses Marathi, Hindi and English labels for the selected language', () {
      expect(customerText('मराठी', mr: 'मुख्यपृष्ठ', hi: 'होम', en: 'Home'), 'मुख्यपृष्ठ');
      expect(customerText('हिंदी', mr: 'मुख्यपृष्ठ', hi: 'होम', en: 'Home'), 'होम');
      expect(customerText('English', mr: 'मुख्यपृष्ठ', hi: 'होम', en: 'Home'), 'Home');
    });

    test('uses translated content when available and falls back to the source field', () {
      final content = <String, dynamic>{
        'title': 'शेतकरी योजना',
        'titleHi': 'किसान योजना',
        'titleEn': 'Farmer Scheme',
      };
      expect(customerContentText(content, 'title', 'हिंदी'), 'किसान योजना');
      expect(customerContentText(content, 'title', 'English'), 'Farmer Scheme');
      expect(customerContentText(content, 'description', 'English'), '');
    });
  });
}
