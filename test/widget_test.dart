import 'package:flutter_test/flutter_test.dart';
import 'package:shubh_kariy/models/app_models.dart';
import 'package:shubh_kariy/services/safety_filter.dart';

void main() {
  test('AI safety filter blocks Indian phone numbers and contact handles', () {
    expect(
      SafetyFilter.checkMessage('mera number 9876543210 hai', AppLang.hi)
          .isBlocked,
      isTrue,
    );
    expect(
      SafetyFilter.checkMessage('call me 98 765 43210', AppLang.en).isBlocked,
      isTrue,
    );
    expect(
      SafetyFilter.checkMessage('ping me on whatsapp please', AppLang.en)
          .isBlocked,
      isTrue,
    );
    expect(
      SafetyFilter.checkMessage('insta id @demo_user', AppLang.en).isBlocked,
      isTrue,
    );
    expect(
      SafetyFilter.checkMessage(
              'nau aath saat che paanch char teen do ek', AppLang.hi)
          .isBlocked,
      isTrue,
    );
    expect(
      SafetyFilter.checkMessage(
              'Namaste! 3 Neem ke podhe Central Park me lagane hain.', AppLang.hi)
          .isBlocked,
      isFalse,
    );
  });
}
