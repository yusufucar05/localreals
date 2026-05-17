import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/media_model.dart';
import '../viewmodels/media_viewmodel.dart';
import '../core/constants/app_strings.dart';

class ImageSwipeScreen extends StatefulWidget {
  final List<MediaModel> mediaList;
  final int initialIndex;

  const ImageSwipeScreen({
    Key? key,
    required this.mediaList,
    required this.initialIndex,
  }) : super(key: key);

  @override
  State<ImageSwipeScreen> createState() => _ImageSwipeScreenState();
}

class _ImageSwipeScreenState extends State<ImageSwipeScreen> {
  late PageController _pageController;

  @override
  void initState() {
    super.initState();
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
      backgroundColor: Colors.black,
      body: PageView.builder(
        controller: _pageController,
        scrollDirection: Axis.horizontal, // Fotoğraflar için YATAY kaydırma
        itemCount: widget.mediaList.length,
        itemBuilder: (context, index) {
          final media = widget.mediaList[index];

          return Stack(
            fit: StackFit.expand,
            children: [
              // 1. Katman: Fotoğraf ve Zoom Özelliği
              FutureBuilder<File?>(
                future: media.asset.file,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator(color: Colors.tealAccent));
                  }
                  if (snapshot.hasData && snapshot.data != null) {
                    return InteractiveViewer( // Zoom yapmayı sağlayan sihirli widget
                      minScale: 1.0,
                      maxScale: 4.0,
                      child: Image.file(
                        snapshot.data!,
                        fit: BoxFit.contain,
                      ),
                    );
                  }
                  return const Center(child: Icon(Icons.error, color: Colors.white));
                },
              ),

              // 2. Katman: Geri Dön Butonu
              Positioned(
                top: 40,
                left: 10,
                child: IconButton(
                  icon: const Icon(Icons.arrow_back_ios, color: Colors.white, shadows: [Shadow(color: Colors.black, blurRadius: 4)]),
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
                        setState(() {});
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

              // 4. Katman: Sol Alt Bilgiler (İsim, Etiketler, Boyut)
              Positioned(
                left: 16,
                bottom: 30,
                right: 80,
                child: _buildMediaInfo(media),
              ),
            ],
          );
        },
      ),
    );
  }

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

  Widget _buildMediaInfo(MediaModel media) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        FutureBuilder<String>(
          future: media.displayName,
          builder: (context, snapshot) {
            return Text(
              snapshot.data ?? "Yükleniyor...",
              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold, shadows: [Shadow(color: Colors.black, blurRadius: 4)]),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            );
          },
        ),
        const SizedBox(height: 8),
        if (media.tags.isNotEmpty)
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: media.tags.map((tag) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.tealAccent.withOpacity(0.8),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text("#$tag", style: const TextStyle(color: Colors.black, fontSize: 12, fontWeight: FontWeight.bold)),
            )).toList(),
          ),
        const SizedBox(height: 8),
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
    );
  }

  // Düzenleme menüsü (Video ekranındaki ile aynı mantık)
  void _showEditBottomSheet(BuildContext context, MediaModel media) {
    final nameController = TextEditingController(text: media.customName);
    final tagController = TextEditingController();
    List<String> tempTags = List.from(media.tags);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 16, right: 16, top: 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Fotoğrafı Düzenle", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: "Fotoğraf Adı", border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: tagController,
                          decoration: const InputDecoration(labelText: AppStrings.tags, border: OutlineInputBorder()),
                          onSubmitted: (value) {
                            if (value.isNotEmpty && tempTags.length < 8) {
                              setModalState(() { tempTags.add(value.trim()); tagController.clear(); });
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.add_circle, color: Colors.tealAccent, size: 32),
                        onPressed: () {
                          if (tagController.text.isNotEmpty && tempTags.length < 8) {
                            setModalState(() { tempTags.add(tagController.text.trim()); tagController.clear(); });
                          }
                        },
                      )
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8, runSpacing: 8,
                    children: tempTags.map((tag) => InputChip(
                      label: Text("#$tag"),
                      backgroundColor: Colors.tealAccent.withOpacity(0.1),
                      deleteIconColor: Colors.tealAccent,
                      onDeleted: () { setModalState(() { tempTags.remove(tag); }); },
                    )).toList(),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(onPressed: () => Navigator.pop(context), child: const Text(AppStrings.cancel, style: TextStyle(color: Colors.white54))),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.tealAccent, foregroundColor: Colors.black),
                        onPressed: () {
                          context.read<MediaViewModel>().updateMediaInfo(media, nameController.text, tempTags);
                          setState(() {});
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