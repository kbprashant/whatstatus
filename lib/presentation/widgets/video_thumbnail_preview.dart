import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_thumbnail/video_thumbnail.dart' as vt;

import '../../core/platform/saf_channel.dart';

/// Generates and shows a real frame thumbnail for a video status, instead
/// of a generic placeholder. `video_thumbnail` needs an actual file path,
/// so for SAF-backed (`content://`) videos we copy the bytes to a temp
/// file first; for plain file paths (the common case pre-Android 11) we
/// hand the path straight through.
///
/// Caches results two ways so this doesn't redo expensive extraction work
/// constantly:
/// - an in-memory map, so it doesn't regenerate every time this widget is
///   recreated as the grid recycles off-screen items while scrolling.
/// - a disk cache file, so it doesn't regenerate from scratch on every
///   app relaunch either.
class VideoThumbnailPreview extends StatefulWidget {
  final String contentUri;
  const VideoThumbnailPreview({super.key, required this.contentUri});

  @override
  State<VideoThumbnailPreview> createState() => _VideoThumbnailPreviewState();
}

class _VideoThumbnailPreviewState extends State<VideoThumbnailPreview> {
  static final _safChannel = SafChannel();
  static final Map<String, Uint8List> _memoryCache = {};

  Uint8List? _bytes;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    final cached = _memoryCache[widget.contentUri];
    if (cached != null) {
      _bytes = cached;
    } else {
      _generate();
    }
  }

  Future<void> _generate() async {
    try {
      final diskCached = await _readFromDiskCache(widget.contentUri);
      if (diskCached != null) {
        _memoryCache[widget.contentUri] = diskCached;
        if (mounted) setState(() => _bytes = diskCached);
        return;
      }

      final sourcePath = widget.contentUri.startsWith('content://')
          ? await _copyToTempFile(widget.contentUri)
          : widget.contentUri;

      final bytes = await vt.VideoThumbnail.thumbnailData(
        video: sourcePath,
        imageFormat: vt.ImageFormat.JPEG,
        maxWidth: 400,
        quality: 60,
      );

      if (bytes != null) {
        _memoryCache[widget.contentUri] = bytes;
        // ignore: unawaited_futures
        _writeToDiskCache(widget.contentUri, bytes);
      }

      if (mounted) setState(() => _bytes = bytes);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  String _cacheFileName(String uri) {
    final hash = uri.hashCode.toUnsigned(32).toRadixString(16);
    return 'whatstatus_thumb_$hash.jpg';
  }

  Future<Uint8List?> _readFromDiskCache(String uri) async {
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/${_cacheFileName(uri)}');
      if (await file.exists()) {
        return await file.readAsBytes();
      }
    } catch (_) {
      // Cache miss or unreadable - fall through to regenerating normally.
    }
    return null;
  }

  Future<void> _writeToDiskCache(String uri, Uint8List bytes) async {
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/${_cacheFileName(uri)}');
      await file.writeAsBytes(bytes);
    } catch (_) {
      // Non-fatal - worst case we just regenerate next time.
    }
  }

  Future<String> _copyToTempFile(String uri) async {
    final bytes = await _safChannel.readFileBytes(uri);
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/thumb_src_${uri.hashCode}.mp4');
    await file.writeAsBytes(bytes);
    return file.path;
  }

  @override
  Widget build(BuildContext context) {
    if (_bytes != null) {
      return Image.memory(_bytes!, fit: BoxFit.cover);
    }
    if (_failed) {
      return Container(
        color: Colors.black87,
        alignment: Alignment.center,
        child: const Icon(Icons.videocam_off, color: Colors.white38, size: 28),
      );
    }
    return Container(
      color: Colors.black87,
      alignment: Alignment.center,
      child: const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white54),
      ),
    );
  }
}
