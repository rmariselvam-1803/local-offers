Future<String> readPosts() async => '[]';
Future<void> removePost(String id) async =>
    throw UnsupportedError('Deleting posts requires the web app.');
Future<String> readOwnShop([String? profile]) async =>
    throw UnsupportedError('Shop profile editing requires the web app.');
Future<String> sendShopFollow(String id, bool following) async =>
    throw UnsupportedError('Following shops requires the web app.');
Future<String> readPostShop(String postId) async =>
    throw UnsupportedError('Shop profiles require the web app.');
Future<String> sendPost(String json) async =>
    throw Exception('Publish posts from the web app.');
Future<String> pickPhotos(int limit) async => '[]';
void releasePhotos(String json) {}

Future<String> readShopLookup(String path) async =>
    throw UnsupportedError('Shop search requires the web app.');
Future<String> readCurrentLocation() async =>
    throw UnsupportedError('Location is available in the web app.');

Future<String> requestCustomerProfile(String path, String method,
        [String? photo]) async =>
    throw UnsupportedError('Customer profiles require the web app.');
