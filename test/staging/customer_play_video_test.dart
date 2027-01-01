import 'package:flutter_test/flutter_test.dart';
import 'package:nimo/staging/customer_play_video.dart';

void main() {
  group('Play video links', () {
    test('accepts only safe HTTPS URLs', () {
      expect(customerPlayVideoUri('https://cdn.example.gov.in/clip.mp4')?.scheme, 'https');
      expect(customerPlayVideoUri('http://cdn.example.gov.in/clip.mp4'), isNull);
      expect(customerPlayVideoUri('javascript:alert(1)'), isNull);
      expect(customerPlayVideoUri('https://user:pass@example.com/clip.mp4'), isNull);
      expect(customerPlayVideoUri(null), isNull);
    });
  });
}
