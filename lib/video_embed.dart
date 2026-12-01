import 'dart:typed_data';

import 'package:flutter/widgets.dart';

// On the web we render a real embedded YouTube iframe; everywhere else (native
// builds and widget tests) we fall back to a lightweight placeholder so the
// project still compiles and renders on every platform.
import 'video_embed_stub.dart'
    if (dart.library.js_interop) 'video_embed_web.dart' as impl;

/// Renders an inline YouTube player for the given [videoId].
class VideoEmbed extends StatelessWidget {
  final String videoId;
  const VideoEmbed({super.key, required this.videoId});

  @override
  Widget build(BuildContext context) => impl.buildVideoEmbed(videoId);
}

/// Opens [url] in a new browser tab. No-op on platforms without a browser.
void openExternal(String url) => impl.openExternal(url);

/// Downloads generated learner material on the web; a no-op elsewhere.
void downloadFile(String filename, Uint8List bytes, String mime) =>
    impl.downloadFile(filename, bytes, mime);
