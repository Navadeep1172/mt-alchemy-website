import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'theme.dart';

/// Non-web fallback for [VideoEmbed]. The real iframe is only available on the
/// web (see `video_embed_web.dart`); native builds and widget tests show this
/// styled placeholder instead.
Widget buildVideoEmbed(String videoId) => Container(
      color: Brand.green,
      alignment: Alignment.center,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.play_circle_fill, size: 64, color: Brand.clay),
        const SizedBox(height: 10),
        Text('Video lecture', style: body(14, color: Colors.white70)),
      ]),
    );

/// No browser to open on non-web platforms.
void openExternal(String url) {}

/// Native builds show the notes preview dialog only; file download is web-only.
void downloadFile(String filename, Uint8List bytes, String mime) {}
