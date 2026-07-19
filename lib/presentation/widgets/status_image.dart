import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/platform/saf_channel.dart';

/// Renders a status image regardless of whether it's a plain file path
/// or a SAF `content://` uri. Used by both the grid tile and the preview
/// screen so there's exactly one place that knows how to load either kind
/// of source - previously the preview screen had a separate, unfinished
/// stub for the content:// case that just showed a placeholder icon.
class StatusImage extends StatelessWidget {
  final String contentUri;
  final BoxFit fit;

  const StatusImage({super.key, required this.contentUri, this.fit = BoxFit.cover});

  @override
  Widget build(BuildContext context) {
    if (contentUri.startsWith('content://')) {
      return Image(
        image: _SafImageProvider(contentUri),
        fit: fit,
        errorBuilder: (context, error, stackTrace) => _ErrorPlaceholder(error: error),
      );
    }
    return Image.file(
      File(contentUri),
      fit: fit,
      errorBuilder: (context, error, stackTrace) => _ErrorPlaceholder(error: error),
    );
  }
}

class _ErrorPlaceholder extends StatelessWidget {
  final Object error;
  const _ErrorPlaceholder({required this.error});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black54,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.broken_image, color: Colors.white54, size: 32),
          const SizedBox(height: 8),
          Text(
            error.toString(),
            style: const TextStyle(color: Colors.white70, fontSize: 10),
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _SafImageProvider extends ImageProvider<_SafImageProvider> {
  final String uri;
  static final _safChannel = SafChannel();

  const _SafImageProvider(this.uri);

  @override
  Future<_SafImageProvider> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(_SafImageProvider key, ImageDecoderCallback decode) {
    return MultiFrameImageStreamCompleter(
      codec: _loadCodec(decode),
      scale: 1.0,
    );
  }

  Future<ui.Codec> _loadCodec(ImageDecoderCallback decode) async {
    final bytes = await _safChannel.readFileBytes(uri);
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    return decode(buffer);
  }

  @override
  bool operator ==(Object other) => other is _SafImageProvider && other.uri == uri;

  @override
  int get hashCode => uri.hashCode;
}
