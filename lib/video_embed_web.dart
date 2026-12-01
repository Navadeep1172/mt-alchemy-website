import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

/// View types already registered with the platform view registry. Registering
/// the same view type twice throws, so we guard against it.
final Set<String> _registered = <String>{};

/// Builds a real YouTube `<iframe>` for [videoId] as a web platform view.
Widget buildVideoEmbed(String videoId) {
  final viewType = 'mta-youtube-$videoId';
  if (_registered.add(viewType)) {
    ui_web.platformViewRegistry.registerViewFactory(viewType, (int viewId) {
      final iframe = web.HTMLIFrameElement()
        ..src = 'https://www.youtube-nocookie.com/embed/$videoId'
            '?rel=0&modestbranding=1&playsinline=1'
        ..title = 'Lecture video'
        ..allow = 'accelerometer; autoplay; clipboard-write; encrypted-media; '
            'gyroscope; picture-in-picture; web-share'
        ..allowFullscreen = true
        ..referrerPolicy = 'strict-origin-when-cross-origin';
      iframe.style.cssText = 'border:0; width:100%; height:100%;';
      return iframe;
    });
  }
  return HtmlElementView(viewType: viewType);
}

/// Opens [url] in a new browser tab.
void openExternal(String url) {
  web.window.open(url, '_blank', 'noopener,noreferrer');
}

/// Saves generated learner material (for example lecture notes) to the
/// browser's downloads using a data URL, so no server upload is required.
void downloadFile(String filename, Uint8List bytes, String mime) {
  final link = web.document.createElement('a') as web.HTMLAnchorElement
    ..href = 'data:$mime;base64,${base64Encode(bytes)}'
    ..download = filename;
  web.document.body?.appendChild(link);
  link.click();
  link.remove();
}
