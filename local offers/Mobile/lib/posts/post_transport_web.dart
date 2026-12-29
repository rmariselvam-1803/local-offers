import 'dart:js_interop';

@JS('localOffersPosts.remove')
external JSPromise<JSBoolean> _remove(String id);
Future<void> removePost(String id) async {
  await _remove(id).toDart;
}

@JS('localOffersPosts.ownShop')
external JSPromise<JSString> _ownShop(String? profile);
Future<String> readOwnShop([String? profile]) async =>
    (await _ownShop(profile).toDart).toDart;

@JS('localOffersPosts.followShop')
external JSPromise<JSString> _followShop(String id, bool following);
Future<String> sendShopFollow(String id, bool following) async =>
    (await _followShop(id, following).toDart).toDart;

@JS('localOffersPosts.shop')
external JSPromise<JSString> _shop(String postId);
Future<String> readPostShop(String postId) async =>
    (await _shop(postId).toDart).toDart;

@JS('localOffersPosts.feed')
external JSPromise<JSString> _feed();
@JS('localOffersPosts.publish')
external JSPromise<JSString> _publish(String json);
@JS('localOffersPosts.choose')
external JSPromise<JSString> _choose(int limit);
@JS('localOffersPosts.release')
external void _release(String json);
Future<String> readPosts() async => (await _feed().toDart).toDart;
Future<String> sendPost(String json) async =>
    (await _publish(json).toDart).toDart;
Future<String> pickPhotos(int limit) async =>
    (await _choose(limit).toDart).toDart;
void releasePhotos(String json) => _release(json);

@JS('localOffersPosts.shopLookup')
external JSPromise<JSString> _shopLookup(String path);
Future<String> readShopLookup(String path) async =>
    (await _shopLookup(path).toDart).toDart;
@JS('localOffersPosts.currentLocation')
external JSPromise<JSString> _currentLocation();
Future<String> readCurrentLocation() async =>
    (await _currentLocation().toDart).toDart;

@JS('localOffersPosts.customerRequest')
external JSPromise<JSString> _customerRequest(
    String path, String method, String? photo);
Future<String> requestCustomerProfile(String path, String method,
        [String? photo]) async =>
    (await _customerRequest(path, method, photo).toDart).toDart;
