import 'dart:js_interop';

@JS('localOffersBilling.status')
external JSPromise<JSString> _status();
@JS('localOffersBilling.checkout')
external JSPromise<JSString> _checkout();
Future<String> readBilling() async => (await _status().toDart).toDart;
Future<String> checkoutBilling() async => (await _checkout().toDart).toDart;
