import 'dart:js_interop';

@JS('localOffersPush.inbox')
external JSPromise<JSString> _inbox();
@JS('localOffersPush.markRead')
external JSPromise<JSAny?> _markRead(JSString ids);
@JS('localOffersPush.offer')
external JSPromise<JSString> _offer(JSString id);

Future<String> readInbox() async => (await _inbox().toDart).toDart;
Future<void> markInboxRead(String ids) async {
  await _markRead(ids.toJS).toDart;
}

Future<String> readNotificationOffer(String id) async =>
    (await _offer(id.toJS).toDart).toDart;
@JS('localOffersPush.enable')
external JSPromise<JSString> _enable();
@JS('localOffersPush.disable')
external JSPromise<JSString> _disable();
Future<String> enablePush() async => (await _enable().toDart).toDart;
Future<String> disablePush() async => (await _disable().toDart).toDart;
