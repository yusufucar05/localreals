import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:photo_manager/photo_manager.dart';
import '../models/media_model.dart';
import '../viewmodels/media_viewmodel.dart';
import '../core/constants/app_strings.dart';
import 'folder_media_screen.dart';

class FoldersScreen extends StatelessWidget {
  final MediaType mediaType;

  const FoldersScreen({Key? key, required this.mediaType}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<MediaViewModel>();
    final isVideo = mediaType == MediaType.video;
    final folders = isVideo ? viewModel.videoFolders : viewModel.imageFolders;

    return Scaffold(
      appBar: AppBar(
        title: Text(isVideo ? AppStrings.videosTab : AppStrings.imagesTab, style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: folders.isEmpty
          ? const Center(child: Text("Klasör bulunamadı."))
          : GridView.builder(
        padding: const EdgeInsets.all(16.0),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2, // Senin tasarımındaki gibi YAN YANA 2 KLASÖR
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 0.85, // Resim ve altındaki yazının orantısı
        ),
        itemCount: folders.length,
        itemBuilder: (context, index) {
          final folder = folders[index];
          String folderName = folder.name == "Recent" || folder.name == "Recent" ? AppStrings.all : folder.name;

          return GestureDetector(
            onTap: () {
              // Klasöre tıklandığında içindeki medyaları yükle ve yeni sayfaya geç
              if (isVideo) {
                viewModel.loadVideosForFolder(folder);
              } else {
                viewModel.loadImagesForFolder(folder);
              }

              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => FolderMediaScreen(
                    folderName: folderName,
                    mediaType: mediaType,
                  ),
                ),
              );
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Kolajlı Albüm Kapağı (2 / 2+1 / 2+2)
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.grey[900],
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 8, offset: const Offset(0, 4))
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: FolderCoverWidget(folder: folder),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Klasör İsmi
                Text(
                  folderName,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),

                // İçindeki Öğe Sayısı
                Text(
                  "${folder.assetCountAsync} Medya",
                  style: const TextStyle(color: Colors.white54, fontSize: 13),
                ),
              ],
            ),
          );
        },
      ),
    );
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

  Future<void> _loadThumbnails() async {
    final assets = await widget.folder.getAssetListPaged(page: 0, size: 4);
    List<Widget> temp = [];
    for (var asset in assets) {
      final data = await asset.thumbnailDataWithSize(const ThumbnailSize(200, 200));
      if (data != null) temp.add(Image.memory(data, fit: BoxFit.cover));
    }
    if (mounted) setState(() => _thumbnails = temp);
  }

  @override
  Widget build(BuildContext context) {
    if (_thumbnails.isEmpty) return const Center(child: Icon(Icons.folder, color: Colors.white24, size: 50));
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