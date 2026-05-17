import 'package:hive_flutter/hive_flutter.dart';

class LocalDbService {
  static const String _boxName = 'media_preferences';
  late Box _box;

  // Uygulama açılışında Hive'ı başlatır
  Future<void> init() async {
    await Hive.initFlutter();
    _box = await Hive.openBox(_boxName);
  }

  // Medyanın özel verilerini kaydeder (Map olarak tutuyoruz ki basit olsun)
  Future<void> saveMediaData(String id, {String? name, bool? isFavorite, List<String>? tags}) async {
    final currentData = Map<String, dynamic>.from(_box.get(id, defaultValue: {}));

    if (name != null) currentData['name'] = name;
    if (isFavorite != null) currentData['isFavorite'] = isFavorite;
    if (tags != null) currentData['tags'] = tags;

    await _box.put(id, currentData);
  }

  // Medyanın özel verilerini okur
  Map<String, dynamic> getMediaData(String id) {
    return Map<String, dynamic>.from(_box.get(id, defaultValue: {}));
  }
}