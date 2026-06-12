import 'package:chewie/chewie.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/features/shared/media/data/models/media_item_model.dart';

/// Full-screen video player using Chewie (wraps VideoPlayerController).
/// Route: /classroom/video-player  (extra: MediaItemModel)
class VideoPlayerScreen extends StatefulWidget {
  const VideoPlayerScreen({super.key, required this.item});

  final MediaItemModel item;

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  VideoPlayerController? _vpCtrl;
  ChewieController? _chewieCtrl;
  bool _error = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
      DeviceOrientation.portraitUp,
    ]);
    _init();
  }

  Future<void> _init() async {
    try {
      final uri = Uri.parse(widget.item.url);
      final vp = uri.scheme.startsWith('http')
          ? VideoPlayerController.networkUrl(uri)
          : VideoPlayerController.contentUri(uri);

      await vp.initialize();
      final chewie = ChewieController(
        videoPlayerController: vp,
        autoPlay: true,
        looping: false,
        allowFullScreen: true,
        deviceOrientationsAfterFullScreen: [DeviceOrientation.portraitUp],
        placeholder: Container(color: Colors.black),
        materialProgressColors: ChewieProgressColors(
          playedColor: AppColors.primary,
          handleColor: AppColors.primary,
          backgroundColor: Colors.white24,
          bufferedColor: Colors.white38,
        ),
      );
      if (mounted) {
        setState(() {
          _vpCtrl = vp;
          _chewieCtrl = chewie;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _error = true);
    }
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    _chewieCtrl?.dispose();
    _vpCtrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          widget.item.title,
          style: const TextStyle(fontSize: 15),
        ),
      ),
      body: _error
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline,
                      color: Colors.white70, size: 48),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'media.video_error'.tr(),
                    style: const TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _error = false;
                        _loading = true;
                      });
                      _init();
                    },
                    child: const Text('Réessayer',
                        style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            )
          : _loading
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.primary))
              : SafeArea(
                  child: Chewie(controller: _chewieCtrl!),
                ),
    );
  }
}
