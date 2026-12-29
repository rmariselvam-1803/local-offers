Future<String> enablePush() async => 'Push notifications require the web app.';
Future<String> disablePush() async => 'Notifications disabled.';
Future<String> readInbox() async => '[]';
Future<void> markInboxRead(String ids) async {}
Future<String> readNotificationOffer(String id) async =>
    throw UnsupportedError('Offer unavailable');
