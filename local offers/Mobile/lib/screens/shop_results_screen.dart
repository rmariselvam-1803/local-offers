import 'package:flutter/material.dart';

import '../posts/post_repository.dart';
import '../widgets/account_nav_bar.dart';
import '../widgets/home_post_feed.dart';
import '../widgets/post_photo.dart';

void openShopResults(BuildContext context, String query,
    {AccountKind account = AccountKind.customer,
    String mode = 'shop',
    Map<String, dynamic>? location}) {
  Navigator.of(context).push<void>(MaterialPageRoute(
    builder: (_) => ShopResultsScreen(
        query: query, account: account, mode: mode, location: location),
  ));
}

class ShopResultsScreen extends StatefulWidget {
  const ShopResultsScreen({
    super.key,
    required this.query,
    this.account = AccountKind.customer,
    this.mode = 'shop',
    this.location,
  });

  final String query, mode;
  final Map<String, dynamic>? location;
  final AccountKind account;

  @override
  State<ShopResultsScreen> createState() => _ShopResultsScreenState();
}

class _ShopResultsScreenState extends State<ShopResultsScreen> {
  late final _query = TextEditingController(text: widget.query);
  late String _submitted = widget.query;
  late var _results = _load();

  Future<Map<String, dynamic>> _load() => widget.location == null
      ? searchRegisteredShops(_submitted, widget.mode)
      : findNearbyShops(widget.location!);

  void _search(String text) {
    final query = text.trim();
    if (query.isEmpty) return;
    setState(() {
      _submitted = query;
      _results = searchRegisteredShops(query, widget.mode);
    });
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeData(
      useMaterial3: true,
      fontFamily: 'Poppins',
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFFD71945),
        surface: Colors.white,
        onSurface: const Color(0xFF181820),
        onSurfaceVariant: const Color(0xFF50525F),
      ),
      listTileTheme: const ListTileThemeData(
        titleTextStyle: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: Color(0xFF181820),
        ),
      ),
    );
    return Theme(
      data: theme,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: const Color(0xFF17141C),
          foregroundColor: Colors.white,
          title:
              Text(widget.location == null ? 'Search results' : 'Nearby shops'),
        ),
        bottomNavigationBar: AccountNavBar(
          account: widget.account,
          onHome: () => popToHome(context, widget.account),
        ),
        body: Column(
          children: [
            if (widget.location != null)
              const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Within 15 km · Nearest first'))
            else
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: _query,
                  textInputAction: TextInputAction.search,
                  onSubmitted: _search,
                  decoration: InputDecoration(
                    labelText: 'Search',
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      tooltip: 'Search',
                      icon: const Icon(Icons.search),
                      onPressed: () => _search(_query.text),
                    ),
                  ),
                ),
              ),
            Expanded(
              child: FutureBuilder<Map<String, dynamic>>(
                future: _results,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: TextButton(
                        onPressed: () => setState(() => _results = _load()),
                        child: const Text('Could not load results. Retry'),
                      ),
                    );
                  }
                  final shops = (snapshot.data!['shops'] as List)
                      .cast<Map<String, dynamic>>();
                  final posts = (snapshot.data!['posts'] as List)
                      .cast<Map<String, dynamic>>();
                  if (shops.isEmpty && posts.isEmpty) {
                    return Center(
                        child: Text(widget.location == null
                            ? 'No matches for “$_submitted”'
                            : 'No shops with a saved pin within 15 km.'));
                  }
                  return ListView(
                    children: [
                      for (final shop in shops)
                        ListTile(
                          leading: _thumbnail(shop['avatarUrl'] as String?),
                          title: Text(shop['name'] as String),
                          subtitle: Text([
                            shop['category'],
                            shop['area'],
                            if (shop['distanceKm'] case final num distance)
                              '${distance.toStringAsFixed(1)} km',
                          ]
                              .whereType<String>()
                              .where((value) => value.isNotEmpty)
                              .join(' · ')),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () =>
                              openRegisteredShop(context, shop['id'] as String),
                        ),
                      for (final post in posts)
                        ListTile(
                          leading: _thumbnail(
                              (post['images'] as List).firstOrNull as String?),
                          title: Text(post['title'] as String),
                          subtitle: Text(post['shop'] as String),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => openStoredPost(context, post),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _thumbnail(String? image) => image == null
      ? const CircleAvatar(child: Icon(Icons.storefront_outlined))
      : ClipOval(child: PostPhoto(image, width: 40, height: 40));
}
