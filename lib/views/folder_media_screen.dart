import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:photo_manager/photo_manager.dart';
import '../models/media_model.dart';
import '../viewmodels/media_viewmodel.dart';
import '../core/constants/app_strings.dart';
import 'video_swipe_screen.dart';
import 'image_swipe_screen.dart';

class FolderMediaScreen extends StatelessWidget {
  final String folderName;
  final MediaType mediaType;

  const FolderMediaScreen({
    Key? key,
    required this.folderName,
    required this.mediaType,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<MediaViewModel>();
    final isVideo = mediaType == MediaType.video;
    final mediaList = isVideo ? viewModel.currentVideos : viewModel.currentImages;

    return Scaffold(
      appBar: AppBar(
        title: Text(folderName),
        actions: [
          // Sıralama Butonu
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: PopupMenuButton<SortType>(
              icon: const Icon(Icons.sort, color: Colors.tealAccent),
              onSelected: (SortType result) => viewModel.setSortType(result, isImage: !isVideo),
              itemBuilder: (context) => [
                const PopupMenuItem(value: SortType.aToZ, child: Text(AppStrings.sortAtoZ)),
                const PopupMenuItem(value: SortType.zToA, child: Text(AppStrings.sortZtoA)),
              ],
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Videolar için Rastgele Kaydırma Butonu
          if (isVideo)
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: ElevatedButton.icon(
                onPressed: () {
                  if (mediaList.isNotEmpty) {
                    final shuffledList = List<MediaModel>.from(mediaList)..shuffle();
                    Navigator.push(context, MaterialPageRoute(builder: (context) => VideoSwipeScreen(mediaList: shuffledList, initialIndex: 0)));
                  }
                },
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                  backgroundColor: Colors.tealAccent.withOpacity(0.1),
                  foregroundColor: Colors.tealAccent,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.shuffle),
                label: const Text(AppStrings.randomSwipe, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),

          // 3'lü Medya Grid Görünümü
          Expanded(
            child: mediaList.isEmpty
                ? const Center(child: CircularProgressIndicator(color: Colors.tealAccent))
                : GridView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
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
      ),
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
                if (snapshot.connectionState == ConnectionState.done && snapshot.data != null) {
                  return snapshot.data!;
                }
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