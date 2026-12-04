import 'package:flutter_test/flutter_test.dart';
import 'package:liftlog/domain/duration_format.dart';

void main() {
  test('formats m:ss', () {
    expect(formatMinSec(0), '0:00');
    expect(formatMinSec(45), '0:45');
    expect(formatMinSec(90), '1:30');
    expect(formatMinSec(600), '10:00');
    expect(formatMinSec(-5), '0:00');
  });
}
