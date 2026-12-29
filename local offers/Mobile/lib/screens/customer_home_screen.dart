import '../push/notification_bell.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../post_actions.dart';
import '../widgets/account_nav_bar.dart';
import 'customer_profile_screen.dart';
import '../widgets/home_post_feed.dart';
import 'search_offers_screen.dart';
import 'shop_profile_screen.dart';

class CustomerHomeScreen extends StatefulWidget {
  const CustomerHomeScreen({super.key});

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  int _category = 0;
  int _tab = 0;

  static const _categories = <_Category>[
    _Category('All', Icons.grid_view_rounded, Colors.white, filled: true),
    _Category('Food', Icons.flatware_rounded, Color(0xFF3A3A3A)),
    _Category('Fashion', Icons.checkroom_rounded, Color(0xFFE85A9B)),
    _Category('Grocery', Icons.shopping_cart_outlined, Color(0xFF2E9B4F)),
    _Category('Electronics', Icons.monitor_rounded, Color(0xFF3B82F6)),
    _Category('Beauty', Icons.spa_rounded, Color(0xFFE85AA0)),
    _Category('More', Icons.more_horiz_rounded, Color(0xFF3A3A3A)),
  ];

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Theme(
        data: Theme.of(context).copyWith(
          brightness: Brightness.light,
          scaffoldBackgroundColor: Colors.white,
        ),
        child: Scaffold(
          backgroundColor: Colors.white,
          body: SafeArea(
            bottom: false,
            child: Column(
            children: [
              const _HomeHeader(),
              SizedBox(
                height: 46,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 6),
                  itemCount: _categories.length,
                  separatorBuilder: (context, index) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final item = _categories[index];
                    return _CategoryChip(
                      item: item,
                      selected: _category == index,
                      onTap: () => setState(() => _category = index),
                    );
                  },
                ),
              ),
              Expanded(child: HomePostFeed(account: AccountKind.customer, category: _categories[_category].label, originalBuilder: (onOpen) => _CustomerPostImage(onOpen: onOpen))),
              _CustomerNavBar(
                index: _tab,
                onChanged: (value) {
                  if (value == 1) {
                    openSearchOffers(context, account: AccountKind.customer);
                    return;
                  }
                  if (value == 2) {
                    openCustomerProfile(context);
                    return;
                  }
                  setState(() => _tab = value);
                },
              ),
            ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CustomerPostImage extends StatelessWidget {
  const _CustomerPostImage({required this.onOpen});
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
              GestureDetector(
                onTap: onOpen,
                child: const Image(
                  image: AssetImage('assets/images/customer_post.png'),
                  width: double.infinity,
                  height: double.infinity,
                  fit: BoxFit.fill,
                ),
              ),
              Positioned(
                left: width * (14 / 460),
                top: height * (16 / 832),
                width: width * (56 / 460),
                height: height * (56 / 832),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => openShopProfile(context, account: AccountKind.customer),
                  child: const SizedBox.expand(),
                ),
              ),
              PostActionHit(
                left: width * (400 / 460),
                top: height * (488 / 832),
                width: width * (55 / 460),
                height: height * (60 / 832),
                icon: Icons.favorite_border,
                activeIcon: Icons.favorite,
                activeListenable: AlfaPostActions.liked,
                countListenable: AlfaPostActions.likes,
                onTap: () {
                  AlfaPostActions.toggleLike();
                },
              ),
              PostActionHit(
                left: width * (400 / 460),
                top: height * (548 / 832),
                width: width * (55 / 460),
                height: height * (62 / 832),
                icon: Icons.chat_bubble_outline,
                activeIcon: Icons.chat_bubble,
                countListenable: AlfaPostActions.commentCount,
                onTap: () {
                  openPostComments(context);
                },
              ),
              PostActionHit(
                left: width * (400 / 460),
                top: height * (612 / 832),
                width: width * (55 / 460),
                height: height * (58 / 832),
                icon: Icons.send_outlined,
                activeIcon: Icons.send,
                countListenable: AlfaPostActions.shares,
                onTap: () {
                  openPostShare(context);
                },
              ),
              PostActionHit(
                left: width * (400 / 460),
                top: height * (672 / 832),
                width: width * (55 / 460),
                height: height * (48 / 832),
                icon: Icons.bookmark_border,
                activeIcon: Icons.bookmark,
                activeListenable: AlfaPostActions.saved,
                onTap: () {
                  AlfaPostActions.toggleSave();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(AlfaPostActions.saved.value ? 'Post saved' : 'Removed from saved')),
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

class _Category {
  const _Category(this.label, this.icon, this.color, {this.filled = false});

  final String label;
  final IconData icon;
  final Color color;
  final bool filled;
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Row(
          children: [
            const _LocationBlock(),
            const Expanded(
              child: Center(child: _BrandLockup()),
            ),
            IconButton(
              onPressed: () => openSearchOffers(context, account: AccountKind.customer),
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.search_rounded, color: Color(0xFF1A1A1A), size: 26),
            ),
            const NotificationBell(),
          ],
        ),
      ),
    );
  }
}

class _LocationBlock extends StatelessWidget {
  const _LocationBlock();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 108,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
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
              style: TextStyle(
                color: Color(0xFF8B909A),
                fontSize: 9.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandLockup extends StatelessWidget {
  const _BrandLockup();

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _HeaderBag(size: 28),
        SizedBox(width: 5),
        Text.rich(
          TextSpan(
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1C1C1C),
              letterSpacing: -0.4,
              height: 1,
            ),
            children: [
              TextSpan(text: 'Local '),
              TextSpan(
                text: 'Offer ',
                style: TextStyle(color: Color(0xFFFF4A1A)),
              ),
              TextSpan(text: 'Shop'),
            ],
          ),
        ),
      ],
    );
  }
}

class _HeaderBag extends StatelessWidget {
  const _HeaderBag({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: const _HeaderBagPainter(),
    );
  }
}

class _HeaderBagPainter extends CustomPainter {
  const _HeaderBagPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final Paint handle = Paint()
      ..color = const Color(0xFFFF5A24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.08
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.32, h * 0.34)
        ..cubicTo(w * 0.32, h * 0.08, w * 0.68, h * 0.08, w * 0.68, h * 0.34),
      handle,
    );
    final RRect bag = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.16, h * 0.30, w * 0.68, h * 0.58),
      Radius.circular(w * 0.16),
    );
    canvas.drawRRect(
      bag,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFF6A2C), Color(0xFFFF3D14)],
        ).createShader(bag.outerRect),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final _Category item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool filled = selected;
    final Color background = filled ? const Color(0xFFFF4B57) : const Color(0xFFF3F4F6);
    final Color foreground = filled ? Colors.white : const Color(0xFF3A3A3A);
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            children: [
              Icon(item.icon, size: 16, color: filled ? Colors.white : item.color),
              const SizedBox(width: 5),
              Text(
                item.label,
                style: TextStyle(
                  color: foreground,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CustomerNavBar extends StatelessWidget {
  const _CustomerNavBar({required this.index, required this.onChanged});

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
          height: 62,
          child: Row(
            children: [
              _NavItem(
                icon: Icons.home_rounded,
                label: 'Home',
                selected: index == 0,
                onTap: () => onChanged(0),
              ),
              _NavItem(
                icon: Icons.search_rounded,
                label: 'Search',
                selected: index == 1,
                onTap: () => onChanged(1),
              ),
              _NavItem(
                icon: Icons.person_outline_rounded,
                label: 'Profile',
                selected: index == 2,
                onTap: () => onChanged(2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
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
    final Color color = selected ? const Color(0xFFFF3B3B) : const Color(0xFF8E8E93);
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
