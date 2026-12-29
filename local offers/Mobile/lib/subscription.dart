import 'package:flutter/foundation.dart';
import 'dart:async';
import 'dart:convert';
import 'billing/billing_transport.dart';

class ShopSubscription {
  static final ValueNotifier<bool> active = ValueNotifier<bool>(false);
}

class CustomerSubscription {
  static final ValueNotifier<bool> active = ValueNotifier<bool>(false);
}

Map<String, dynamic>? billingState;
Timer? _expiryTimer;
void _scheduleExpiry() {
  _expiryTimer?.cancel();
  final s = billingState;
  final expiry = s?['expiresAt'];
  if (s?['active'] != true || expiry is! int) return;
  final remaining = expiry - DateTime.now().millisecondsSinceEpoch;
  if (remaining <= 0) {
    s!['active'] = false;
    if (s['role'] == 'owner') {
      ShopSubscription.active.value = false;
    } else {
      CustomerSubscription.active.value = false;
    }
    return;
  }
  _expiryTimer = Timer(
      Duration(milliseconds: remaining > 86400000 ? 86400000 : remaining),
      _scheduleExpiry);
}

void clearSubscriptions() {
  _expiryTimer?.cancel();
  billingState = null;
  ShopSubscription.active.value = false;
  CustomerSubscription.active.value = false;
}

Map<String, dynamic> acceptBilling(String raw) {
  final value = Map<String, dynamic>.from(jsonDecode(raw) as Map);
  billingState = value;
  _scheduleExpiry();
  if (value['role'] == 'owner') {
    ShopSubscription.active.value = value['active'] == true;
  } else {
    CustomerSubscription.active.value = value['active'] == true;
  }
  return value;
}

Future<Map<String, dynamic>> refreshSubscription() async =>
    acceptBilling(await readBilling());
Future<Map<String, dynamic>> purchaseSubscription() async =>
    acceptBilling(await checkoutBilling());
