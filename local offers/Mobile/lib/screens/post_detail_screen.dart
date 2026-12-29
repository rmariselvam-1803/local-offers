import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../post_actions.dart';
import '../widgets/account_nav_bar.dart';
import 'shop_profile_screen.dart';

void openPostDetail(BuildContext context) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const PostDetailScreen()),
  );
}

class PostDetailScreen extends StatefulWidget {
  const PostDetailScreen({super.key});

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  bool _following = false;

  void _viewProduct() {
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
              const Text('Premium Men’s Shirts', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A))),
              const SizedBox(height: 6),
              const Text('Flat 50% OFF', style: TextStyle(color: Color(0xFFE11D48), fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              const Text('₹499', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A))),
              const Text('₹999', style: TextStyle(decoration: TextDecoration.lineThrough, color: Color(0xFF9AA0A8))),
              const SizedBox(height: 8),
              const Text('Alfa Textiles · Thoothukudi', style: TextStyle(color: Color(0xFF6B7280))),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFFFF2D55)),
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Close'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final height = constraints.maxHeight;
            return SizedBox(
              width: width,
              height: height,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    'assets/images/post_detail.jpg',
                    width: width,
                    height: height,
                    fit: BoxFit.fill,
                  ),
                  Positioned(
                    left: width * (6 / 576),
                    top: height * (18 / 1024),
                    width: width * (48 / 576),
                    height: height * (48 / 1024),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => Navigator.maybePop(context),
                      child: const SizedBox.expand(),
                    ),
                  ),
                  Positioned(
                    left: width * (64 / 576),
                    top: height * (10 / 1024),
                    width: width * (70 / 576),
                    height: height * (64 / 1024),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => openShopProfile(context, account: AccountKind.customer),
                      child: const SizedBox.expand(),
                    ),
                  ),
                  Positioned(
                    left: width * (380 / 576),
                    top: height * (16 / 1024),
                    width: width * (124 / 576),
                    height: height * (54 / 1024),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => _following = !_following),
                      child: _following
                          ? DecoratedBox(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Center(
                                child: Text(
                                  'Following',
                                  style: TextStyle(color: Color(0xFF1A1A1A), fontWeight: FontWeight.w700, fontSize: 14),
                                ),
                              ),
                            )
                          : const SizedBox.expand(),
                    ),
                  ),
                  Positioned(
                    left: width * (330 / 576),
                    top: height * (948 / 1024),
                    width: width * (230 / 576),
                    height: height * (62 / 1024),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _viewProduct,
                      child: const SizedBox.expand(),
                    ),
                  ),
                  PostActionHit(
                    left: width * (500 / 576),
                    top: height * (520 / 1024),
                    width: width * (70 / 576),
                    height: height * (90 / 1024),
                    icon: Icons.favorite_border,
                    activeIcon: Icons.favorite,
                    activeListenable: AlfaPostActions.liked,
                    countListenable: AlfaPostActions.likes,
                    onTap: AlfaPostActions.toggleLike,
                  ),
                  PostActionHit(
                    left: width * (500 / 576),
                    top: height * (608 / 1024),
                    width: width * (70 / 576),
                    height: height * (82 / 1024),
                    icon: Icons.chat_bubble_outline,
                    activeIcon: Icons.chat_bubble,
                    countListenable: AlfaPostActions.commentCount,
                    onTap: () => openPostComments(context),
                  ),
                  PostActionHit(
                    left: width * (500 / 576),
                    top: height * (690 / 1024),
                    width: width * (70 / 576),
                    height: height * (82 / 1024),
                    icon: Icons.send_outlined,
                    activeIcon: Icons.send,
                    countListenable: AlfaPostActions.shares,
                    onTap: () => openPostShare(context),
                  ),
                  PostActionHit(
                    left: width * (500 / 576),
                    top: height * (772 / 1024),
                    width: width * (70 / 576),
                    height: height * (96 / 1024),
                    icon: Icons.bookmark_border,
                    activeIcon: Icons.bookmark,
                    activeListenable: AlfaPostActions.saved,
                    label: 'Save',
                    onTap: () {
                      AlfaPostActions.toggleSave();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(AlfaPostActions.saved.value ? 'Post saved' : 'Removed from saved')),
                      );
                    },
                  ),
                  Positioned(
                    left: width * (16 / 576),
                    top: height * (900 / 1024),
                    width: width * (300 / 576),
                    height: height * (52 / 1024),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => openPostComments(context),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
