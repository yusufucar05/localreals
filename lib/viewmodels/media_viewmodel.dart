import 'package:flutter/material.dart';
import 'package:photo_manager/photo_manager.dart';
import '../models/media_model.dart';
import '../services/media_service.dart';
import '../services/local_db_service.dart';

// Favorileri buradan çıkardık, sadece A-Z ve Z-A kaldı
enum SortType { aToZ, zToA }

class MediaViewModel extends ChangeNotifier {
  final MediaService _mediaService = MediaService();
  final LocalDbService _dbService = LocalDbService();

  bool isLoading = false;
  bool hasPermission = false;

  List<AssetPathEntity> imageFolders = [];
  List<AssetPathEntity> videoFolders = [];

  AssetPathEntity? selectedImageFolder;
  AssetPathEntity? selectedVideoFolder;

  List<MediaModel> currentImages = [];
  List<MediaModel> currentVideos = [];

  SortType currentSort = SortType.aToZ;

  // YENİ: Favorileri üste alma durumu (Checkbox için)
  bool sortFavoritesFirst = false;

  Future<void> init() async {
    isLoading = true;
    notifyListeners();

    await _dbService.init();
    hasPermission = await _mediaService.requestPermission();

    if (hasPermission) {
      await loadFolders();
    }

    isLoading = false;
    notifyListeners();
  }

  Future<void> loadFolders() async {
    imageFolders = await _mediaService.getFolders(RequestType.image);
    videoFolders = await _mediaService.getFolders(RequestType.video);

    if (imageFolders.isNotEmpty) {
      selectedImageFolder = imageFolders.first;
      await loadImagesForFolder(selectedImageFolder!);
    }

    if (videoFolders.isNotEmpty) {
      selectedVideoFolder = videoFolders.first;
      await loadVideosForFolder(selectedVideoFolder!);
    }
  }

  Future<void> loadImagesForFolder(AssetPathEntity folder) async {
    selectedImageFolder = folder;
    final assets = await _mediaService.getMedia(folder);
    currentImages = _mapToModel(assets, MediaType.image);
    _applySorting(currentImages);
    notifyListeners();
  }

  Future<void> loadVideosForFolder(AssetPathEntity folder) async {
    selectedVideoFolder = folder;
    final assets = await _mediaService.getMedia(folder);
    currentVideos = _mapToModel(assets, MediaType.video);
    _applySorting(currentVideos);
    notifyListeners();
  }

  List<MediaModel> _mapToModel(List<AssetEntity> assets, MediaType type) {
    return assets.map((asset) {
      final localData = _dbService.getMediaData(asset.id);
      return MediaModel(
        id: asset.id,
        asset: asset,
        type: type,
        customName: localData['name'] ?? "",
        isFavorite: localData['isFavorite'] ?? false,
        tags: List<String>.from(localData['tags'] ?? []),
      );
    }).toList();
  }

  // A-Z / Z-A Seçimi
  void setSortType(SortType type, {required bool isImage}) {
    currentSort = type;
    final list = isImage ? currentImages : currentVideos;
    _applySorting(list);
    notifyListeners();
  }

  // YENİ: Checkbox'a tıklanınca favorileri üste al/bırak
  void toggleFavoritesFirst({required bool isImage}) {
    sortFavoritesFirst = !sortFavoritesFirst;
    final list = isImage ? currentImages : currentVideos;
    _applySorting(list);
    notifyListeners();
  }

  // Senin Paint çizimindeki efsane sıralama mantığı!
  void _applySorting(List<MediaModel> list) {
    list.sort((a, b) {
      // 1. Adım: Eğer kutucuk işaretliyse önce Favorilere göre ayır
      if (sortFavoritesFirst) {
        if (a.isFavorite && !b.isFavorite) return -1; // a favori, b değilse a üste
        if (!a.isFavorite && b.isFavorite) return 1;  // b favori, a değilse b üste
      }

      // 2. Adım: Kalanları (veya favorilerin kendi içindekileri) A-Z veya Z-A diz
      if (currentSort == SortType.aToZ) {
        return a.id.compareTo(b.id);
      } else {
        return b.id.compareTo(a.id);
      }
    });
  }

  Future<void> toggleFavorite(MediaModel media) async {
    media.isFavorite = !media.isFavorite;
    await _dbService.saveMediaData(media.id, isFavorite: media.isFavorite);

    // Kalbe basıldığı an liste sırasını hemen güncelle
    _applySorting(currentImages);
    _applySorting(currentVideos);
    notifyListeners();
  }

  Future<void> updateMediaInfo(MediaModel media, String newName, List<String> newTags) async {
    media.customName = newName;
    media.tags = newTags;
    await _dbService.saveMediaData(media.id, name: newName, tags: newTags);
    notifyListeners();
  }
}