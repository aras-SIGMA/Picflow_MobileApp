import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

/// Inline player for photo items with `media_type = 'video'`. The poster is
/// shown until the first frame is ready, so the feed never renders a blank box.
class VideoPlayerWidget extends StatefulWidget {
  final String videoUrl;
  final String? posterUrl;
  final BoxFit fit;

  const VideoPlayerWidget({
    super.key,
    required this.videoUrl,
    this.posterUrl,
    this.fit = BoxFit.cover,
  });

  @override
  State<VideoPlayerWidget> createState() => _VideoPlayerWidgetState();
}

class _VideoPlayerWidgetState extends State<VideoPlayerWidget> {
  VideoPlayerController? _controller;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  @override
  void didUpdateWidget(covariant VideoPlayerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoUrl == widget.videoUrl) return;
    _controller?.dispose();
    _controller = null;
    _hasError = false;
    _initialize();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _initialize() async {
    final controller = VideoPlayerController.networkUrl(
      Uri.parse(widget.videoUrl),
    );
    _controller = controller;
    try {
      await controller.initialize();
      if (!mounted) return;
      setState(() {});
    } catch (_) {
      if (!mounted) return;
      setState(() => _hasError = true);
    }
  }

  Widget _buildPoster({IconData icon = Icons.play_circle_outline}) {
    final poster = widget.posterUrl;
    return Stack(
      alignment: Alignment.center,
      fit: StackFit.expand,
      children: [
        if (poster != null && poster.isNotEmpty)
          CachedNetworkImage(
            imageUrl: poster,
            fit: widget.fit,
            errorWidget: (context, url, error) => const SizedBox.shrink(),
          ),
        IgnorePointer(
          child: Icon(
            icon,
            size: 56,
            color: Colors.white.withValues(alpha: 0.8),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_hasError) return _buildPoster(icon: Icons.broken_image_outlined);

    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return _buildPoster();
    }

    return GestureDetector(
      onTap: () => setState(() {
        if (controller.value.isPlaying) {
          controller.pause();
        } else {
          controller.play();
        }
      }),
      child: Stack(
        alignment: Alignment.center,
        fit: StackFit.expand,
        children: [
          FittedBox(
            fit: widget.fit,
            clipBehavior: Clip.hardEdge,
            child: SizedBox(
              width: controller.value.size.width,
              height: controller.value.size.height,
              child: VideoPlayer(controller),
            ),
          ),
          if (!controller.value.isPlaying)
            const IgnorePointer(
              child: Icon(
                Icons.play_circle_fill,
                size: 56,
                color: Colors.white70,
              ),
            ),
        ],
      ),
    );
  }
}
