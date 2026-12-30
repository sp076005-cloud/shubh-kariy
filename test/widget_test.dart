import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shubh_kariy/models/app_models.dart';
import 'package:shubh_kariy/services/app_state.dart';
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

  group('Phase 1 Owner, Support QR & Donation Feedback Security', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('First account is single Owner; second account cannot become Owner',
        () async {
      final state = AppState();
      await state.init();

      final owner = await state.registerAndLogin(
        name: 'App Owner',
        handle: '@owner',
        phone: '+919999999991',
        city: 'Jaipur',
        bio: 'Founder bio',
        ownerPinIfFirstAccount: '2468',
      );
      expect(owner.isOwner, isTrue);
      expect(state.isOwner, isTrue);

      await state.logout();

      final normalUser = await state.registerAndLogin(
        name: 'Normal User',
        handle: '@normal_user',
        phone: '+919999999992',
        city: 'Indore',
        bio: 'User bio',
      );
      expect(normalUser.isOwner, isFalse);
      expect(state.isOwner, isFalse);
    });

    test('Support QR & Owner profile reject locked or non-Owner updates',
        () async {
      final state = AppState();
      await state.init();

      final owner = await state.registerAndLogin(
        name: 'Owner One',
        handle: '@owner1',
        email: 'owner@shubhkariy.app',
        city: 'Jaipur',
        bio: 'Original Owner Bio',
        ownerPinIfFirstAccount: '1357',
      );

      // Owner cannot update Support QR or Owner profile without unlock
      final lockedQrUpdate = await state.updateSupportQr(
        upiId: 'hacker@upi',
        payeeName: 'Fake',
        ownerUnlocked: false,
      );
      expect(lockedQrUpdate, isFalse);
      expect(state.supportUpiId, equals('shubhkariy.support@upi'));

      final lockedProfileUpdate = await state.updateProfile(
        name: 'Changed',
        handle: '@owner1',
        city: 'Delhi',
        bio: 'Hacked Bio',
        ownerUnlocked: false,
      );
      expect(lockedProfileUpdate, isFalse);
      expect(state.userBio, equals('Original Owner Bio'));

      // Unlocked Owner CAN update Support QR
      final unlockedQrUpdate = await state.updateSupportQr(
        upiId: 'shubh.official@ybl',
        payeeName: 'Shubh Kariy Official',
        ownerUnlocked: true,
      );
      expect(unlockedQrUpdate, isTrue);
      expect(state.supportUpiId, equals('shubh.official@ybl'));

      // Switch to normal user -> cannot edit Support QR or view private feedback
      await state.logout();
      await state.registerAndLogin(
        name: 'Second User',
        handle: '@user2',
        email: 'user2@example.com',
        city: 'Pune',
        bio: 'Kindness lover',
      );

      final userAttemptQr = await state.updateSupportQr(
        upiId: 'user2@upi',
        payeeName: 'User 2',
        ownerUnlocked: true, // even if true is passed, backend guard blocks it
      );
      expect(userAttemptQr, isFalse);
      expect(state.supportUpiId, equals('shubh.official@ybl'));

      // Submit donation feedback (capped at 200 chars, private to Owner)
      final longMsg = 'A' * 250;
      final saved = await state.submitDonationFeedback(
        message: longMsg,
        isAnonymous: true,
      );
      expect(saved, isTrue);
      expect(state.userBio, equals('Kindness lover')); // Not posted to bio
      expect(state.getOwnerDonationFeedbacks(ownerUnlocked: true), isEmpty);

      // Login back as Owner -> unlocked Owner sees feedback (max 200 chars)
      await state.loginExistingAccount(owner);
      final ownerInbox = state.getOwnerDonationFeedbacks(ownerUnlocked: true);
      expect(ownerInbox.length, equals(1));
      expect(ownerInbox.first.message.length, equals(200));
      expect(ownerInbox.first.isAnonymous, isTrue);
      expect(ownerInbox.first.senderName, isNull);

      // PIN verification check
      expect(await state.securityService.verifyOwnerPin('1357'), isTrue);
      expect(await state.securityService.verifyOwnerPin('0000'), isFalse);
    });
  });
}
