import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/media_model.dart';
import '../viewmodels/media_viewmodel.dart';
import '../widgets/video_player_item.dart';
import '../core/constants/app_strings.dart';

class VideoSwipeScreen extends StatefulWidget {
  final List<MediaModel> mediaList;
  final int initialIndex;

  const VideoSwipeScreen({
    Key? key,
    required this.mediaList,
    required this.initialIndex
  }) : super(key: key);

  @override
  State<VideoSwipeScreen> createState() => _VideoSwipeScreenState();
}

class _VideoSwipeScreenState extends State<VideoSwipeScreen> {
  late PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black, // Medya odaklı olduğu için tam siyah
      body: PageView.builder(
        controller: _pageController,
        scrollDirection: Axis.vertical, // TikTok Kaydırma Yönü
        itemCount: widget.mediaList.length,
        onPageChanged: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        itemBuilder: (context, index) {
          final media = widget.mediaList[index];
          return Stack(
            children: [
              // 1. Katman: Video Oynatıcı (Sadece aktif olan çalışır)
              VideoPlayerItem(
                media: media,
                currentIndex : _currentIndex,
                itemIndex: index,
              ),

              // 2. Katman: Geri Dön Butonu (Sol Üst)
              Positioned(
                top: 40,
                left: 10,
                child: IconButton(
                  icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ),

              // 3. Katman: Sağ Taraftaki Butonlar (Favori, Düzenle)
              Positioned(
                right: 16,
                bottom: 120,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildSideButton(
                      icon: media.isFavorite ? Icons.favorite : Icons.favorite_border,
                      color: media.isFavorite ? Colors.red : Colors.white,
                      onTap: () {
                        context.read<MediaViewModel>().toggleFavorite(media);
                        setState(() {}); // Kalbi anında güncellemek için
                      },
                    ),
                    const SizedBox(height: 20),
                    _buildSideButton(
                      icon: Icons.edit,
                      color: Colors.white,
                      onTap: () => _showEditBottomSheet(context, media),
                    ),
                  ],
                ),
              ),

              // 4. Katman: Sol Alt Bilgiler (İsim, Etiketler, Boyut, Süre)
              Positioned(
                left: 16,
                bottom: 30,
                right: 80, // Sağdaki butonlara çarpmaması için
                child: _buildVideoInfo(media),
              ),
            ],
          );
        },
      ),
    );
  }

  // Sağ taraftaki yuvarlak gölgeli ikonlar
  Widget _buildSideButton({required IconData icon, required Color color, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: const BoxDecoration(
          color: Colors.black45,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: color, size: 32),
      ),
    );
  }

  // Sol Alttaki Metinler ve Etiketler Bölümü
  Widget _buildVideoInfo(MediaModel media) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // İsim Çekme (Asenkron)
        FutureBuilder<String>(
          future: media.displayName,
          builder: (context, snapshot) {
            return Text(
              snapshot.data ?? "Yükleniyor...",
              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            );
          },
        ),
        const SizedBox(height: 8),

        // Etiketler
        if (media.tags.isNotEmpty)
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: media.tags.map((tag) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.tealAccent.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text("#$tag", style: const TextStyle(color: Colors.tealAccent, fontSize: 12)),
            )).toList(),
          ),

        const SizedBox(height: 8),

        // Boyut ve Süre
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(4)),
              child: Text("${AppStrings.duration} ${media.displayDuration}", style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ),
            const SizedBox(width: 8),
            FutureBuilder<String>(
              future: media.displaySize,
              builder: (context, snapshot) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(4)),
                  child: Text("${AppStrings.size} ${snapshot.data ?? '...'}", style: const TextStyle(color: Colors.white70, fontSize: 12)),
                );
              },
            ),
          ],
        ),
      ],
    );
  }

  // Paint çizimindeki "Kalem" butonuna basınca açılan düzenleme penceresi
  void _showEditBottomSheet(BuildContext context, MediaModel media) {
    final nameController = TextEditingController(text: media.customName);
    final tagController = TextEditingController();
    List<String> tempTags = List.from(media.tags);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true, // Klavyenin üstüne çıkabilmesi için
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom, // Klavye boşluğu
                left: 16,
                right: 16,
                top: 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Videoyu Düzenle", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),

                  // Video Adı Girişi
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: AppStrings.videoName,
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Etiket Ekleme Alanı
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: tagController,
                          decoration: const InputDecoration(
                            labelText: AppStrings.tags,
                            border: OutlineInputBorder(),
                          ),
                          onSubmitted: (value) {
                            if (value.isNotEmpty && tempTags.length < 8) {
                              setModalState(() {
                                tempTags.add(value.trim());
                                tagController.clear();
                              });
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.add_circle, color: Colors.tealAccent, size: 32),
                        onPressed: () {
                          if (tagController.text.isNotEmpty && tempTags.length < 8) {
                            setModalState(() {
                              tempTags.add(tagController.text.trim());
                              tagController.clear();
                            });
                          }
                        },
                      )
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text("Eklenen Etiketler (${tempTags.length}/8)", style: const TextStyle(color: Colors.white54, fontSize: 12)),
                  const SizedBox(height: 8),

                  // Etiketleri Listeleme ve Silme (Wrap)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: tempTags.map((tag) => InputChip(
                      label: Text("#$tag"),
                      backgroundColor: Colors.tealAccent.withOpacity(0.1),
                      deleteIconColor: Colors.tealAccent,
                      onDeleted: () {
                        setModalState(() {
                          tempTags.remove(tag);
                        });
                      },
                    )).toList(),
                  ),

                  const SizedBox(height: 24),

                  // Kaydet ve İptal Butonları
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text(AppStrings.cancel, style: TextStyle(color: Colors.white54)),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.tealAccent, foregroundColor: Colors.black),
                        onPressed: () {
                          // ViewModel üzerinden güncellemeyi yap ve kapat
                          context.read<MediaViewModel>().updateMediaInfo(media, nameController.text, tempTags);
                          setState(() {}); // Ekranı yenile
                          Navigator.pop(context);
                        },
                        child: const Text(AppStrings.save),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            );
          },
        );
      },
    );
  }
}