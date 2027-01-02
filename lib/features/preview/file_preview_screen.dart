import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';
import '../../core/models/drive_file.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/drive_theme.dart';
import '../widgets/file_list_tile.dart';

class FilePreviewScreen extends StatefulWidget {
  final DriveFile file;
  final AppBackend? backend;

  const FilePreviewScreen({
    super.key,
    required this.file,
    this.backend,
  });

  @override
  State<FilePreviewScreen> createState() => _FilePreviewScreenState();
}

class _FilePreviewScreenState extends State<FilePreviewScreen> {
  late DriveFile _currentFile;
  bool _isDownloading = false;
  String? _error;
  Timer? _pollTimer;
  PdfControllerPinch? _pdfController;
  VideoPlayerController? _videoController;
  bool _isMuted = false;

  @override
  void initState() {
    super.initState();
    _currentFile = widget.file;
    _initOrDownload();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _pdfController?.dispose();
    _videoController?.removeListener(_onVideoTick);
    _videoController?.dispose();
    super.dispose();
  }

  void _onVideoTick() {
    if (mounted) setState(() {});
  }

  bool _hasLocalFile(DriveFile f) {
    final p = f.localPath;
    if (p == null || p.isEmpty) return false;
    final file = File(p);
    return file.existsSync() && file.lengthSync() > 0;
  }

  Future<void> _initOrDownload() async {
    if (_hasLocalFile(_currentFile)) {
      _initMediaController(_currentFile.localPath!);
      return;
    }

    final backend = widget.backend;
    if (backend == null) return;

    setState(() {
      _isDownloading = true;
      _error = null;
    });

    try {
      await backend.driveRepository.downloadFile(_currentFile);
      _pollTimer = Timer.periodic(const Duration(milliseconds: 500), (t) async {
        final updated = await backend.driveRepository.getFileRecord(
          _currentFile.chatId,
          _currentFile.messageId,
        );
        if (updated == null || !mounted) return;
        setState(() => _currentFile = updated);

        if (_hasLocalFile(updated)) {
          t.cancel();
          setState(() => _isDownloading = false);
          _initMediaController(updated.localPath!);
        } else if (updated.transferStatus == TransferStatus.failed) {
          t.cancel();
          setState(() {
            _isDownloading = false;
            _error = 'Gagal mengunduh file dari Telegram';
          });
        }
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _isDownloading = false;
          _error = 'Gagal mengunduh: $e';
        });
      }
    }
  }

  Future<void> _initMediaController(String path) async {
    if (_currentFile.type == DriveFileType.pdf && _pdfController == null) {
      final ctrl = PdfControllerPinch(
        document: PdfDocument.openFile(path),
      );
      if (mounted) setState(() => _pdfController = ctrl);
    } else if (_currentFile.type == DriveFileType.video &&
        _videoController == null) {
      final ctrl = VideoPlayerController.file(File(path));
      await ctrl.initialize();
      ctrl.addListener(_onVideoTick);
      await ctrl.play();
      if (mounted) setState(() => _videoController = ctrl);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DriveTheme.surfaceWhite,
      appBar: AppBar(
        title: Text(
          _currentFile.displayName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (_hasLocalFile(_currentFile))
            IconButton(
              icon: const Icon(Icons.share_outlined),
              onPressed: () {
                SharePlus.instance.share(
                  ShareParams(files: [XFile(_currentFile.localPath!)]),
                );
              },
            ),
        ],
      ),
      body: Center(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: DriveTheme.pdfRed),
            const SizedBox(height: 12),
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _initOrDownload,
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      );
    }

    if (!_hasLocalFile(_currentFile)) {
      if (_isDownloading || widget.backend != null) {
        final pct = (_currentFile.transferProgress * 100).round();
        return Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DriveFileIcon(type: _currentFile.type, size: 52),
              const SizedBox(height: 20),
              LinearProgressIndicator(
                value: _currentFile.transferProgress > 0
                    ? _currentFile.transferProgress
                    : null,
              ),
              const SizedBox(height: 12),
              Text(
                pct > 0 ? 'Mengunduh file... $pct%' : 'Mengunduh dari Telegram...',
                style: const TextStyle(color: DriveTheme.textSecondary),
              ),
            ],
          ),
        );
      }

      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DriveFileIcon(type: _currentFile.type, size: 56),
          const SizedBox(height: 16),
          Text(
            _currentFile.displayName,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 8),
          const Text(
            'Unduh file terlebih dahulu untuk melihat pratinjau lokal',
            style: TextStyle(color: DriveTheme.textSecondary),
          ),
        ],
      );
    }

    final path = _currentFile.localPath!;
    if (_currentFile.type == DriveFileType.image) {
      return InteractiveViewer(
        child: Image.file(
          File(path),
          errorBuilder: (_, __, ___) => Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.broken_image_outlined,
                  size: 48,
                  color: DriveTheme.pdfRed,
                ),
                const SizedBox(height: 12),
                const Text('Gagal memuat gambar lokal'),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _initOrDownload,
                  child: const Text('Unduh ulang'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_currentFile.type == DriveFileType.pdf && _pdfController != null) {
      return PdfViewPinch(controller: _pdfController!);
    }

    if (_currentFile.type == DriveFileType.video &&
        _videoController != null &&
        _videoController!.value.isInitialized) {
      final ctrl = _videoController!;
      final val = ctrl.value;
      final durationMs = val.duration.inMilliseconds.clamp(1, 1 << 31);
      final positionMs = val.position.inMilliseconds.clamp(0, durationMs);
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: AspectRatio(
              aspectRatio: val.aspectRatio,
              child: VideoPlayer(ctrl),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                Slider(
                  value: positionMs.toDouble(),
                  max: durationMs.toDouble(),
                  onChanged: (v) =>
                      ctrl.seekTo(Duration(milliseconds: v.round())),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _formatDuration(val.position),
                        style: const TextStyle(
                          fontSize: 12,
                          color: DriveTheme.textSecondary,
                        ),
                      ),
                      Text(
                        _formatDuration(val.duration),
                        style: const TextStyle(
                          fontSize: 12,
                          color: DriveTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.replay_10),
                      onPressed: () {
                        final target =
                            val.position - const Duration(seconds: 10);
                        ctrl.seekTo(
                          target < Duration.zero ? Duration.zero : target,
                        );
                      },
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      iconSize: 32,
                      icon: Icon(
                        val.isPlaying ? Icons.pause : Icons.play_arrow,
                      ),
                      onPressed: () {
                        setState(() {
                          val.isPlaying ? ctrl.pause() : ctrl.play();
                        });
                      },
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.forward_10),
                      onPressed: () {
                        final target =
                            val.position + const Duration(seconds: 10);
                        ctrl.seekTo(
                          target > val.duration ? val.duration : target,
                        );
                      },
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: Icon(
                        _isMuted ? Icons.volume_off : Icons.volume_up,
                      ),
                      onPressed: () {
                        setState(() {
                          _isMuted = !_isMuted;
                          ctrl.setVolume(_isMuted ? 0.0 : 1.0);
                        });
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      );
    }

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DriveFileIcon(type: _currentFile.type, size: 56),
          const SizedBox(height: 16),
          Text(
            _currentFile.displayName,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () {
              SharePlus.instance.share(ShareParams(files: [XFile(path)]));
            },
            icon: const Icon(Icons.open_in_new),
            label: const Text('Buka dengan Aplikasi Lain'),
          ),
        ],
      ),
    );
  }

  String _formatDuration(Duration d) {
    final totalSec = d.inSeconds;
    final mins = (totalSec ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSec % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }
}
