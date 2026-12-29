import '../push/notification_bell.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../post_actions.dart';
import '../widgets/home_post_feed.dart';
import '../widgets/account_nav_bar.dart';
import 'add_post_screen.dart';
import 'owner_profile_screen.dart';
import 'search_offers_screen.dart';
import 'shop_profile_screen.dart';

class ShopOwnerHomeScreen extends StatefulWidget {
  const ShopOwnerHomeScreen({super.key});

  @override
  State<ShopOwnerHomeScreen> createState() => _ShopOwnerHomeScreenState();
}

class _ShopOwnerHomeScreenState extends State<ShopOwnerHomeScreen> {
  int _category = 0;
  int _tab = 0;

  static const _categories = <_OwnerCategory>[
    _OwnerCategory('All', Icons.grid_view_rounded, Colors.white),
    _OwnerCategory('Food', Icons.flatware_rounded, Color(0xFF3A3A3A)),
    _OwnerCategory('Fashion', Icons.checkroom_rounded, Color(0xFFE85A9B)),
    _OwnerCategory('Grocery', Icons.shopping_cart_outlined, Color(0xFF2E9B4F)),
    _OwnerCategory('Electronics', Icons.monitor_rounded, Color(0xFF3B82F6)),
    _OwnerCategory('Beauty', Icons.spa_rounded, Color(0xFFE85AA0)),
    _OwnerCategory('More', Icons.more_horiz_rounded, Color(0xFF3A3A3A)),
  ];

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Column(
          children: [
            SizedBox(height: MediaQuery.paddingOf(context).top),
            const _OwnerHeader(),
            SizedBox(
              height: 46,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 6),
                itemCount: _categories.length,
                separatorBuilder: (context, index) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final item = _categories[index];
                  final selected = _category == index;
                  return Material(
                    color: selected ? const Color(0xFFFF4B57) : const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(20),
                    child: InkWell(
                      onTap: () => setState(() => _category = index),
                      borderRadius: BorderRadius.circular(20),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        child: Row(
                          children: [
                            Icon(
                              item.icon,
                              size: 16,
                              color: selected ? Colors.white : item.color,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              item.label,
                              style: TextStyle(
                                color: selected ? Colors.white : const Color(0xFF3A3A3A),
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Expanded(child: HomePostFeed(account: AccountKind.owner, category: _categories[_category].label, originalBuilder: (onOpen) => _OwnerPostImage(onOpen: onOpen))),
            _OwnerNav(
              index: _tab,
              onChanged: (value) {
                if (value == 1) {
                  openAddPost(context);
                  return;
                }
                if (value == 2) {
                  openSearchOffers(context, account: AccountKind.owner);
                  return;
                }
                if (value == 3) {
                  openOwnerProfile(context);
                  return;
                }
                setState(() => _tab = value);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _OwnerPostImage extends StatelessWidget {
  const _OwnerPostImage({required this.onOpen});
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = width * (832 / 460);
        return SizedBox(
          width: width,
          height: height,
          child: Stack(
            children: [
              GestureDetector(onTap: onOpen, child: const Image(
                image: AssetImage('assets/images/owner_post.png'),
                width: double.infinity,
                height: double.infinity,
                fit: BoxFit.fill,
              )),
              Positioned(
                left: width * (19 / 576),
                top: height * (12 / 856),
                width: width * (56 / 576),
                height: height * (56 / 856),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => openShopProfile(context, account: AccountKind.owner),
                  child: const SizedBox.expand(),
                ),
              ),
              PostActionHit(
                left: width * (510 / 576),
                top: height * (488 / 856),
                width: width * (64 / 576),
                height: height * (82 / 856),
                icon: Icons.favorite_border,
                activeIcon: Icons.favorite,
                activeListenable: OwnerPostActions.liked,
                countListenable: OwnerPostActions.likes,
                onTap: OwnerPostActions.toggleLike,
              ),
              PostActionHit(
                left: width * (510 / 576),
                top: height * (578 / 856),
                width: width * (64 / 576),
                height: height * (70 / 856),
                icon: Icons.chat_bubble_outline,
                activeIcon: Icons.chat_bubble,
                countListenable: OwnerPostActions.commentCount,
                onTap: () => openPostComments(
                  context,
                  comments: OwnerPostActions.comments,
                  onSend: OwnerPostActions.addComment,
                ),
              ),
              PostActionHit(
                left: width * (510 / 576),
                top: height * (658 / 856),
                width: width * (64 / 576),
                height: height * (68 / 856),
                icon: Icons.send_outlined,
                activeIcon: Icons.send,
                countListenable: OwnerPostActions.shares,
                onTap: () => openPostShare(
                  context,
                  body: 'Weekend Combo just ₹199 at Fresh Bites Restaurant, Thoothukudi.',
                  onShared: OwnerPostActions.addShare,
                ),
              ),
              PostActionHit(
                left: width * (510 / 576),
                top: height * (732 / 856),
                width: width * (64 / 576),
                height: height * (48 / 856),
                icon: Icons.bookmark_border,
                activeIcon: Icons.bookmark,
                activeListenable: OwnerPostActions.saved,
                onTap: () {
                  OwnerPostActions.toggleSave();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(OwnerPostActions.saved.value ? 'Post saved' : 'Removed from saved')),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _OwnerCategory {
  const _OwnerCategory(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;
}

class _OwnerHeader extends StatelessWidget {
  const _OwnerHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 2),
      child: Row(
        children: [
          const SizedBox(
            width: 108,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.location_on, color: Color(0xFFFF3B30), size: 16),
                    SizedBox(width: 2),
                    Flexible(
                      child: Text(
                        'Thoothukudi',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Color(0xFF1A1A1A),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: Color(0xFF1A1A1A)),
                  ],
                ),
                Padding(
                  padding: EdgeInsets.only(left: 18),
                  child: Text(
                    'Nearby Offers',
                    style: TextStyle(color: Color(0xFF8B909A), fontSize: 9.5, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
          const Expanded(
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.shopping_bag_rounded, color: Color(0xFFFF4A1A), size: 22),
                    SizedBox(width: 4),
                    Text.rich(
                      TextSpan(
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1C1C1C),
                          letterSpacing: -0.3,
                        ),
                        children: [
                          TextSpan(text: 'Local '),
                          TextSpan(text: 'Offer ', style: TextStyle(color: Color(0xFFFF4A1A))),
                          TextSpan(text: 'Shop'),
                        ],
                      ),
                    ),
                  ],
                ),
                Text(
                  'Discover • Save • Shop Local',
                  style: TextStyle(color: Color(0xFF9AA0A8), fontSize: 8.5, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => openSearchOffers(context, account: AccountKind.owner),
            child: const Icon(Icons.search_rounded, color: Color(0xFF1A1A1A), size: 24),
          ),
          const SizedBox(width: 8),
          const NotificationBell(),
        ],
      ),
    );
  }
}

class _OwnerNav extends StatelessWidget {
  const _OwnerNav({required this.index, required this.onChanged});

  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFEDEDED))),
      ),
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              _OwnerNavItem(icon: Icons.home_rounded, label: 'Home', selected: index == 0, onTap: () => onChanged(0)),
              _AddPostItem(selected: index == 1, onTap: () => onChanged(1)),
              _OwnerNavItem(icon: Icons.search_rounded, label: 'Search', selected: index == 2, onTap: () => onChanged(2)),
              _OwnerNavItem(icon: Icons.person_outline_rounded, label: 'Profile', selected: index == 3, onTap: () => onChanged(3)),
            ],
          ),
        ),
      ),
    );
  }
}

class _OwnerNavItem extends StatelessWidget {
  const _OwnerNavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? const Color(0xFFFF3B3B) : const Color(0xFF8E8E93);
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}

class _AddPostItem extends StatelessWidget {
  const _AddPostItem({required this.selected, required this.onTap});

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? const Color(0xFFFF3B3B) : const Color(0xFF8E8E93);
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: color, width: 1.6),
              ),
              child: Icon(Icons.add, color: color, size: 18),
            ),
            const SizedBox(height: 2),
            Text('Add Post', style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}
