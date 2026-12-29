import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../widgets/account_nav_bar.dart';
import '../widgets/home_post_feed.dart';
import 'add_post_screen.dart';
import 'customer_profile_screen.dart';
import 'customer_subscription_screen.dart';
import 'owner_profile_screen.dart';
import 'post_detail_screen.dart';
import 'search_offers_screen.dart';

void openShopProfile(BuildContext context, {AccountKind account = AccountKind.customer}) {
  if (account == AccountKind.owner) {
    openOwnShopProfile(context);
    return;
  }
  if (account == AccountKind.customer && !ensureCustomerSubscribed(context)) return;
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => ShopProfileScreen(account: account)),
  );
}

class ShopProfileScreen extends StatefulWidget {
  const ShopProfileScreen({super.key, this.account = AccountKind.customer});

  final AccountKind account;

  @override
  State<ShopProfileScreen> createState() => _ShopProfileScreenState();
}

class _ShopProfileScreenState extends State<ShopProfileScreen> {
  bool _following = false;
  int _tab = 0;

  static const _stories = ['Offers', 'Shirts', 'T-Shirts', 'Jeans', 'Formal Wear', 'Our Store'];
  static const _posts = [
    'Branded Shirts Flat 50% OFF',
    'Premium Shirts Collection',
    'Trendy Jeans Flat 40% OFF',
    'T-Shirts Just ₹299',
    'Formal Wear for Professionals',
    'Visit Our Store',
    'All Major Brands',
    'Free Alteration Support',
    'New Arrivals',
  ];

  void _sheet(String title, String body, {VoidCallback? action, String actionLabel = 'View post'}) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A))),
              const SizedBox(height: 8),
              Text(body, style: const TextStyle(color: Color(0xFF1A1A1A), fontWeight: FontWeight.w600, height: 1.35)),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFFFF2D55)),
                  onPressed: () {
                    Navigator.pop(context);
                    action?.call();
                  },
                  child: Text(actionLabel),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _openPost(int index) {
    if (index == 0) {
      openPostDetail(context);
      return;
    }
    _sheet(_posts[index], 'Alfa Textiles · Thoothukudi', action: () => openPostDetail(context));
  }

  void _message() {
    final controller = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Message Alfa Textiles', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A))),
              const SizedBox(height: 10),
              TextField(
                controller: controller,
                style: const TextStyle(color: Color(0xFF1A1A1A), fontWeight: FontWeight.w600),
                decoration: const InputDecoration(
                  hintText: 'Write a message...',
                  hintStyle: TextStyle(color: Color(0xFF9AA0A8)),
                  filled: true,
                  fillColor: Color(0xFFF4F4F5),
                  border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12)), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFFFF2D55)),
                  onPressed: () {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(this.context).showSnackBar(const SnackBar(content: Text('Message sent')));
                  },
                  child: const Text('Send'),
                ),
              ),
            ],
          ),
        );
      },
    ).whenComplete(controller.dispose);
  }

  void _more() {
    _sheet(
      'Alfa Textiles',
      'Share this shop or copy the shop link.',
      actionLabel: 'Copy link',
      action: () {
        Clipboard.setData(const ClipboardData(text: 'https://freshlyfish.starlosoft.com/local-offers/'));
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Shop link copied')));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final imageHeight = width * (1024 / 576);
                  return SingleChildScrollView(
                    child: SizedBox(
                      width: width,
                      height: imageHeight,
                      child: Stack(
                        children: [
                          Image.asset('assets/images/shop_profile.jpg', width: width, height: imageHeight, fit: BoxFit.fill),
                          if (_following)
                            Positioned(
                              left: width * (342 / 576),
                              top: imageHeight * (202 / 1024),
                              width: width * (108 / 576),
                              height: imageHeight * (36 / 1024),
                              child: IgnorePointer(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(color: const Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(10)),
                                  child: const Center(child: Text('Following', style: TextStyle(color: Color(0xFF1A1A1A), fontWeight: FontWeight.w800, fontSize: 13))),
                                ),
                              ),
                            ),
                          Positioned(
                            left: 0,
                            top: imageHeight * (458 / 1024),
                            width: width,
                            height: imageHeight * (64 / 1024),
                            child: ColoredBox(
                              color: Colors.white,
                              child: Row(
                                children: [
                                  for (var i = 0; i < 3; i++)
                                    Expanded(
                                      child: IgnorePointer(
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              [Icons.grid_view_rounded, Icons.campaign_rounded, Icons.info_outline][i],
                                              color: _tab == i ? const Color(0xFFFF2D55) : const Color(0xFF9AA0A8),
                                              size: 18,
                                            ),
                                            Text(
                                              ['Posts', 'Offers', 'About'][i],
                                              style: TextStyle(
                                                color: _tab == i ? const Color(0xFFFF2D55) : const Color(0xFF6B7280),
                                                fontWeight: FontWeight.w800,
                                                fontSize: 13,
                                              ),
                                            ),
                                            Container(height: 2, width: 72, color: _tab == i ? const Color(0xFFFF2D55) : Colors.transparent),
                                          ],
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          if (_tab != 0)
                            Positioned(
                              left: 0,
                              top: imageHeight * (522 / 1024),
                              width: width,
                              height: imageHeight * (502 / 1024),
                              child: ColoredBox(
                                color: Colors.white,
                                child: ListView(
                                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                                  children: _tab == 1
                                      ? [
                                          for (final title in _posts)
                                            GestureDetector(
                                              behavior: HitTestBehavior.opaque,
                                              onTap: () => openPostDetail(context),
                                              child: Padding(
                                                padding: const EdgeInsets.symmetric(vertical: 10),
                                                child: Row(
                                                  children: [
                                                    const Icon(Icons.local_offer, color: Color(0xFFFF2D55)),
                                                    const SizedBox(width: 10),
                                                    Expanded(child: Text(title, style: const TextStyle(color: Color(0xFF1A1A1A), fontWeight: FontWeight.w800))),
                                                    const Icon(Icons.chevron_right, color: Color(0xFF1A1A1A)),
                                                  ],
                                                ),
                                              ),
                                            ),
                                        ]
                                      : const [
                                          Text('About Alfa Textiles', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A))),
                                          SizedBox(height: 8),
                                          Text('Textiles & Clothing Store', style: TextStyle(color: Color(0xFF1A1A1A), fontWeight: FontWeight.w700)),
                                          SizedBox(height: 6),
                                          Text('Thoothukudi', style: TextStyle(color: Color(0xFF1A1A1A), fontWeight: FontWeight.w600)),
                                          SizedBox(height: 10),
                                          Text('Branded shirts, T-shirts, jeans and formal wear. Free alteration support. 100% original brands.', style: TextStyle(color: Color(0xFF1A1A1A), fontWeight: FontWeight.w600, height: 1.4)),
                                        ],
                                ),
                              ),
                            ),
                          Positioned(
                            left: 0,
                            top: 0,
                            width: width,
                            height: _tab == 0 ? imageHeight : imageHeight * (522 / 1024),
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTapDown: (details) => _onImageTap(details.localPosition.dx / width * 576, details.localPosition.dy / ( _tab == 0 ? imageHeight : imageHeight * (522 / 1024)) * (_tab == 0 ? 1024 : 522)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            AccountNavBar(
              account: widget.account,
              searchSelected: false,
              onHome: () => popToHome(context, widget.account),
              onSearch: () => openSearchOffers(context, account: widget.account),
              onProfile: () {
                if (widget.account == AccountKind.owner) {
                  openOwnerProfile(context);
                } else {
                  openCustomerProfile(context);
                }
              },
              onAddPost: widget.account == AccountKind.owner ? () => openAddPost(context) : null,
            ),
          ],
        ),
      ),
    );
  }

  void _onImageTap(double x, double y) {
    if (y < 95) {
      if (x < 90) {
        Navigator.maybePop(context);
      } else if (x > 480) {
        _more();
      }
      return;
    }
    if (y < 260) {
      if (x >= 300 && x < 455) {
        setState(() => _following = !_following);
      } else if (x >= 455) {
        _message();
      }
      return;
    }
    if (y < 330) {
      _sheet('Alfa Textiles', 'Free alteration support, 100% original brands, best prices. Visit the store in Palayamkottai.', actionLabel: 'OK', action: () {});
      return;
    }
    if (y < 458) {
      final index = (x / 96).floor().clamp(0, _stories.length - 1);
      _sheet(_stories[index], 'Highlights from Alfa Textiles.', actionLabel: 'See offers', action: () => setState(() => _tab = 1));
      return;
    }
    if (y < 530) {
      setState(() => _tab = (x / 192).floor().clamp(0, 2));
      return;
    }
    final col = (x / 192).floor().clamp(0, 2);
    final row = ((y - 524) / 166).floor().clamp(0, 2);
    _openPost(row * 3 + col);
  }
}
