import 'package:photo_manager/photo_manager.dart';

enum MediaType { image, video }

class MediaModel {
  final String id; // photo_manager'dan gelen eşsiz id
  final AssetEntity asset; // Gerçek dosya referansı (boyut, süre, yolu buradan alacağız)
  final MediaType type;

  // Kullanıcı tarafından değiştirilebilir alanlar (Yerel DB'de saklanacak)
  String customName;
  bool isFavorite;
  List<String> tags;

  MediaModel({
    required this.id,
    required this.asset,
    required this.type,
    this.customName = "",
    this.isFavorite = false,
    this.tags = const [],
  });

  // Uzantısız orijinal dosya adını veya kullanıcının verdiği adı getirir
  Future<String> get displayName async {
    if (customName.isNotEmpty) return customName;
    final title = await asset.titleAsync;
    return title ?? "Bilinmeyen_${asset.id}";
  }

  // Boyutu MB cinsinden hesaplayıp string döndürür
  Future<String> get displaySize async {
    final file = await asset.file;
    if (file == null) return "0 MB";
    final bytes = await file.length();
    return "${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB";
  }

  // Süreyi dakika:saniye formatına çevirir (sadece videolar için)
  String get displayDuration {
    if (type == MediaType.image) return "";
    final duration = Duration(seconds: asset.duration);
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    String twoDigitMinutes = twoDigits(duration.inMinutes.remainder(60));
    String twoDigitSeconds = twoDigits(duration.inSeconds.remainder(60));
    return "$twoDigitMinutes:$twoDigitSeconds";
  }
}