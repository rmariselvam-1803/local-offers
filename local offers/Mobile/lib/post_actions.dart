import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AlfaPostActions {
  static final liked = ValueNotifier<bool>(false);
  static final saved = ValueNotifier<bool>(false);
  static final likes = ValueNotifier<int>(124);
  static final commentCount = ValueNotifier<int>(18);
  static final shares = ValueNotifier<int>(12);
  static final comments = ValueNotifier<List<String>>(<String>[]);

  static void toggleLike() {
    final next = !liked.value;
    liked.value = next;
    likes.value += next ? 1 : -1;
  }

  static void toggleSave() {
    saved.value = !saved.value;
  }

  static void addComment(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    comments.value = [trimmed, ...comments.value];
    commentCount.value += 1;
  }

  static void addShare() {
    shares.value += 1;
  }
}

class OwnerPostActions {
  static final liked = ValueNotifier<bool>(false);
  static final saved = ValueNotifier<bool>(false);
  static final likes = ValueNotifier<int>(256);
  static final commentCount = ValueNotifier<int>(32);
  static final shares = ValueNotifier<int>(45);
  static final comments = ValueNotifier<List<String>>(<String>[]);

  static void toggleLike() {
    final next = !liked.value;
    liked.value = next;
    likes.value += next ? 1 : -1;
  }

  static void toggleSave() {
    saved.value = !saved.value;
  }

  static void addComment(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    comments.value = [trimmed, ...comments.value];
    commentCount.value += 1;
  }

  static void addShare() {
    shares.value += 1;
  }
}

String formatPostCount(int count) {
  if (count >= 1000) {
    final value = count / 1000;
    final text = value >= 10 ? value.round().toString() : value.toStringAsFixed(1);
    return '${text}K';
  }
  return '$count';
}

void openPostComments(
  BuildContext context, {
  ValueNotifier<List<String>>? comments,
  void Function(String text)? onSend,
}) {
  final itemsList = comments ?? AlfaPostActions.comments;
  final controller = TextEditingController();
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
    builder: (context) {
      return Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: ValueListenableBuilder<List<String>>(
          valueListenable: itemsList,
          builder: (context, items, _) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Comments', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A))),
                  const SizedBox(height: 10),
                  if (items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text('No comments yet', style: TextStyle(color: Color(0xFF1A1A1A), fontWeight: FontWeight.w600)),
                    )
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 220),
                      child: ListView(
                        shrinkWrap: true,
                        children: [
                          for (final item in items)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(item, style: const TextStyle(color: Color(0xFF1A1A1A), fontWeight: FontWeight.w600)),
                            ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: controller,
                          style: const TextStyle(color: Color(0xFF1A1A1A), fontWeight: FontWeight.w600),
                          decoration: const InputDecoration(
                            hintText: 'Add a comment...',
                            hintStyle: TextStyle(color: Color(0xFF9AA0A8)),
                            filled: true,
                            fillColor: Color(0xFFF4F4F5),
                            border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12)), borderSide: BorderSide.none),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: const Color(0xFFFF2D55)),
                        onPressed: () {
                          final text = controller.text;
                          if (onSend != null) {
                            onSend(text);
                          } else {
                            AlfaPostActions.addComment(text);
                          }
                          controller.clear();
                        },
                        child: const Text('Send'),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      );
    },
  ).whenComplete(controller.dispose);
}

class PostActionHit extends StatelessWidget {
  const PostActionHit({
    super.key,
    required this.left,
    required this.top,
    required this.width,
    required this.height,
    required this.icon,
    required this.activeIcon,
    required this.onTap,
    this.activeListenable,
    this.countListenable,
    this.label,
  });

  final double left;
  final double top;
  final double width;
  final double height;
  final IconData icon;
  final IconData activeIcon;
  final VoidCallback onTap;
  final ValueNotifier<bool>? activeListenable;
  final ValueNotifier<int>? countListenable;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: left,
      top: top,
      width: width,
      height: height,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ListenableBuilder(
          listenable: Listenable.merge([
            if (activeListenable != null) activeListenable!,
            if (countListenable != null) countListenable!,
          ]),
          builder: (context, _) {
            final active = activeListenable?.value ?? false;
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  active ? activeIcon : icon,
                  color: active && activeIcon == Icons.favorite ? const Color(0xFFFF2D55) : Colors.white,
                  size: height * 0.42,
                  shadows: const [Shadow(color: Colors.black54, blurRadius: 6)],
                ),
                if (countListenable != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(8)),
                    child: Text(
                      formatPostCount(countListenable!.value),
                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                    ),
                  ),
                if (label != null)
                  Text(
                    label!,
                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700, shadows: [Shadow(color: Colors.black54, blurRadius: 4)]),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

void openPostShare(BuildContext context, {String body = 'Branded Shirts Flat 50% OFF at Alfa Textiles, Palayamkottai.', VoidCallback? onShared}) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
    builder: (context) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Share this offer', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A))),
            const SizedBox(height: 8),
            Text(
              body,
              style: const TextStyle(color: Color(0xFF1A1A1A), fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFFFF2D55)),
                onPressed: () async {
                  try {
                    await Clipboard.setData(ClipboardData(text: '$body\nhttps://freshlyfish.starlosoft.com/local-offers/'));
                  } catch (_) {
                    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not copy. Please try again.')));
                    return;
                  }
                  if (onShared != null) {
                    onShared();
                  } else {
                    AlfaPostActions.addShare();
                  }
                  if (context.mounted) Navigator.pop(context);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Link copied')));
                  }
                },
                child: const Text('Copy link'),
              ),
            ),
          ],
        ),
      );
    },
  );
}
