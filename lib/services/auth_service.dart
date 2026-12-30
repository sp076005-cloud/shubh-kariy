import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_models.dart';

/// Backend-ready Auth interface.
/// Currently implemented locally with SharedPreferences; can be swapped to
/// Supabase Auth or Firebase Auth without modifying UI screens.
abstract class AuthRepository {
  Future<List<UserAccount>> loadAccounts();
  Future<UserAccount?> loadCurrentAccount();
  Future<String?> loadOwnerAccountId();

  Future<String> requestOtp({String? phone, String? email});
  bool verifyOtp({required String expectedOtp, required String enteredOtp});

  Future<UserAccount?> findByCredential({String? phone, String? email});

  Future<UserAccount> registerAccount({
    required String name,
    required String handle,
    String? phone,
    String? email,
    required String city,
    required String bio,
    String? localAvatarPath,
    bool wantsHelperAccount = false,
  });

  Future<UserAccount> loginAccount(UserAccount account);

  Future<UserAccount> updateAccount(
    UserAccount updated, {
    required bool callerIsOwner,
  });

  Future<void> logout();

  Future<void> deleteAccount(String accountId, {required bool callerIsOwner});
}

class LocalAuthRepository implements AuthRepository {
  static const String _kAccounts = 'shubh_accounts_v1';
  static const String _kCurrentUserId = 'shubh_current_user_id_v1';
  static const String _kOwnerAccountId = 'shubh_single_owner_id_v1';

  /// Optional fixed Owner credential. If null, the VERY FIRST registered
  /// account permanently becomes the single Owner.
  static const String? fixedOwnerPhone = null;
  static const String? fixedOwnerEmail = null;

  @override
  Future<List<UserAccount>> loadAccounts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kAccounts);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((e) => UserAccount.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  @override
  Future<String?> loadOwnerAccountId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kOwnerAccountId);
  }

  @override
  Future<UserAccount?> loadCurrentAccount() async {
    final prefs = await SharedPreferences.getInstance();
    final currentId = prefs.getString(_kCurrentUserId);
    if (currentId == null || currentId.isEmpty) return null;
    final accounts = await loadAccounts();
    for (final acc in accounts) {
      if (acc.id == currentId) return acc;
    }
    return null;
  }

  @override
  Future<String> requestOtp({String? phone, String? email}) async {
    // Simulated 6-digit OTP for local Phase 1 build (ready for Firebase/Supabase SMS OTP).
    final rng = Random.secure();
    final code = 100000 + rng.nextInt(900000);
    return code.toString();
  }

  @override
  bool verifyOtp({required String expectedOtp, required String enteredOtp}) {
    final cleanEntered = enteredOtp.trim();
    if (cleanEntered.isEmpty) return false;
    return cleanEntered == expectedOtp.trim();
  }

  @override
  Future<UserAccount?> findByCredential({String? phone, String? email}) async {
    final normPhone = _normalizePhone(phone);
    final normEmail = _normalizeEmail(email);
    final accounts = await loadAccounts();
    for (final acc in accounts) {
      if (normPhone != null &&
          acc.phone != null &&
          _normalizePhone(acc.phone) == normPhone) {
        return acc;
      }
      if (normEmail != null &&
          acc.email != null &&
          _normalizeEmail(acc.email) == normEmail) {
        return acc;
      }
    }
    return null;
  }

  @override
  Future<UserAccount> registerAccount({
    required String name,
    required String handle,
    String? phone,
    String? email,
    required String city,
    required String bio,
    String? localAvatarPath,
    bool wantsHelperAccount = false,
  }) async {
    final normPhone = _normalizePhone(phone);
    final normEmail = _normalizeEmail(email);
    if (normPhone == null && normEmail == null) {
      throw ArgumentError('Phone or email is required.');
    }

    final existing = await findByCredential(phone: normPhone, email: normEmail);
    if (existing != null) {
      throw StateError('An account with this phone or email already exists.');
    }

    final prefs = await SharedPreferences.getInstance();
    final accounts = await loadAccounts();
    final existingOwnerId = prefs.getString(_kOwnerAccountId);

    final bool matchesFixedOwner =
        (fixedOwnerPhone != null && normPhone == _normalizePhone(fixedOwnerPhone)) ||
            (fixedOwnerEmail != null &&
                normEmail == _normalizeEmail(fixedOwnerEmail));

    // HARD SECURITY RULE: Only ONE Owner can ever exist.
    // Either matches fixed credential OR is the very first registered account.
    final bool shouldBeOwner = existingOwnerId == null &&
        accounts.isEmpty &&
        ((fixedOwnerPhone == null && fixedOwnerEmail == null) ||
            matchesFixedOwner);

    final cleanHandle = handle.trim().isEmpty
        ? '@shubh_${DateTime.now().millisecondsSinceEpoch % 10000}'
        : (handle.trim().startsWith('@')
            ? handle.trim()
            : '@${handle.trim()}');

    final account = UserAccount(
      id: 'usr_${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim().isEmpty ? 'Shubh Member' : name.trim(),
      handle: cleanHandle,
      phone: normPhone,
      email: normEmail,
      city: city.trim().isEmpty ? 'Jaipur, Rajasthan' : city.trim(),
      bio: bio.trim().isEmpty
          ? 'हर खुशी में नेक कार्य 🌿 | Shubh Kariy'
          : bio.trim(),
      localAvatarPath: localAvatarPath,
      role: shouldBeOwner
          ? AccountRole.owner
          : (wantsHelperAccount ? AccountRole.helper : AccountRole.user),
      createdAtIso: DateTime.now().toIso8601String(),
    );

    final updatedList = [...accounts, account];
    await _saveAccounts(updatedList);
    if (shouldBeOwner) {
      await prefs.setString(_kOwnerAccountId, account.id);
    }
    await prefs.setString(_kCurrentUserId, account.id);
    return account;
  }

  @override
  Future<UserAccount> loginAccount(UserAccount account) async {
    final prefs = await SharedPreferences.getInstance();
    final ownerId = prefs.getString(_kOwnerAccountId);
    // Ensure role cannot be spoofed: only stored ownerId holds AccountRole.owner
    final enforcedRole = account.id == ownerId
        ? AccountRole.owner
        : (account.role == AccountRole.owner ? AccountRole.user : account.role);
    final sanitized = account.copyWith(role: enforcedRole);
    await prefs.setString(_kCurrentUserId, sanitized.id);
    return sanitized;
  }

  @override
  Future<UserAccount> updateAccount(
    UserAccount updated, {
    required bool callerIsOwner,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final ownerId = prefs.getString(_kOwnerAccountId);
    final accounts = await loadAccounts();

    // Prevent non-owners from ever altering the Owner's account or elevating roles.
    if (updated.id == ownerId && !callerIsOwner) {
      throw StateError('Unauthorized: Cannot modify Owner profile.');
    }

    final enforcedRole = updated.id == ownerId
        ? AccountRole.owner
        : (updated.role == AccountRole.owner ? AccountRole.user : updated.role);
    final safeAccount = updated.copyWith(role: enforcedRole);

    final next = accounts
        .map((a) => a.id == safeAccount.id ? safeAccount : a)
        .toList();
    await _saveAccounts(next);
    return safeAccount;
  }

  @override
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kCurrentUserId);
  }

  @override
  Future<void> deleteAccount(
    String accountId, {
    required bool callerIsOwner,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final ownerId = prefs.getString(_kOwnerAccountId);
    if (accountId == ownerId && !callerIsOwner) {
      throw StateError('Unauthorized: Only Owner can delete Owner account.');
    }
    final accounts = await loadAccounts();
    final remaining = accounts.where((a) => a.id != accountId).toList();
    await _saveAccounts(remaining);
    if (accountId == ownerId) {
      await prefs.remove(_kOwnerAccountId);
    }
    if (prefs.getString(_kCurrentUserId) == accountId) {
      await prefs.remove(_kCurrentUserId);
    }
  }

  Future<void> _saveAccounts(List<UserAccount> accounts) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(accounts.map((a) => a.toJson()).toList());
    await prefs.setString(_kAccounts, encoded);
  }

  String? _normalizePhone(String? raw) {
    if (raw == null) return null;
    final digits = raw.replaceAll(RegExp(r'[^0-9+]'), '');
    return digits.isEmpty ? null : digits;
  }

  String? _normalizeEmail(String? raw) {
    if (raw == null) return null;
    final clean = raw.trim().toLowerCase();
    return clean.isEmpty ? null : clean;
  }
}
