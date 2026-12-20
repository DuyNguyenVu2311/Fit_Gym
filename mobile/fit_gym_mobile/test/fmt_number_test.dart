import 'package:fit_gym_mobile/features/member/progress_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('fmtNumber formats Vietnamese thousands separator and decimal comma', () {
    expect(fmtNumber(10880.3), '10.880,3');
    expect(fmtNumber(920), '920');
    expect(fmtNumber(1500), '1.500');
    expect(fmtNumber(0.5), '0,5');
    expect(fmtNumber(-1500.5), '-1.500,5');
  });
}
