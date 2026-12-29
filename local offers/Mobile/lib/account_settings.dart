import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'settings_storage.dart';
import 'widgets/account_nav_bar.dart';

class AccountSettings extends ChangeNotifier {
  AccountSettings(this.account) {
    try {
      final saved = _readSaved();
      if (saved != null) {
        _data.addAll(Map<String, dynamic>.from(jsonDecode(saved) as Map));
      }
    } catch (_) {
      // Unavailable storage must not prevent the profile from opening.
    }
  }

  final AccountKind account;
  String? _identity, _googleName, _googleEmail, _identityPhone;
  final _data = <String, dynamic>{};
  String get _key =>
      'local-offers.settings.${_identity ?? 'demo'}.${account.name}';
  String? _readSaved() =>
      readSetting(_key) ??
      (_identity == null
          ? readSetting('local-offers.settings.${account.name}')
          : null);
  void bindIdentity(String? id, {String? name, String? email, String? phone}) {
    _identity = id;
    _googleName = name;
    _googleEmail = email;
    _identityPhone = phone;
    _data.clear();
    try {
      final saved = _readSaved();
      if (saved != null) {
        _data.addAll(Map<String, dynamic>.from(jsonDecode(saved) as Map));
      }
    } catch (_) {/* A blocked local store must not block sign-in. */}
    notifyListeners();
  }

  String get name =>
      _data['name'] as String? ??
      _googleName ??
      (account == AccountKind.customer ? 'Veera Kumar' : 'Alfa Textiles');
  String get phone =>
      _data['phone'] as String? ??
      _identityPhone ??
      (_identity == null ? '+91 98765 43210' : '');
  String get email =>
      _data['email'] as String? ??
      _googleEmail ??
      (account == AccountKind.customer ? 'veera@gmail.com' : '');
  String get city => _data['city'] as String? ?? 'Thoothukudi';
  String get area => _data['area'] as String? ?? 'Palayamkottai';
  String get report => _data['report'] as String? ?? '';
  bool enabled(String key, {bool fallback = true}) =>
      _data[key] as bool? ?? fallback;

  // Commit only after storage succeeds, so the UI never claims a failed save worked.
  void save(Map<String, dynamic> changes) {
    final next = {..._data, ...changes};
    writeSetting(_key, jsonEncode(next));
    _data
      ..clear()
      ..addAll(next);
    notifyListeners();
  }

  void delete() {
    removeSetting(_key);
    if (_identity == null) {
      removeSetting('local-offers.settings.${account.name}');
    }
    _data.clear();
    notifyListeners();
  }
}

final customerSettings = AccountSettings(AccountKind.customer);
final ownerSettings = AccountSettings(AccountKind.owner);
AccountSettings settingsFor(AccountKind account) =>
    account == AccountKind.customer ? customerSettings : ownerSettings;
