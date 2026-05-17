import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants/app_strings.dart';
import '../viewmodels/media_viewmodel.dart';
import 'media_grid_screen.dart';
import '../models/media_model.dart';
import 'media_grid_screen.dart';
import 'package:photo_manager/photo_manager.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({Key? key}) : super(key: key);

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const MediaGridScreen(mediaType: MediaType.image),
    const MediaGridScreen(mediaType: MediaType.video),
  ];

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<MediaViewModel>();

    return Scaffold(
      body: viewModel.isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.tealAccent))
          : !viewModel.hasPermission
          ? const Center(child: Text(AppStrings.permissionDenied))
          : _screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.image_outlined),
            activeIcon: Icon(Icons.image),
            label: AppStrings.imagesTab,
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.play_circle_outline),
            activeIcon: Icon(Icons.play_circle_fill),
            label: AppStrings.videosTab,
          ),
        ],
      ),
    );
  }
}