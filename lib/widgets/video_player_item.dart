import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Ekranı yan çevirmek için gerekli
import 'package:video_player/video_player.dart';
import '../models/media_model.dart';

class VideoPlayerItem extends StatefulWidget {
  final MediaModel media;
  final int currentIndex;
  final int itemIndex;

  const VideoPlayerItem({
    Key? key,
    required this.media,
    required this.currentIndex,
    required this.itemIndex,
  }) : super(key: key);

  @override
  State<VideoPlayerItem> createState() => _VideoPlayerItemState();
}

class _VideoPlayerItemState extends State<VideoPlayerItem> {
  VideoPlayerController? _controller;
  bool _isPlaying = true;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _handleVideoState();
  }

  @override
  void didUpdateWidget(covariant VideoPlayerItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentIndex != oldWidget.currentIndex) {
      _handleVideoState();
    }
  }

  void _handleVideoState() {
    int distance = (widget.currentIndex - widget.itemIndex).abs();

    if (distance == 0) {
      _initVideo(playNow: true);
    } else if (distance == 1) {
      _initVideo(playNow: false);
    } else {
      _disposeVideo();
    }
  }

  Future<void> _initVideo({required bool playNow}) async {
    if (_controller != null) {
      if (playNow) {
        _controller!.play();
        setState(() => _isPlaying = true);
      } else {
        _controller!.pause();
        setState(() => _isPlaying = false);
      }
      return;
    }

    final File? file = await widget.media.asset.file;
    if (file != null) {
      _controller = VideoPlayerController.file(file)..setLooping(true);
      await _controller!.initialize();

      if (mounted) {
        setState(() {
          _isInitialized = true;
        });

        if (widget.currentIndex == widget.itemIndex) {
          _controller!.play();
          setState(() => _isPlaying = true);
        }
      }
    }
  }

  void _disposeVideo() {
    if (_controller != null) {
      _controller!.pause();
      _controller!.dispose();
      _controller = null;
      if (mounted) {
        setState(() {
          _isInitialized = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _disposeVideo();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized || _controller == null) {
      return Container(
        color: Colors.black,
        child: widget.currentIndex == widget.itemIndex
            ? const Center(child: CircularProgressIndicator(color: Colors.tealAccent))
            : null,
      );
    }

    // Videonun genişliği yüksekliğinden büyükse (Yani yatay bir video ise)
    bool isLandscapeVideo = _controller!.value.aspectRatio > 1.0;

    return GestureDetector(
      onTap: () {
        setState(() {
          if (_controller!.value.isPlaying) {
            _controller!.pause();
            _isPlaying = false;
          } else {
            _controller!.play();
            _isPlaying = true;
          }
        });
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 1. VİDEO (Artık FittedBox yok, orijinal oranında ortalanıyor!)
          Container(
            color: Colors.black, // Arka plan siyah ki boşluklar sırıtsın
            child: Center(
              child: AspectRatio(
                aspectRatio: _controller!.value.aspectRatio,
                child: VideoPlayer(_controller!),
              ),
            ),
          ),

          // 2. DURAKLATILDIĞINDA ÇIKAN PLAY İKONU
          if (!_isPlaying && widget.currentIndex == widget.itemIndex)
            const Center(
              child: Icon(Icons.play_arrow_rounded, size: 80, color: Colors.white54),
            ),

          // 3. TAM EKRAN (YAN ÇEVİR) BUTONU
          // Sadece aktif videoda ve video yatay formattaysa sağ üstte görünsün
          if (widget.currentIndex == widget.itemIndex && isLandscapeVideo)
            Positioned(
              right: 16,
              top: 100, // Sağ üst köşede, Edit butonunun biraz altında
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.black45,
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  icon: const Icon(Icons.screen_rotation, color: Colors.white),
                  tooltip: "Yan Çevir",
                  onPressed: () {
                    // Tam ekran sayfasına gönderiyoruz
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => FullscreenVideoScreen(controller: _controller!),
                      ),
                    ).then((_) {
                      // Geri döndüğümüzde videonun oynatma/duraklatma durumunu UI'a tekrar senkronize et
                      setState(() {
                        _isPlaying = _controller!.value.isPlaying;
                      });
                    });
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ============================================================================
// VİDEOYU YAN ÇEVİRİP TAM EKRAN İZLEMEMİZİ SAĞLAYAN ÖZEL EKRAN
// ============================================================================
class FullscreenVideoScreen extends StatefulWidget {
  final VideoPlayerController controller;

  const FullscreenVideoScreen({Key? key, required this.controller}) : super(key: key);

  @override
  State<FullscreenVideoScreen> createState() => _FullscreenVideoScreenState();
}

class _FullscreenVideoScreenState extends State<FullscreenVideoScreen> {
  bool _showControls = true;

  @override
  void initState() {
    super.initState();
    // Ekran açılır açılmaz telefonu ZORLA YATAY MODA çeviriyoruz
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeRight,
      DeviceOrientation.landscapeLeft,
    ]);
  }

  @override
  void dispose() {
    // Sayfadan çıkarken telefonu tekrar DİKEY MODA döndürüyoruz
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: () {
          setState(() {
            _showControls = !_showControls; // Tıklayınca butonları gizle/göster
          });
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Video oynatıcı
            Center(
              child: AspectRatio(
                aspectRatio: widget.controller.value.aspectRatio,
                child: VideoPlayer(widget.controller),
              ),
            ),

            // Oynat / Durdur (Ortada görünmez tıklama alanı)
            if (_showControls)
              GestureDetector(
                onTap: () {
                  setState(() {
                    widget.controller.value.isPlaying ? widget.controller.pause() : widget.controller.play();
                  });
                },
                child: Container(
                  color: Colors.black26,
                  child: Center(
                    child: Icon(
                      widget.controller.value.isPlaying ? Icons.pause_circle_outline : Icons.play_circle_outline,
                      color: Colors.white,
                      size: 80,
                    ),
                  ),
                ),
              ),

            // Geri (Kapat) Butonu
            if (_showControls)
              Positioned(
                top: 20,
                left: 20,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white, size: 32, shadows: [Shadow(color: Colors.black, blurRadius: 4)]),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
          ],
        ),
      ),
    );
  }
}