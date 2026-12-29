import 'dart:math' as math;
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../post_actions.dart';
import 'account_nav_bar.dart';
import 'post_sound_button.dart';
import 'post_photo.dart';
import '../posts/post_repository.dart';
import '../auth/auth_session.dart';
import '../settings_storage.dart';
import '../screens/shop_profile_editor.dart';

final _shopFollows = <String, _ShopFollow>{};

String formatPostPrice(String price) =>
    RegExp(r'^\d+(?:,\d+)*(?:\.\d+)?$').hasMatch(price) ? '₹$price' : price;

class _ShopFollow extends ValueNotifier<bool> {
  _ShopFollow(this.storageKey) : super(readSetting(storageKey) == 'true');
  final String storageKey;
  bool updating = false;
  void toggle() {
    writeSetting(storageKey, (!value).toString());
    value = !value;
  }
}

_ShopFollow _followFor(String shop) {
  final identity = currentAuthSession?['user']?['id'] ?? 'demo';
  final key = 'local-offers.follow.$identity.${Uri.encodeComponent(shop)}';
  return _shopFollows.putIfAbsent(key, () => _ShopFollow(key));
}

class HomeFeedPost {
  HomeFeedPost(
      {required this.id,
      required this.shop,
      required this.title,
      required this.image,
      this.canDelete = false,
      this.shopKey,
      this.shopAvatarUrl,
      this.original = false,
      this.remote = false,
      this.images = const [],
      this.audioUrl,
      this.details = '',
      this.category = '',
      this.price = '',
      this.period = '',
      this.createdAt = 0});
  final String id, shop, title, image;
  final String? shopKey;
  String? shopAvatarUrl;
  final bool canDelete;
  final bool original;
  final bool remote;
  final List<String> images;
  final String? audioUrl;
  final String details, category, price, period;
  final int createdAt;
  factory HomeFeedPost.fromJson(Map<String, dynamic> row) {
    final images = (row['images'] as List).cast<String>();
    final post = HomeFeedPost(
        id: row['id'] as String,
        canDelete: row['canDelete'] == true,
        shopKey: row['shopKey'] as String?,
        shopAvatarUrl: row['shopAvatarUrl'] as String?,
        shop: row['shop'] as String,
        title: row['title'] as String,
        image: images.first,
        remote: true,
        images: images,
        audioUrl: (row['music'] as Map?)?['url'] as String?,
        details: row['details'] as String,
        category: row['category'] as String,
        price: row['showPrice'] == true ? row['price'] as String : '',
        period: row['showPeriod'] == true
            ? '${row['startDate']} – ${row['endDate']}'
            : '',
        createdAt: row['createdAt'] as int)
      ..liked.value = row['liked'] == true
      ..saved.value = row['saved'] == true
      ..likes.value = row['liked'] == true ? 1 : 0
      ..shares.value = 0;
    post.syncFollow(row['following']);
    return post;
  }
  final liked = ValueNotifier<bool>(false);
  final saved = ValueNotifier<bool>(false);
  final likes = ValueNotifier<int>(36);
  final comments = ValueNotifier<List<String>>([]);
  final shares = ValueNotifier<int>(4);
  final muted = ValueNotifier<bool>(true);
  final _pendingActivity = <String>{};

  Future<void> toggleActivity(BuildContext context, String kind) async {
    if (!_pendingActivity.add(kind)) return;
    final state = kind == 'liked' ? liked : saved;
    final enabled = !state.value;
    try {
      if (remote && currentAuthSession?['role'] == 'customer') {
        await saveCustomerPostActivity(id, kind, enabled);
      }
      state.value = enabled;
      if (kind == 'liked') likes.value += enabled ? 1 : -1;
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Could not update this offer. Try again.')),
        );
      }
    } finally {
      _pendingActivity.remove(kind);
    }
  }

  _ShopFollow get following => _followFor(shopKey ?? shop);
  void syncFollow(Object? value) {
    final state = following;
    if (value is bool && !state.updating) state.value = value;
  }
}

void openStoredPost(BuildContext context, Map<String, dynamic> row) {
  Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => _SinglePostScreen(
          post: HomeFeedPost.fromJson(row),
          originalBuilder: (_) => const SizedBox())));
}

void _openPostShop(BuildContext context, HomeFeedPost post) {
  _openShopPage(context, post);
}

Future<void> openOwnShopProfile(BuildContext context) =>
    _openShopPage(context, null);

Future<void> openRegisteredShop(BuildContext context, String id) =>
    _openShopPage(context, null, shopId: id);

Future<void> _openShopPage(BuildContext context, HomeFeedPost? post,
    {String? shopId}) async {
  await Navigator.of(context).push<void>(MaterialPageRoute(
    builder: (_) => Theme(
      data: ThemeData(
        useMaterial3: true,
        fontFamily: 'Poppins',
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFFF2D55)),
        scaffoldBackgroundColor: Colors.white,
      ),
      child: _PostShopProfile(post: post, shopId: shopId),
    ),
  ));
}

class _PostShopProfile extends StatefulWidget {
  const _PostShopProfile({required this.post, this.shopId});
  final String? shopId;
  final HomeFeedPost? post;

  @override
  State<_PostShopProfile> createState() => _PostShopProfileState();
}

class _PostShopProfileState extends State<_PostShopProfile> {
  late Future<Map<String, dynamic>> _profile = _load();
  int _tab = 0;

  Future<Map<String, dynamic>> _load() async {
    final post = widget.post;
    if (post == null || post.remote) {
      final profile = widget.shopId != null
          ? await fetchRegisteredShop(widget.shopId!)
          : post == null
              ? await fetchOwnShop()
              : await fetchPostShop(post.id);
      post?.syncFollow(profile['following']);
      profile['posts'] = (profile['posts'] as List)
          .map((row) => post != null && row['id'] == post.id
              ? post
              : HomeFeedPost.fromJson(row as Map<String, dynamic>))
          .toList();
      return profile;
    }
    return {
      'name': post.shop,
      'category': post.category,
      'area': '',
      'posts': [post]
    };
  }

  Future<void> _openOffer(HomeFeedPost post) async {
    final version = publishedPostsVersion.value;
    await Navigator.of(context).push<void>(MaterialPageRoute(
      builder: (_) => _SinglePostScreen(
        post: post,
        originalBuilder: (_) => const SizedBox(),
      ),
    ));
    if (mounted && version != publishedPostsVersion.value) {
      setState(() => _profile = _load());
    }
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        leading: const Center(
          child: CircleAvatar(
            backgroundColor: Colors.white,
            foregroundColor: Color(0xFF1A1A1A),
            child: BackButton(),
          ),
        ),
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _profile,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData) {
            return Center(
              child: OutlinedButton(
                onPressed: () => setState(() => _profile = _load()),
                child: const Text('Could not load this shop. Retry'),
              ),
            );
          }
          final profile = snapshot.data!;
          final name = (profile['name'] as String).isEmpty
              ? 'Your shop'
              : profile['name'] as String;
          final category = profile['category'] as String;
          final area = profile['area'] as String;
          final posts = profile['posts'] as List<HomeFeedPost>;
          final banner = profile['bannerUrl'] as String? ??
              post?.image ??
              (posts.isEmpty ? null : posts.first.image);
          final avatar = profile['avatarUrl'] as String?;
          final description = profile['description'] as String? ?? '';
          return ListView(
            padding: EdgeInsets.zero,
            children: [
              SizedBox(
                height: 164,
                width: double.infinity,
                child: banner == null
                    ? const ColoredBox(color: Color(0xFFFFE4EA))
                    : PostPhoto(banner, width: double.infinity),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 38,
                      backgroundColor: const Color(0xFFFF2D55),
                      foregroundColor: Colors.white,
                      child: avatar == null
                          ? const Icon(Icons.storefront_rounded, size: 33)
                          : ClipOval(
                              child: PostPhoto(avatar, width: 76, height: 76)),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              )),
                          const SizedBox(height: 8),
                          Row(children: [
                            _ProfileStat(
                                profile['postCount'] as int? ?? posts.length,
                                'Posts'),
                            _ProfileStat(
                                profile['followers'] as int? ??
                                    (post?.following.value == true ? 1 : 0),
                                'Followers'),
                            _ProfileStat(profile['followingCount'] as int? ?? 0,
                                'Following'),
                          ]),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (category.isNotEmpty ||
                  area.isNotEmpty ||
                  description.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (category.isNotEmpty || area.isNotEmpty)
                        Text(
                            [category, area]
                                .where((value) => value.isNotEmpty)
                                .join(' · '),
                            style: const TextStyle(
                                color: Color(0xFF5E6573), fontSize: 12)),
                      if (description.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 5),
                          child: Text(description,
                              style:
                                  const TextStyle(fontSize: 13, height: 1.45)),
                        ),
                    ],
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (profile['ownShop'] == true) ...[
                      FilledButton.icon(
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Edit shop'),
                        onPressed: () async {
                          final theme = Theme.of(context);
                          final saved = await Navigator.of(context).push<bool>(
                            MaterialPageRoute(
                                builder: (_) => Theme(
                                    data: theme,
                                    child:
                                        ShopProfileEditor(profile: profile))),
                          );
                          if (saved == true && mounted)
                            setState(() => _profile = _load());
                        },
                      ),
                    ],
                    if (post != null && profile['ownShop'] != true) ...[
                      ValueListenableBuilder<bool>(
                        valueListenable: post.following,
                        builder: (_, following, __) => FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: following
                                ? const Color(0xFFF0F1F4)
                                : const Color(0xFFFF2D55),
                            foregroundColor: following
                                ? const Color(0xFF20232B)
                                : Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8)),
                          ),
                          onPressed: () async {
                            final stats =
                                await _toggleShopFollow(context, post);
                            if (mounted)
                              setState(() {
                                if (stats != null) profile.addAll(stats);
                              });
                          },
                          child: Text(following ? 'Following' : 'Follow'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              DefaultTabController(
                length: 3,
                child: TabBar(
                  labelColor: const Color(0xFFFF2D55),
                  indicatorColor: const Color(0xFFFF2D55),
                  unselectedLabelColor: const Color(0xFF5E6573),
                  onTap: (index) => setState(() => _tab = index),
                  tabs: const [
                    Tab(icon: Icon(Icons.grid_view_rounded), text: 'Posts'),
                    Tab(icon: Icon(Icons.local_offer_outlined), text: 'Offers'),
                    Tab(icon: Icon(Icons.info_outline), text: 'About'),
                  ],
                ),
              ),
              if (_tab == 0)
                GridView.builder(
                  padding: const EdgeInsets.all(4),
                  physics: const NeverScrollableScrollPhysics(),
                  shrinkWrap: true,
                  itemCount: posts.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 4,
                    mainAxisSpacing: 4,
                  ),
                  itemBuilder: (context, index) {
                    final offer = posts[index];
                    return Semantics(
                      button: true,
                      label: offer.title,
                      child: InkWell(
                        onTap: () => _openOffer(offer),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: PostPhoto(offer.image),
                        ),
                      ),
                    );
                  },
                ),
              if (_tab == 1)
                for (final offer in posts)
                  ListTile(
                    leading: const Icon(Icons.local_offer_outlined),
                    title: Text(offer.title),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _openOffer(offer),
                  ),
              if (_tab == 2)
                ListTile(
                  title: Text(name),
                  subtitle: Text([category, area]
                      .where((value) => value.isNotEmpty)
                      .followedBy([
                    if ((profile['description'] as String? ?? '').isNotEmpty)
                      profile['description'] as String,
                  ]).join('\n\n')),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat(this.count, this.label);
  final int count;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('$count',
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            Text(label,
                maxLines: 1,
                style: const TextStyle(fontSize: 10, color: Color(0xFF5E6573))),
          ],
        ),
      );
}

const _feedCategoryWords = <String, String>{
  'Food':
      r'food|restaurants?|cafes?|bakery|bakeries|meals?|snacks?|beverages?|catering',
  'Fashion':
      r'fashion|clothes|clothing|apparel|garments?|textiles?|shirts?|jeans|footwear|shoes|sarees?',
  'Grocery': r'grocery|groceries|supermarkets?|provisions|vegetables?|fruits?',
  'Electronics':
      r'electronics?|mobiles?|phones?|computers?|laptops?|appliances?',
  'Beauty': r'beauty|cosmetics?|salons?|spa|skincare|makeup',
};

String _feedCategory(String category) {
  for (final entry in _feedCategoryWords.entries) {
    if (RegExp(r'\b(?:' + entry.value + r')\b', caseSensitive: false)
        .hasMatch(category)) {
      return entry.key;
    }
  }
  return 'More';
}

class HomePostFeed extends StatefulWidget {
  const HomePostFeed(
      {super.key,
      required this.account,
      required this.originalBuilder,
      this.category = 'All',
      this.loader = fetchPublishedPosts});
  final AccountKind account;
  final String category;
  final Widget Function(VoidCallback onOpen) originalBuilder;
  final Future<List<Map<String, dynamic>>> Function() loader;
  @override
  State<HomePostFeed> createState() => _HomePostFeedState();
}

class _HomePostFeedState extends State<HomePostFeed>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final _scroll = ScrollController();
  final _keys = <String, GlobalKey>{};
  List<HomeFeedPost> _live = [];
  Timer? _refresh;
  bool _loading = false;
  bool _loaded = false;
  String? _loadError;
  late final _progress =
      AnimationController(vsync: this, duration: const Duration(seconds: 30))
        ..forward();
  List<HomeFeedPost> get _items => _visible;
  List<HomeFeedPost> _visible = [];
  int _active = 0;
  bool _visibilityQueued = false;
  bool _detailOpen = false;

  void _applyCategory() {
    _visible = widget.category == 'All'
        ? _live
        : _live
            .where((post) => _feedCategory(post.category) == widget.category)
            .toList();
  }

  @override
  void didUpdateWidget(covariant HomePostFeed oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.category == widget.category) return;
    _applyCategory();
    _active = 0;
    if (_scroll.hasClients) _scroll.jumpTo(0);
    _progress.forward(from: 0);
    _scheduleVisibility();
  }

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_scheduleVisibility);
    WidgetsBinding.instance.addObserver(this);
    publishedPostsVersion.addListener(_reload);
    customerProfileVersion.addListener(_reload);
    _reload();
    if (kIsWeb) {
      _refresh = Timer.periodic(const Duration(seconds: 15), (_) => _reload());
    }
  }

  void _reload() {
    _load();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _reload();
  }

  Future<void> _load() async {
    if (_loading) return;
    _loading = true;
    try {
      final rows = await widget.loader();
      if (!mounted) return;
      final existing = {for (final post in _live) post.id: post};
      var avatarChanged = false;
      final posts = rows.map((row) {
        final previous = existing[row['id']];
        if (previous == null) return HomeFeedPost.fromJson(row);
        previous.syncFollow(row['following']);
        if (currentAuthSession?['role'] == 'customer') {
          if (!previous._pendingActivity.contains('liked')) {
            previous.liked.value = row['liked'] == true;
            previous.likes.value = previous.liked.value ? 1 : 0;
          }
          if (!previous._pendingActivity.contains('saved')) {
            previous.saved.value = row['saved'] == true;
          }
        }
        final avatar = row['shopAvatarUrl'] as String?;
        if (previous.shopAvatarUrl != avatar) {
          previous.shopAvatarUrl = avatar;
          avatarChanged = true;
        }
        return previous;
      }).toList();
      if (posts.map((p) => p.id).join() != _live.map((p) => p.id).join() ||
          avatarChanged ||
          _loadError != null ||
          !_loaded) {
        setState(() {
          _loaded = true;
          _live = posts;
          _applyCategory();
          _loadError = null;
          _active = 0;
        });
        _keys.removeWhere((key, _) => !_live.any((post) => post.id == key));
        _progress.forward(from: 0);
        _scheduleVisibility();
      }
    } catch (error) {
      if (mounted && _loadError == null) {
        setState(() => _loadError =
            'Could not load the latest posts. Pull down to retry.');
      }
    } finally {
      _loading = false;
    }
  }

  void _scheduleVisibility() {
    if (_visibilityQueued) return;
    _visibilityQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _visibilityQueued = false;
      if (mounted) _visiblePost();
    });
  }

  void _visiblePost() {
    final viewport = context.findRenderObject();
    if (viewport is! RenderBox || !viewport.hasSize) return;
    var best = _active;
    var mostVisible = 0.0;
    for (var i = 0; i < _items.length; i++) {
      final card = _keys[_items[i].id]?.currentContext?.findRenderObject();
      if (card is! RenderBox || !card.hasSize) continue;
      final top = card.localToGlobal(Offset.zero, ancestor: viewport).dy;
      final visible = math.max(
          0.0,
          math.min(viewport.size.height, top + card.size.height) -
              math.max(0.0, top));
      if (visible > mostVisible) {
        best = i;
        mostVisible = visible;
      }
    }
    if (best != _active && mounted) {
      setState(() => _active = best);
      _progress.forward(from: 0);
    }
  }

  Future<void> _open(int index) async {
    final resume = _progress.isAnimating;
    _progress.stop();
    setState(() => _detailOpen = true);
    await Navigator.of(context).push<void>(MaterialPageRoute(
        builder: (_) => _SinglePostScreen(
              post: _items[index],
              originalBuilder: widget.originalBuilder,
            )));
    if (mounted) {
      setState(() => _detailOpen = false);
      if (resume && _progress.value < 1) _progress.forward();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    publishedPostsVersion.removeListener(_reload);
    customerProfileVersion.removeListener(_reload);
    _refresh?.cancel();
    _scroll.dispose();
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        if (_loadError != null)
          Material(
              color: const Color(0xFFFFF4E5),
              child: ListTile(
                  dense: true,
                  title: Text(_loadError!,
                      style:
                          const TextStyle(color: Colors.black, fontSize: 12)),
                  trailing: TextButton(
                      onPressed: _reload, child: const Text('Retry')))),
        Expanded(
            child: RefreshIndicator(
                onRefresh: _load,
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  key: const PageStorageKey('home-post-feed'),
                  controller: _scroll,
                  itemCount: _items.isEmpty ? 1 : _items.length,
                  separatorBuilder: (_, index) => const SizedBox(
                      height: 12, child: ColoredBox(color: Color(0xFFF1F2F6))),
                  itemBuilder: (context, index) {
                    if (_items.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.all(24),
                        child: Center(
                          child: _loaded && _loadError == null
                              ? Text(widget.category == 'All'
                                  ? 'No shop posts yet.'
                                  : 'No posts in this category yet.')
                              : _loadError == null
                                  ? const CircularProgressIndicator()
                                  : const SizedBox.shrink(),
                        ),
                      );
                    }
                    final progress = _PostProgress(
                        controller: _progress,
                        active: _active == index,
                        label: 'Post ${index + 1} of ${_items.length}');
                    return KeyedSubtree(
                        key: _keys.putIfAbsent(
                            _items[index].id, () => GlobalKey()),
                        child: _ExamplePost(
                            active: !_detailOpen && _active == index,
                            post: _items[index],
                            progress: progress,
                            onOpen: () => _open(index)));
                  },
                )))
      ]);
}

class _MediaProgress extends StatelessWidget {
  const _MediaProgress(
      {required this.child,
      required this.progress,
      required this.post,
      this.onOpen,
      this.onDelete,
      this.active = true});
  final Widget child, progress;
  final HomeFeedPost post;
  final bool active;
  final VoidCallback? onOpen, onDelete;
  @override
  Widget build(BuildContext context) => Stack(children: [
        child,
        Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: _PostHeader(post: post, onOpen: onOpen, onDelete: onDelete)),
        if (!post.remote || post.audioUrl != null)
          Positioned(
              right: 10,
              bottom: 10,
              child: PostSoundButton(
                  muted: post.muted, active: active, sourceUrl: post.audioUrl)),
        Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: IgnorePointer(child: progress)),
      ]);
}

class _PostProgress extends StatelessWidget {
  const _PostProgress(
      {required this.controller, required this.label, this.active = true});
  final AnimationController controller;
  final String label;
  final bool active;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
      animation: controller,
      builder: (context, _) => LinearProgressIndicator(
            value: active ? controller.value : 0,
            minHeight: 2,
            color: const Color(0xB3FFFFFF),
            backgroundColor: const Color(0x26FFFFFF),
            semanticsLabel: '$label progress',
          ));
}

Future<Map<String, dynamic>?> _toggleShopFollow(
    BuildContext context, HomeFeedPost post) async {
  final state = post.following;
  if (state.updating) return null;
  state.updating = true;
  try {
    if (!post.remote || post.shopKey == null) {
      state.toggle();
      return null;
    }
    final stats = await updateShopFollow(post.id, !state.value);
    state.value = stats['following'] as bool;
    if (currentAuthSession?['role'] == 'customer')
      customerProfileVersion.value++;
    return stats;
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Could not update follow. Please try again.')));
    }
    return null;
  } finally {
    state.updating = false;
  }
}

class _PostHeader extends StatelessWidget {
  const _PostHeader({required this.post, this.onOpen, this.onDelete});
  final HomeFeedPost post;
  final VoidCallback? onOpen, onDelete;
  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(
            gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xAD000000), Color(0x00000000)])),
        child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 6, 28),
            child: Row(children: [
              Expanded(
                  child: InkWell(
                      key: ValueKey('shop-profile-${post.id}'),
                      onTap: () => _openPostShop(context, post),
                      borderRadius: BorderRadius.circular(24),
                      child: Row(children: [
                        Container(
                            width: 42,
                            height: 42,
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(colors: [
                                  Color(0xFFFFCC45),
                                  Color(0xFFFF2868),
                                  Color(0xFFB635F5)
                                ])),
                            child: CircleAvatar(
                              backgroundColor: const Color(0xFF161A21),
                              foregroundImage: post.shopAvatarUrl == null
                                  ? null
                                  : PostPhoto.providerFor(post.shopAvatarUrl!),
                              onForegroundImageError: post.shopAvatarUrl == null
                                  ? null
                                  : (_, __) {},
                              child: const Icon(Icons.storefront_rounded,
                                  color: Colors.white, size: 23),
                            )),
                        const SizedBox(width: 9),
                        Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                              Text(post.shop,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15)),
                              const SizedBox(height: 2),
                              Text(
                                  post.category.isEmpty
                                      ? 'Local offers'
                                      : post.category,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      color: Colors.white70, fontSize: 11)),
                            ])),
                      ]))),
              const SizedBox(width: 8),
              ValueListenableBuilder<bool>(
                  valueListenable: post.following,
                  builder: (_, following, __) => TextButton(
                      key: ValueKey('follow-${post.id}'),
                      onPressed: () => _toggleShopFollow(context, post),
                      style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                          backgroundColor: const Color(0x18000000),
                          minimumSize: const Size(76, 34),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          side: const BorderSide(color: Color(0xCCFFFFFF)),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10))),
                      child: Text(following ? 'Following' : 'Follow',
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w700)))),
              PopupMenuButton<String>(
                  tooltip: 'Post options',
                  icon: const Icon(Icons.more_horiz, color: Colors.white),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 150),
                  color: const Color(0xFF1A1E26),
                  onSelected: (value) {
                    if (value == 'view') {
                      onOpen?.call();
                    }
                    if (value == 'share') {
                      openPostShare(context,
                          body: '${post.title} at ${post.shop}',
                          onShared: () => post.shares.value++);
                    }
                    if (value == 'save') {
                      post.toggleActivity(context, 'saved');
                    }
                    if (value == 'delete') onDelete?.call();
                  },
                  itemBuilder: (_) => [
                        if (onOpen != null)
                          const PopupMenuItem(
                              value: 'view',
                              child: Text('View offer',
                                  style: TextStyle(color: Colors.white))),
                        const PopupMenuItem(
                            value: 'share',
                            child: Text('Share post',
                                style: TextStyle(color: Colors.white))),
                        PopupMenuItem(
                            value: 'save',
                            child: Text(
                                post.saved.value ? 'Unsave post' : 'Save post',
                                style: const TextStyle(color: Colors.white))),
                        if (onDelete != null)
                          const PopupMenuItem(
                            value: 'delete',
                            child: Text('Delete post',
                                style: TextStyle(color: Color(0xFFFF8A9E))),
                          ),
                      ]),
            ])),
      );
}

// The legacy demo files include baked-in mock controls. Frame only their offer artwork;
// uploaded user photos are always rendered normally and are never altered.
class _DemoMedia extends StatelessWidget {
  const _DemoMedia({required this.post});
  final HomeFeedPost post;
  @override
  Widget build(BuildContext context) {
    final owner = post.image.contains('owner_post');
    final original = owner ? const Size(576, 856) : const Size(460, 832);
    final crop = owner ? const Size(510, 616) : const Size(410, 651);
    return FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
            width: crop.width,
            height: crop.height,
            child: ClipRect(
                child: OverflowBox(
              alignment: Alignment.topLeft,
              minWidth: original.width,
              maxWidth: original.width,
              minHeight: original.height,
              maxHeight: original.height,
              child: Transform.translate(
                  offset: Offset(0, owner ? -78 : -84),
                  child: Image.asset(post.image,
                      width: original.width,
                      height: original.height,
                      fit: BoxFit.fill)),
            ))));
  }
}

void _offerDetails(BuildContext context, HomeFeedPost post) {
  showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
              backgroundColor: const Color(0xFF151920),
              title: Text(post.shop, style: const TextStyle(color: Colors.white)),
              content: SingleChildScrollView(
                  child: Text(
                      [
                        post.title,
                        if (post.price.isNotEmpty) formatPostPrice(post.price),
                        post.details,
                        post.period
                      ].where((s) => s.isNotEmpty).join('\n\n'),
                      style: const TextStyle(color: Colors.white))),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(dialog),
                    child: const Text('Close'))
              ]));
}

class _ExamplePost extends StatefulWidget {
  const _ExamplePost(
      {required this.post,
      required this.progress,
      this.onOpen,
      this.onDelete,
      this.active = true});
  final HomeFeedPost post;
  final Widget progress;
  final bool active;
  final VoidCallback? onOpen, onDelete;

  @override
  State<_ExamplePost> createState() => _ExamplePostState();
}

class _ExamplePostState extends State<_ExamplePost> {
  int _photoIndex = 0;
  bool _captionExpanded = false;
  final _photoRatios = <String, double>{};
  final _photoListeners = <ImageStream, ImageStreamListener>{};

  List<String> get _images =>
      widget.post.images.isEmpty ? [widget.post.image] : widget.post.images;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _measurePhotos();
  }

  @override
  void didUpdateWidget(covariant _ExamplePost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.post != widget.post) {
      _photoIndex = 0;
      _measurePhotos();
    }
  }

  void _measurePhotos() {
    _stopMeasuringPhotos();
    if (widget.post.original) return;
    final configuration = createLocalImageConfiguration(context);
    for (final source in _images.toSet()) {
      if (_photoRatios.containsKey(source)) continue;
      final stream = PostPhoto.providerFor(source).resolve(configuration);
      late final ImageStreamListener listener;
      void stop() {
        stream.removeListener(listener);
        _photoListeners.remove(stream);
      }

      listener = ImageStreamListener((info, synchronousCall) {
        final ratio = info.image.width / info.image.height;
        info.dispose();
        stop();
        if (synchronousCall) {
          _photoRatios[source] = ratio;
        } else if (mounted) {
          setState(() => _photoRatios[source] = ratio);
        }
      }, onError: (error, stackTrace) => stop());
      _photoListeners[stream] = listener;
      stream.addListener(listener);
    }
  }

  void _stopMeasuringPhotos() {
    for (final entry in _photoListeners.entries) {
      entry.key.removeListener(entry.value);
    }
    _photoListeners.clear();
  }

  @override
  void dispose() {
    _stopMeasuringPhotos();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final onOpen = widget.onOpen;
    final images = _images;
    final photoRatio = _photoRatios[images[_photoIndex]] ?? 9 / 16;
    const captionStyle =
        TextStyle(color: Colors.white, fontSize: 13, height: 1.5);
    return ColoredBox(
        color: const Color(0xFF0B0E12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Semantics(
              button: onOpen != null,
              label: 'Open ${post.shop} post',
              child: GestureDetector(
                key: ValueKey('open-${post.id}'),
                onTap: onOpen,
                child: _MediaProgress(
                    post: post,
                    active: widget.active,
                    progress: widget.progress,
                    onOpen: onOpen,
                    onDelete: widget.onDelete,
                    child: AspectRatio(
                        aspectRatio: post.original ? 9 / 16 : photoRatio,
                        child: post.original
                            ? _DemoMedia(post: post)
                            : images.length > 1
                                ? Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      PageView.builder(
                                        itemCount: images.length,
                                        onPageChanged: (index) =>
                                            setState(() => _photoIndex = index),
                                        itemBuilder: (context, index) =>
                                            PostPhoto(images[index],
                                                fit: BoxFit.contain),
                                      ),
                                      Positioned(
                                        bottom: 14,
                                        left: 0,
                                        right: 0,
                                        child: IgnorePointer(
                                          child: Center(
                                            child: Semantics(
                                              label:
                                                  'Photo ${_photoIndex + 1} of ${images.length}',
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                        vertical: 5),
                                                decoration: BoxDecoration(
                                                  color: Colors.black54,
                                                  borderRadius:
                                                      BorderRadius.circular(20),
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    for (var index = 0;
                                                        index < images.length;
                                                        index++)
                                                      Container(
                                                        width: 7,
                                                        height: 7,
                                                        margin: const EdgeInsets
                                                            .symmetric(
                                                            horizontal: 3),
                                                        decoration:
                                                            BoxDecoration(
                                                          shape:
                                                              BoxShape.circle,
                                                          color: index ==
                                                                  _photoIndex
                                                              ? Colors.white
                                                              : Colors.white54,
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  )
                                : PostPhoto(images.first,
                                    fit: BoxFit.contain))),
              )),
          Material(
              color: const Color(0xFFFF1D63),
              child: InkWell(
                  onTap: onOpen ?? () => _offerDetails(context, post),
                  child: const Padding(
                      padding:
                          EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Row(children: [
                        Text('View offer',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w700)),
                        Spacer(),
                        Icon(Icons.chevron_right, color: Colors.white),
                      ])))),
          ListenableBuilder(
              listenable: Listenable.merge([
                post.liked,
                post.saved,
                post.likes,
                post.comments,
                post.shares
              ]),
              builder: (context, _) => Row(children: [
                    IconButton(
                        tooltip: post.liked.value ? 'Unlike post' : 'Like post',
                        onPressed: () => post.toggleActivity(context, 'liked'),
                        icon: Icon(
                            post.liked.value
                                ? Icons.favorite
                                : Icons.favorite_border,
                            color: post.liked.value
                                ? const Color(0xFFFF2D55)
                                : Colors.white)),
                    Text('${post.likes.value}',
                        style: const TextStyle(color: Colors.white)),
                    IconButton(
                        tooltip: 'Post comments',
                        onPressed: () => openPostComments(context,
                                comments: post.comments, onSend: (text) {
                              if (text.trim().isNotEmpty) {
                                post.comments.value = [
                                  ...post.comments.value,
                                  text.trim()
                                ];
                              }
                            }),
                        icon: const Icon(Icons.chat_bubble_outline,
                            color: Colors.white)),
                    Text('${post.comments.value.length}',
                        style: const TextStyle(color: Colors.white)),
                    IconButton(
                        tooltip: 'Share post',
                        onPressed: () => openPostShare(context,
                            body: '${post.title} at ${post.shop}, Thoothukudi.',
                            onShared: () => post.shares.value++),
                        icon: const Icon(Icons.send_outlined,
                            color: Colors.white)),
                    Text('${post.shares.value}',
                        style: const TextStyle(color: Colors.white)),
                    const Spacer(),
                    IconButton(
                        tooltip: post.saved.value ? 'Unsave post' : 'Save post',
                        onPressed: () => post.toggleActivity(context, 'saved'),
                        icon: Icon(
                            post.saved.value
                                ? Icons.bookmark
                                : Icons.bookmark_border,
                            color: Colors.white)),
                  ])),
          Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(post.title, style: captionStyle),
                  if (post.price.isNotEmpty)
                    Text(formatPostPrice(post.price), style: captionStyle),
                  if (post.details.isNotEmpty)
                    LayoutBuilder(builder: (context, constraints) {
                      final painter = TextPainter(
                        text: TextSpan(text: post.details, style: captionStyle),
                        textDirection: Directionality.of(context),
                        textScaler: MediaQuery.textScalerOf(context),
                        maxLines: 1,
                        ellipsis: '…',
                      )..layout(maxWidth: constraints.maxWidth);
                      final overflows = painter.didExceedMaxLines;
                      painter.dispose();
                      if (!overflows)
                        return Text(post.details, style: captionStyle);
                      final toggle = TextButton(
                        onPressed: () => setState(
                            () => _captionExpanded = !_captionExpanded),
                        child: Text(_captionExpanded ? 'Less' : 'More',
                            style:
                                captionStyle.copyWith(color: Colors.white70)),
                      );
                      if (_captionExpanded) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(post.details, style: captionStyle),
                            toggle
                          ],
                        );
                      }
                      return Row(children: [
                        Expanded(
                          child: Text(post.details,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: captionStyle),
                        ),
                        toggle,
                      ]);
                    }),
                  if (post.period.isNotEmpty)
                    Text(post.period, style: captionStyle),
                ],
              )),
        ]));
  }
}

class _SinglePostScreen extends StatefulWidget {
  const _SinglePostScreen({required this.post, required this.originalBuilder});
  final HomeFeedPost post;
  final Widget Function(VoidCallback) originalBuilder;
  @override
  State<_SinglePostScreen> createState() => _SinglePostScreenState();
}

class _SinglePostScreenState extends State<_SinglePostScreen>
    with SingleTickerProviderStateMixin {
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    if (widget.post.remote && currentAuthSession?['role'] == 'customer') {
      unawaited(saveCustomerPostActivity(widget.post.id, 'viewed', true)
          .catchError((Object _) {}));
    }
  }

  Future<void> _delete() async {
    if (_deleting) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Delete this post?'),
        content: const Text(
            'This post will be removed from your shop and the customer feed.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Delete post')),
        ],
      ),
    );
    if (!mounted || confirmed != true || _deleting) return;
    setState(() => _deleting = true);
    try {
      await deletePublishedPost(widget.post.id);
      if (mounted && ModalRoute.of(context)?.isCurrent == true)
        Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(() => _deleting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Could not delete this post. Try again.')),
        );
      }
    }
  }

  late final _progress =
      AnimationController(vsync: this, duration: const Duration(seconds: 30))
        ..forward();
  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        key: ValueKey('detail-${widget.post.id}'),
        backgroundColor: const Color(0xFF0B0E12),
        appBar: AppBar(
            backgroundColor: const Color(0xFF0B0E12),
            foregroundColor: Colors.white,
            title: TextButton(
              onPressed: () => _openPostShop(context, widget.post),
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              child: Text(widget.post.shop),
            )),
        body: SafeArea(
            child: ListView(children: [
          _ExamplePost(
              post: widget.post,
              onDelete: widget.post.canDelete &&
                      currentAuthSession?['role'] == 'owner' &&
                      !_deleting
                  ? _delete
                  : null,
              progress:
                  _PostProgress(controller: _progress, label: 'Post preview')),
        ])),
      );
}
