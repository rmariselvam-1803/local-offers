import 'package:flutter/material.dart';
import '../music/music_controller.dart';

class PostMusicCard extends StatelessWidget {
  const PostMusicCard({super.key, required this.music, this.preview = false});
  final PostMusicController music;
  final bool preview;

  String _time(double value) {
    final seconds = value.floor();
    return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: music,
      builder: (context, _) {
        if (preview && music.name == null) return const SizedBox.shrink();
        return Container(
          key: ValueKey(preview ? 'preview-music' : 'add-media-music'),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: const Color(0xFFFFF1F3),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFFDDE3))),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.music_note_rounded,
                  color: Color(0xFFFF2B3A), size: 23),
              const SizedBox(width: 8),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(preview ? 'Post music' : 'Add Music',
                        style: const TextStyle(
                            color: Color(0xFF1A1A1A),
                            fontWeight: FontWeight.w700)),
                    Text(music.name ?? 'Choose a song from your device',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Color(0xFF6B7280), fontSize: 12)),
                  ])),
              if (!preview)
                TextButton(
                    onPressed: music.busy ? null : music.pick,
                    child: Text(music.busy
                        ? 'Choosing…'
                        : music.name == null
                            ? 'Add'
                            : 'Change')),
            ]),
            if (music.name != null) ...[
              const SizedBox(height: 6),
              Row(children: [
                IconButton(
                    tooltip: music.playing ? 'Pause music' : 'Play music',
                    onPressed: music.toggle,
                    icon: Icon(
                        music.playing
                            ? Icons.pause_circle_filled
                            : Icons.play_circle_fill,
                        color: const Color(0xFFFF2B3A),
                        size: 32)),
                Expanded(
                    child: Slider(
                        semanticFormatterCallback: (value) => _time(value),
                        value: music.position.clamp(0, music.duration),
                        max: music.duration > 0 ? music.duration : 1,
                        onChanged: music.duration > 0 ? music.seek : null)),
                Text('${_time(music.position)} / ${_time(music.duration)}',
                    style: const TextStyle(
                        color: Color(0xFF6B7280), fontSize: 11)),
                if (!preview)
                  IconButton(
                      tooltip: 'Remove music',
                      onPressed: music.clear,
                      icon: const Icon(Icons.close, size: 20)),
              ]),
            ] else if (!preview)
              const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text('Optional · Audio up to 25 MB',
                      style:
                          TextStyle(color: Color(0xFF9AA0A8), fontSize: 11))),
            if (music.error != null)
              Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(music.error!,
                      style: const TextStyle(
                          color: Color(0xFFC62828), fontSize: 12))),
          ]),
        );
      });
}
