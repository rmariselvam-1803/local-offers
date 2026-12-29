import 'package:flutter/material.dart';

class PostPhoto extends StatelessWidget {
  const PostPhoto(this.source,
      {super.key, this.width, this.height, this.fit = BoxFit.cover});
  final String source;
  final double? width, height;
  final BoxFit fit;
  static ImageProvider providerFor(String source) {
    if (source.startsWith('assets/')) return AssetImage(source);
    return NetworkImage(source);
  }

  @override
  Widget build(BuildContext context) {
    Widget error(BuildContext context, Object error, StackTrace? stack) =>
        const ColoredBox(
            color: Color(0xFFF1F2F6),
            child: Center(
                child: Icon(Icons.broken_image_outlined, color: Colors.grey)));
    return Image(
        image: providerFor(source),
        width: width,
        height: height,
        fit: fit,
        errorBuilder: error);
  }
}
