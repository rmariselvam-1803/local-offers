import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../subscription.dart';
import '../account_settings.dart';
import 'settings_screen.dart';
import '../widgets/account_nav_bar.dart';
import 'add_post_screen.dart';
import 'subscription_screen.dart';
import '../posts/post_repository.dart';
import '../widgets/home_post_feed.dart';
import '../widgets/post_photo.dart';
import 'shop_profile_editor.dart';
import 'search_offers_screen.dart';

void openOwnerProfile(BuildContext context) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const OwnerProfileScreen()),
  );
}

class OwnerProfileScreen extends StatefulWidget {
  const OwnerProfileScreen({super.key});

  @override
  State<OwnerProfileScreen> createState() => _OwnerProfileScreenState();
}

class _OwnerProfileScreenState extends State<OwnerProfileScreen> {
  late Future<Map<String, dynamic>> _shop = fetchOwnShop();
  Timer? _refreshTimer;

  void _reload() => setState(() => _shop = fetchOwnShop());

  @override
  void initState() {
    super.initState();
    publishedPostsVersion.addListener(_reload);
    _refreshTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (ModalRoute.of(context)?.isCurrent == true) _reload();
    });
  }

  @override
  void dispose() {
    publishedPostsVersion.removeListener(_reload);
    _refreshTimer?.cancel();
    super.dispose();
  }

  void _openSettings(BuildContext context) =>
      openAccountSettings(context, AccountKind.owner);

  Future<void> _edit(Map<String, dynamic> shop) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
          builder: (_) => Theme(
                data: ThemeData.light(useMaterial3: true),
                child: ShopProfileEditor(profile: shop),
              )),
    );
    if (saved == true && mounted) _reload();
  }

  Future<void> _view() async {
    await openOwnShopProfile(context);
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: const Color(0xFFF3F4F8),
        body: Column(
          children: [
            Expanded(
              child: SafeArea(
                bottom: false,
                child: FutureBuilder<Map<String, dynamic>>(
                  future: _shop,
                  builder: (context, snapshot) {
                    final shop = snapshot.data;
                    final posts = (shop?['posts'] as List? ?? [])
                        .cast<Map<String, dynamic>>();
                    return ListView(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      children: [
                        _OwnerTopBar(onSettings: () => _openSettings(context)),
                        const SizedBox(height: 12),
                        if (shop != null) ...[
                          _ShopCard(shop: shop, onViewProfile: _view),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: () => _edit(shop),
                            icon: const Icon(Icons.edit_outlined),
                            label: const Text('Edit profile'),
                            style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFFCE173B)),
                          ),
                          const SizedBox(height: 12),
                          _StatsRow(shop: shop),
                        ] else if (snapshot.hasError)
                          TextButton(
                              onPressed: _reload,
                              child: const Text('Could not load shop. Retry'))
                        else
                          const Center(child: CircularProgressIndicator()),
                        const SizedBox(height: 12),
                        _SubscriptionCard(
                            onTap: () => openOwnerSubscription(context)),
                        const SizedBox(height: 12),
                        _StartPosting(onTap: () => openAddPost(context)),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            const Text('Your Posts',
                                style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF1A1A1A))),
                            const Spacer(),
                            GestureDetector(
                              onTap: shop == null ? null : _view,
                              child: const Text('See All  ›',
                                  style: TextStyle(color: Color(0xFF6B7280))),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (shop != null && posts.isEmpty)
                          const Text('No published posts yet.',
                              style: TextStyle(color: Color(0xFF6B7280))),
                        GridView.count(
                          crossAxisCount: 3,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                          children: [
                            for (final post in posts.take(6))
                              InkWell(
                                onTap: () => openStoredPost(context, post),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: PostPhoto(
                                      (post['images'] as List).first as String),
                                ),
                              ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
            AccountNavBar(
              account: AccountKind.owner,
              searchSelected: false,
              profileSelected: false,
              homeSelected: true,
              addPostActive: true,
              onHome: () => popToHome(context, AccountKind.owner),
              onSearch: () =>
                  openSearchOffers(context, account: AccountKind.owner),
              onAddPost: () => openAddPost(context),
              onProfile: () {},
            ),
          ],
        ),
      ),
    );
  }
}

class _OwnerTopBar extends StatelessWidget {
  const _OwnerTopBar({required this.onSettings});

  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.location_on, color: Color(0xFFFF3B30), size: 18),
        const SizedBox(width: 2),
        SizedBox(
            width: 80,
            child: ListenableBuilder(
                listenable: ownerSettings,
                builder: (context, _) => Text(ownerSettings.city,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1A1A1A))))),
        const Icon(Icons.keyboard_arrow_down_rounded,
            size: 18, color: Color(0xFF1A1A1A)),
        const SizedBox(width: 4),
        const Icon(Icons.shopping_bag_rounded,
            color: Color(0xFFFF4A1A), size: 22),
        const SizedBox(width: 4),
        const Expanded(
            child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text.rich(
                  TextSpan(
                    style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: Color(0xFF1C1C1C)),
                    children: [
                      TextSpan(text: 'Local '),
                      TextSpan(
                          text: 'Offer ',
                          style: TextStyle(color: Color(0xFFFF4A1A))),
                      TextSpan(text: 'Shop'),
                    ],
                  ),
                ))),
        const SizedBox(width: 4),
        Row(mainAxisSize: MainAxisSize.min, children: [
          IconButton(
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 36, height: 36),
            tooltip: 'Notifications',
            onPressed: () {
              showModalBottomSheet<void>(
                context: context,
                backgroundColor: Colors.white,
                builder: (context) => const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('3 new notifications',
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1A1A1A))),
                ),
              );
            },
            icon: const Badge(
              label: Text('3'),
              child: Icon(Icons.notifications_none_rounded,
                  color: Color(0xFF1A1A1A)),
            ),
          ),
          Material(
            color: const Color(0xFFF1F2F6),
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onSettings,
              child: const SizedBox(
                  width: 36,
                  height: 36,
                  child: Icon(Icons.settings_outlined,
                      size: 20, color: Color(0xFF3A3A3A))),
            ),
          ),
        ]),
      ],
    );
  }
}

class _ShopCard extends StatelessWidget {
  const _ShopCard({required this.shop, required this.onViewProfile});
  final Map<String, dynamic> shop;
  final VoidCallback onViewProfile;

  @override
  Widget build(BuildContext context) {
    final banner = shop['bannerUrl'] as String?;
    final avatar = shop['avatarUrl'] as String?;
    final name = shop['name'] as String;
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Material(
        color: const Color(0xFF542638),
        child: InkWell(
          onTap: onViewProfile,
          child: Stack(
            children: [
              if (banner != null) Positioned.fill(child: PostPhoto(banner)),
              if (banner != null)
                const Positioned.fill(
                    child: ColoredBox(color: Color(0x88000000))),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 34,
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFFC92043),
                      child: avatar == null
                          ? const Icon(Icons.storefront_rounded, size: 30)
                          : ClipOval(
                              child: PostPhoto(avatar, width: 64, height: 64)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name.isEmpty ? 'Your shop' : name,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w800)),
                        if ((shop['area'] as String).isNotEmpty)
                          Text(shop['area'] as String,
                              style: const TextStyle(color: Colors.white)),
                        const SizedBox(height: 5),
                        const Text('View Shop Profile ›',
                            style: TextStyle(color: Colors.white)),
                      ],
                    )),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.shop});
  final Map<String, dynamic> shop;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          _Stat(shop['postCount'].toString(), 'Posts'),
          const _Divider(),
          _Stat(shop['followers'].toString(), 'Followers'),
          const _Divider(),
          _Stat(shop['followingCount'].toString(), 'Following'),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label);
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(value,
              style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: Color(0xFF1A1A1A))),
          Text(label,
              style: const TextStyle(
                  color: Color(0xFF1A1A1A),
                  fontSize: 12,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 28, color: const Color(0xFFE5E7EB));
  }
}

class _SubscriptionCard extends StatelessWidget {
  const _SubscriptionCard({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFFDE8EA),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                    color: const Color(0xFFFF2448),
                    borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.workspace_premium_rounded,
                    color: Colors.white),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ValueListenableBuilder<bool>(
                  valueListenable: ShopSubscription.active,
                  builder: (context, active, _) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Subscription',
                            style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF1A1A1A))),
                        Text(
                          active
                              ? 'Valid till 17 Nov 2026'
                              : 'Subscribe to add posts',
                          style: const TextStyle(
                              color: Color(0xFF1A1A1A),
                              fontSize: 12,
                              fontWeight: FontWeight.w600),
                        ),
                      ],
                    );
                  },
                ),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: ShopSubscription.active,
                builder: (context, active, _) {
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.circle,
                          color: active
                              ? const Color(0xFF22C55E)
                              : const Color(0xFF9AA0A8),
                          size: 10),
                      const SizedBox(width: 4),
                      Text(active ? 'Active' : 'Inactive',
                          style: TextStyle(
                              color: active
                                  ? const Color(0xFF16A34A)
                                  : const Color(0xFF6B7280),
                              fontWeight: FontWeight.w700)),
                    ],
                  );
                },
              ),
              const Icon(Icons.chevron_right, color: Color(0xFF9AA0A8)),
            ],
          ),
        ),
      ),
    );
  }
}

class _StartPosting extends StatelessWidget {
  const _StartPosting({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: const Color(0xFFFDE7E9),
          borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Start Posting',
                    style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: Color(0xFF1A1A1A))),
                SizedBox(height: 4),
                Text(
                    'Share latest offers, products\nand updates with your customers',
                    style: TextStyle(
                        color: Color(0xFF6B7280), fontSize: 13, height: 1.3)),
              ],
            ),
          ),
          Material(
            color: const Color(0xFFFF0530),
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(14),
              child: const SizedBox(
                  width: 52,
                  height: 52,
                  child: Icon(Icons.add, color: Colors.white, size: 30)),
            ),
          ),
        ],
      ),
    );
  }
}
