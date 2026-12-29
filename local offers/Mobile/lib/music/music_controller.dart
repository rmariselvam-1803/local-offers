import 'package:flutter/foundation.dart';

abstract class PostMusicController extends ChangeNotifier {
  String? get sourceUrl => null;
  String? get name;
  String? get error;
  bool get playing;
  bool get busy;
  double get duration;
  double get position;
  Future<void> pick();
  Future<void> toggle();
  void pause();
  void seek(double seconds);
  void clear();
}
