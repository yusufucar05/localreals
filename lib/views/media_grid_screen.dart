import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Uygulamadan çıkış (SystemNavigator) için gerekli
import 'package:provider/provider.dart';
import 'package:photo_manager/photo_manager.dart';
import '../models/media_model.dart';
import '../viewmodels/media_viewmodel.dart';
import '../core/constants/app_strings.dart';
import 'video_swipe_screen.dart';
import 'image_swipe_screen.dart';

class MediaGridScreen extends StatefulWidget {
  final MediaType mediaType;

  const MediaGridScreen({Key? key, required this.mediaType}) : super(key: key);

  @override
  State<MediaGridScreen> createState() => _MediaGridScreenState();
}

class _MediaGridScreenState extends State<MediaGridScreen> {
  bool _isViewingFolderContent = false;
  String _currentFolderName = "";
  DateTime? _lastQuitTime; // Geri tuşuna son basılma zamanını tutacak

  @override
  void didUpdateWidget(covariant MediaGridScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mediaType != widget.mediaType) {
      setState(() {
        _isViewingFolderContent = false;
        _currentFolderName = "";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false, // Otomatik çıkışı tamamen kapatıyoruz, dizginler bizde
      onPopInvoked: (didPop) {
        if (didPop) return;

        // 1. DURUM: Klasörün içindeysek ana klasör ekranına dön
        if (_isViewingFolderContent) {
          setState(() {
            _isViewingFolderContent = false;
          });
          return;
        }

        // 2. DURUM: Ana ekrandaysak çift tıklama kontrolü (Double Tap to Exit)
        final now = DateTime.now();
        if (_lastQuitTime == null || now.difference(_lastQuitTime!) > const Duration(seconds: 2)) {
          // İlk basış veya üzerinden 2 saniyeden fazla geçmiş
          _lastQuitTime = now;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Çıkmak için tekrar geri tuşuna basın.", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
              backgroundColor: Colors.tealAccent,
              duration: Duration(seconds: 2),
              behavior: SnackBarBehavior.floating, // Biraz havada dursun şık olsun
            ),
          );
        } else {
          // 2 saniye içinde tekrar basıldı, uygulamayı kapat
          SystemNavigator.pop();
        }
      },
      // Scaffold ekledik ki SnackBar (uyarı mesajı) düzgün çalışsın
      child: Scaffold(
        backgroundColor: const Color(0xFF121212),
        body: SafeArea(
          child: _isViewingFolderContent ? _buildMediaView() : _buildFoldersView(),
        ),
      ),
    );
  }

  Widget _buildFoldersView() {
    final viewModel = context.watch<MediaViewModel>();
    final isVideo = widget.mediaType == MediaType.video;
    final folders = isVideo ? viewModel.videoFolders : viewModel.imageFolders;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
          child: Text(
            isVideo ? AppStrings.videosTab : AppStrings.imagesTab,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.tealAccent),
          ),
        ),
        Expanded(
          child: folders.isEmpty
              ? const Center(child: Text("Klasör bulunamadı."))
              : GridView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 0.85,
            ),
            itemCount: folders.length,
            itemBuilder: (context, index) {
              final folder = folders[index];
              String folderName = (folder.name == "Recent" || folder.name == "") ? AppStrings.all : folder.name;

              return GestureDetector(
                onTap: () {
                  if (isVideo) {
                    viewModel.loadVideosForFolder(folder);
                  } else {
                    viewModel.loadImagesForFolder(folder);
                  }
                  setState(() {
                    _currentFolderName = folderName;
                    _isViewingFolderContent = true;
                  });
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.grey[900],
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 8, offset: const Offset(0, 4))],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: FolderCoverWidget(
                            key: ValueKey('${folder.id}_${widget.mediaType}'),
                            folder: folder,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(folderName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16), maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 4),
                    FutureBuilder<int>(
                      future: folder.assetCountAsync,
                      builder: (context, snapshot) {
                        return Text("${snapshot.data ?? 0} Medya", style: const TextStyle(color: Colors.white54, fontSize: 13));
                      },
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMediaView() {
    final viewModel = context.watch<MediaViewModel>();
    final isVideo = widget.mediaType == MediaType.video;
    final mediaList = isVideo ? viewModel.currentVideos : viewModel.currentImages;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 4.0),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back_ios, color: Colors.tealAccent),
                onPressed: () {
                  setState(() {
                    _isViewingFolderContent = false;
                  });
                },
              ),
              Expanded(
                child: Text(_currentFolderName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
              ),

              Row(
                children: [
                  Checkbox(
                    value: viewModel.sortFavoritesFirst,
                    onChanged: (bool? value) {
                      viewModel.toggleFavoritesFirst(isImage: !isVideo);
                    },
                    activeColor: Colors.tealAccent,
                    checkColor: Colors.black,
                  ),
                  const Text("Favoriler", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                ],
              ),

              PopupMenuButton<SortType>(
                icon: const Icon(Icons.sort, color: Colors.tealAccent),
                onSelected: (SortType result) => viewModel.setSortType(result, isImage: !isVideo),
                itemBuilder: (context) => [
                  const PopupMenuItem(value: SortType.aToZ, child: Text(AppStrings.sortAtoZ)),
                  const PopupMenuItem(value: SortType.zToA, child: Text(AppStrings.sortZtoA)),
                ],
              ),
            ],
          ),
        ),

        if (isVideo)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
            child: ElevatedButton.icon(
              onPressed: () {
                if (mediaList.isNotEmpty) {
                  final shuffledList = List<MediaModel>.from(mediaList)..shuffle();
                  Navigator.push(context, MaterialPageRoute(builder: (context) => VideoSwipeScreen(mediaList: shuffledList, initialIndex: 0)));
                }
              },
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 45),
                backgroundColor: Colors.tealAccent.withOpacity(0.1),
                foregroundColor: Colors.tealAccent,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.shuffle, size: 20),
              label: const Text(AppStrings.randomSwipe),
            ),
          ),

        Expanded(
          child: mediaList.isEmpty
              ? const Center(child: CircularProgressIndicator(color: Colors.tealAccent))
              : GridView.builder(
            padding: const EdgeInsets.all(12.0),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemCount: mediaList.length,
            itemBuilder: (context, index) {
              final media = mediaList[index];
              return _buildMediaItem(media, context, mediaList, index);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMediaItem(MediaModel media, BuildContext context, List<MediaModel> mediaList, int index) {
    return GestureDetector(
      onTap: () {
        if (media.type == MediaType.video) {
          Navigator.push(context, MaterialPageRoute(builder: (context) => VideoSwipeScreen(mediaList: mediaList, initialIndex: index)));
        } else {
          Navigator.push(context, MaterialPageRoute(builder: (context) => ImageSwipeScreen(mediaList: mediaList, initialIndex: index)));
        }
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Stack(
          fit: StackFit.expand,
          children: [
            FutureBuilder<Widget>(
              future: _getThumbnail(media.asset),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.done && snapshot.data != null) return snapshot.data!;
                return Container(color: Colors.grey[900]);
              },
            ),
            if (media.type == MediaType.video)
              Positioned(
                bottom: 4, right: 4,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: Colors.black.withOpacity(0.7), borderRadius: BorderRadius.circular(6)),
                  child: Text(media.displayDuration, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                ),
              ),
            if (media.isFavorite)
              const Positioned(top: 4, left: 4, child: Icon(Icons.favorite, color: Colors.redAccent, size: 16)),
          ],
        ),
      ),
    );
  }

  Future<Widget> _getThumbnail(AssetEntity asset) async {
    final thumbnailData = await asset.thumbnailDataWithSize(const ThumbnailSize(200, 200));
    if (thumbnailData != null) return Image.memory(thumbnailData, fit: BoxFit.cover);
    return const Icon(Icons.error);
  }
}

// Albüm kapağını parçalayan Kolaj Widget'ımız
class FolderCoverWidget extends StatefulWidget {
  final AssetPathEntity folder;
  const FolderCoverWidget({Key? key, required this.folder}) : super(key: key);

  @override
  State<FolderCoverWidget> createState() => _FolderCoverWidgetState();
}

class _FolderCoverWidgetState extends State<FolderCoverWidget> {
  List<Widget> _thumbnails = [];

  @override
  void initState() {
    super.initState();
    _loadThumbnails();
  }

  @override
  void didUpdateWidget(covariant FolderCoverWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.folder.id != widget.folder.id) {
      _loadThumbnails();
    }
  }

  Future<void> _loadThumbnails() async {
    final assets = await widget.folder.getAssetListPaged(page: 0, size: 4);
    List<Widget> temp = [];
    for (var asset in assets) {
      final data = await asset.thumbnailDataWithSize(const ThumbnailSize(150, 150));
      if (data != null) temp.add(Image.memory(data, fit: BoxFit.cover));
    }
    if (mounted) setState(() => _thumbnails = temp);
  }

  @override
  Widget build(BuildContext context) {
    if (_thumbnails.isEmpty) return const Center(child: Icon(Icons.folder_open, color: Colors.white24, size: 40));
    if (_thumbnails.length == 1) return _thumbnails[0];
    if (_thumbnails.length == 2) {
      return Row(children: [Expanded(child: _thumbnails[0]), const SizedBox(width: 2), Expanded(child: _thumbnails[1])]);
    }
    if (_thumbnails.length == 3) {
      return Row(
        children: [
          Expanded(child: _thumbnails[0]), const SizedBox(width: 2),
          Expanded(child: Column(children: [Expanded(child: _thumbnails[1]), const SizedBox(height: 2), Expanded(child: _thumbnails[2])])),
        ],
      );
    }
    return Column(
      children: [
        Expanded(child: Row(children: [Expanded(child: _thumbnails[0]), const SizedBox(width: 2), Expanded(child: _thumbnails[1])])),
        const SizedBox(height: 2),
        Expanded(child: Row(children: [Expanded(child: _thumbnails[2]), const SizedBox(width: 2), Expanded(child: _thumbnails[3])])),
      ],
    );
  }
}