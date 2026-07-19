import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/platform/saf_channel.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/status_item.dart';
import '../../../domain/usecases/share_status.dart';
import '../../state/status_list_provider.dart';
import 'package:provider/provider.dart';

/// Full-screen preview.
///
/// Images: FutureBuilder + Image.memory via SAF channel.
///
/// Videos: media_kit (libmpv). Unlike the stock video_player plugin which
/// relies on ExoPlayer's hardware codec pipeline, libmpv bundles its own
/// software decoders and plays all H.264 profiles (including High-Profile
/// avc1.64001F) on every Android device, regardless of what hardware codecs
/// the device supports.
///
/// For SAF content:// URIs the bytes are copied to a temp file once; libmpv
/// then reads from the local path, which is the most stable approach.
class StatusPreviewScreen extends StatefulWidget {
  final StatusItem item;
  const StatusPreviewScreen({super.key, required this.item});

  @override
  State<StatusPreviewScreen> createState() => _StatusPreviewScreenState();
}

class _StatusPreviewScreenState extends State<StatusPreviewScreen> {
  final _shareStatus = const ShareStatus();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          Expanded(child: _buildMedia()),
          _ActionBar(item: widget.item, shareStatus: _shareStatus),
        ],
      ),
    );
  }

  Widget _buildMedia() {
    if (widget.item.type == StatusMediaType.image) {
      return _ImagePreview(contentUri: widget.item.contentUri);
    }
    return _VideoPreview(contentUri: widget.item.contentUri);
  }
}

// ── Video preview ──────────────────────────────────────────────────────────

/// Plays a video with media_kit (libmpv).
///
/// For content:// URIs, bytes are copied to a temp file first because
/// libmpv on Android reads from the local filesystem most reliably. The
/// temp file is deleted when this widget is disposed.
class _VideoPreview extends StatefulWidget {
  final String contentUri;
  const _VideoPreview({required this.contentUri});

  @override
  State<_VideoPreview> createState() => _VideoPreviewState();
}

class _VideoPreviewState extends State<_VideoPreview> {
  static final _safChannel = SafChannel();

  late final Player _player;
  late final VideoController _videoController;

  bool _ready = false;
  String? _error;
  File? _tempFile;

  @override
  void initState() {
    super.initState();
    _player = Player();
    _videoController = VideoController(_player);
    _loadAndPlay();
  }

  Future<void> _loadAndPlay() async {
    try {
      final uri = widget.contentUri;
      String playPath;

      if (uri.startsWith('content://')) {
        // Copy SAF bytes to a temp file so libmpv can read it reliably.
        final bytes = await _safChannel.readFileBytes(uri);
        final dir = await getTemporaryDirectory();
        final ext = uri.contains('.') ? uri.split('.').last.split('?').first : 'mp4';
        final temp = File('${dir.path}/ws_mk_${uri.hashCode}.$ext');
        await temp.writeAsBytes(bytes);
        _tempFile = temp;
        playPath = temp.path;
      } else {
        playPath = uri;
      }

      await _player.open(Media(playPath), play: true);
      if (mounted) setState(() => _ready = true);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  @override
  void dispose() {
    _player.dispose();
    _tempFile?.delete().ignore();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.videocam_off_rounded,
                  color: Colors.white38, size: 56),
              const SizedBox(height: 16),
              const Text(
                'Could not play this video',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 16,
                    fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white38, fontSize: 11),
                maxLines: 5,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      );
    }

    if (!_ready) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.green),
      );
    }

    return GestureDetector(
      onTap: () {
        _player.state.playing ? _player.pause() : _player.play();
      },
      child: Video(
        controller: _videoController,
        controls: AdaptiveVideoControls,
      ),
    );
  }
}

// ── Image preview ──────────────────────────────────────────────────────────

class _ImagePreview extends StatefulWidget {
  final String contentUri;
  const _ImagePreview({required this.contentUri});

  @override
  State<_ImagePreview> createState() => _ImagePreviewState();
}

class _ImagePreviewState extends State<_ImagePreview> {
  static final _safChannel = SafChannel();
  late final Future<Uint8List> _bytesFuture;

  @override
  void initState() {
    super.initState();
    _bytesFuture = _loadBytes();
  }

  Future<Uint8List> _loadBytes() async {
    if (widget.contentUri.startsWith('content://')) {
      return _safChannel.readFileBytes(widget.contentUri);
    } else {
      return File(widget.contentUri).readAsBytes();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List>(
      future: _bytesFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.broken_image,
                      color: Colors.white38, size: 56),
                  const SizedBox(height: 12),
                  const Text('Could not load image',
                      style: TextStyle(color: Colors.white, fontSize: 14)),
                  const SizedBox(height: 8),
                  Text(snapshot.error.toString(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Colors.white38, fontSize: 11),
                      maxLines: 5,
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          );
        }

        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.green),
          );
        }

        return InteractiveViewer(
          minScale: 0.5,
          maxScale: 4.0,
          child: Center(
            child: Image.memory(
              snapshot.data!,
              fit: BoxFit.contain,
              errorBuilder: (ctx, err, st) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.broken_image,
                        color: Colors.white38, size: 48),
                    const SizedBox(height: 8),
                    Text(err.toString(),
                        style: const TextStyle(
                            color: Colors.white38, fontSize: 11),
                        textAlign: TextAlign.center,
                        maxLines: 4),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ── Bottom action bar ──────────────────────────────────────────────────────

class _ActionBar extends StatelessWidget {
  final StatusItem item;
  final ShareStatus shareStatus;

  const _ActionBar({required this.item, required this.shareStatus});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
        color: Colors.black,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _ActionButton(
              icon: Icons.download_rounded,
              label: 'Save',
              onTap: () async {
                final provider = context.read<StatusListProvider>();
                final path = await provider.save(item);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Saved to $path')),
                );
              },
            ),
            _ActionButton(
              icon: Icons.share_outlined,
              label: 'Share',
              onTap: () => shareStatus(item),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionButton(
      {required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppColors.green),
            const SizedBox(height: 4),
            Text(label,
                style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
