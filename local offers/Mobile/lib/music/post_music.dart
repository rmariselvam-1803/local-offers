import 'music_controller.dart';
import 'post_music_stub.dart' if (dart.library.js_interop) 'post_music_web.dart'
    as platform;
export 'music_controller.dart';

PostMusicController createPostMusic() => platform.createPostMusic();
