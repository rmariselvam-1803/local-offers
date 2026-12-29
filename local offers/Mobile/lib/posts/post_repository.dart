import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'post_transport.dart';

final publishedPostsVersion = ValueNotifier<int>(0);
Future<void> deletePublishedPost(String id) async {
  await removePost(id);
  publishedPostsVersion.value++;
}

Future<Map<String, dynamic>> fetchOwnShop(
        [Map<String, dynamic>? fields]) async =>
    jsonDecode(await readOwnShop(fields == null ? null : jsonEncode(fields)))
        as Map<String, dynamic>;
Future<Map<String, dynamic>> updateShopFollow(
        String postId, bool following) async =>
    jsonDecode(await sendShopFollow(postId, following)) as Map<String, dynamic>;
Future<Map<String, dynamic>> fetchPostShop(String postId) async =>
    jsonDecode(await readPostShop(postId)) as Map<String, dynamic>;
String newPostRequestId() {
  final random = Random.secure();
  return List.generate(32, (_) => random.nextInt(16).toRadixString(16)).join();
}

Future<List<Map<String, dynamic>>> fetchPublishedPosts() async =>
    (jsonDecode(await readPosts()) as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();
Future<Map<String, dynamic>> publishPost(Map<String, dynamic> post) async {
  final result = Map<String, dynamic>.from(
      jsonDecode(await sendPost(jsonEncode(post))) as Map);
  publishedPostsVersion.value++;
  return result;
}

Future<List<String>> choosePostPhotos(int limit) async =>
    (jsonDecode(await pickPhotos(limit)) as List).cast<String>();
void releasePostPhotos(List<String> photos) =>
    releasePhotos(jsonEncode(photos));

Future<Map<String, dynamic>> searchRegisteredShops(String query, String mode) =>
    _shopLookup(Uri(path: 'search', queryParameters: {'q': query, 'mode': mode})
        .toString());

Future<Map<String, dynamic>> fetchRegisteredShop(String id) async =>
    (await _shopLookup(Uri.encodeComponent(id)))['shop']
        as Map<String, dynamic>;

Future<Map<String, dynamic>> _shopLookup(String path) async =>
    jsonDecode(await readShopLookup(path)) as Map<String, dynamic>;
Future<Map<String, dynamic>> currentShopLocation() async =>
    jsonDecode(await readCurrentLocation()) as Map<String, dynamic>;

Future<Map<String, dynamic>> findNearbyShops(Map<String, dynamic> location) =>
    _shopLookup(Uri(path: 'search', queryParameters: {
      'mode': 'nearby',
      'lat': location['latitude'].toString(),
      'lng': location['longitude'].toString(),
    }).toString());

final customerProfileVersion = ValueNotifier<int>(0);

Future<Map<String, dynamic>> fetchCustomerProfile() async =>
    jsonDecode(await requestCustomerProfile('profile', 'GET'))
        as Map<String, dynamic>;

Future<void> uploadCustomerPhoto(String photo) async {
  await requestCustomerProfile('photo', 'PUT', photo);
  customerProfileVersion.value++;
}

Future<void> saveCustomerPostActivity(
    String id, String kind, bool enabled) async {
  await requestCustomerProfile(
      'posts/${Uri.encodeComponent(id)}/$kind', enabled ? 'PUT' : 'DELETE');
  customerProfileVersion.value++;
}
