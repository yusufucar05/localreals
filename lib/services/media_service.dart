import 'package:photo_manager/photo_manager.dart';

class MediaService {
  // Galerilere erişim izni ister
  Future<bool> requestPermission() async {
    final PermissionState ps = await PhotoManager.requestPermissionExtend();
    return ps.isAuth;
  }

  // Resim veya Video klasörlerini getirir (Hepsi, Kamera, Instagram vb.)
  Future<List<AssetPathEntity>> getFolders(RequestType type) async {
    // Sadece içi dolu klasörleri getirir
    return await PhotoManager.getAssetPathList(type: type, hasAll: true);
  }

  // Seçili klasörün içindeki medyaları sayfa sayfa getirir (Performans için)
  Future<List<AssetEntity>> getMedia(AssetPathEntity folder, {int page = 0, int size = 80}) async {
    return await folder.getAssetListPaged(page: page, size: size);
  }
}