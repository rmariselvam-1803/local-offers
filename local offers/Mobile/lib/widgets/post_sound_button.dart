import 'package:flutter/material.dart';
import '../music/feed_sound.dart';

class PostSoundButton extends StatefulWidget {
  const PostSoundButton(
      {super.key, required this.muted, required this.active, this.sourceUrl});
  final ValueNotifier<bool> muted;
  final bool active;
  final String? sourceUrl;
  @override
  State<PostSoundButton> createState() => _PostSoundButtonState();
}

class _PostSoundButtonState extends State<PostSoundButton> {
  late final _sound = FeedSound((error) {
    if (mounted) {
      widget.muted.value = true;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
    }
  }, sourceUrl: widget.sourceUrl);
  bool _routeActive = true;
  @override
  void initState() {
    super.initState();
    widget.muted.addListener(_update);
  }

  void _update() {
    _sound.update(widget.active && _routeActive, widget.muted.value);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _routeActive = TickerMode.valuesOf(context).enabled;
    _update();
  }

  @override
  void didUpdateWidget(PostSoundButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    _update();
  }

  @override
  void dispose() {
    widget.muted.removeListener(_update);
    _sound.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: widget.muted,
        builder: (context, muted, _) => Material(
            color: const Color(0x88000000),
            shape: const CircleBorder(),
            child: IconButton(
              tooltip: muted ? 'Unmute post audio' : 'Mute post audio',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 36, height: 36),
              onPressed: () => widget.muted.value = !muted,
              icon: Icon(
                  muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                  size: 18,
                  color: Colors.white),
            )),
      );
}
