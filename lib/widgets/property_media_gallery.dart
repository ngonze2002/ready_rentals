import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../models/property_model.dart';
import 'full_screen_gallery.dart';
import 'video_player_widget.dart';

class PropertyMediaGallery extends StatefulWidget {
  final PropertyModel property;

  const PropertyMediaGallery({
    super.key,
    required this.property,
  });

  @override
  State<PropertyMediaGallery> createState() => _PropertyMediaGalleryState();
}

class _PropertyMediaGalleryState extends State<PropertyMediaGallery> {
  late final PageController _pageController;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  bool get hasVideo =>
      widget.property.videoUrl != null &&
          widget.property.videoUrl!.isNotEmpty;

  int get totalMedia =>
      widget.property.imageUrls.length +
          (hasVideo ? 1 : 0);

  String _optimizeCloudinary(String url) {
    if (!url.contains('/upload/')) {
      return url;
    }

    return url.replaceFirst(
      '/upload/',
      '/upload/f_auto,q_auto,w_1200/',
    );
  }

  void _openGallery(int index) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FullScreenGallery(
          property: widget.property,
          initialIndex: index,
        ),
      ),
    );
  }

  Widget _buildVideoThumbnail() {
    final imageUrl = widget.property.imageUrls.isNotEmpty
        ? _optimizeCloudinary(widget.property.imageUrls.first)
        : null;

    return Stack(
      fit: StackFit.expand,
      children: [
        if (imageUrl != null)
          CachedNetworkImage(
            imageUrl: imageUrl,
            fit: BoxFit.cover,
          )
        else
          Container(
            color: Colors.black,
          ),
        Container(
          color: Colors.black45,
        ),
        const Center(
          child: CircleAvatar(
            radius: 36,
            backgroundColor: Colors.white,
            child: Icon(
              Icons.play_arrow_rounded,
              size: 46,
              color: Colors.black,
            ),
          ),
        ),
        Positioned(
          top: 16,
          left: 16,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 5,
            ),
            decoration: BoxDecoration(
              color: Colors.red,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.videocam,
                  size: 14,
                  color: Colors.white,
                ),
                SizedBox(width: 5),
                Text(
                  "VIDEO",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 300,
      child: Stack(
        children: [
          GestureDetector(
            onTap: () => _openGallery(_currentPage),
            child: PageView.builder(
              controller: _pageController,
              itemCount: totalMedia,
              onPageChanged: (index) {
                setState(() {
                  _currentPage = index;
                });
              },
              itemBuilder: (context, index) {
                // First page is video (if available)
                if (hasVideo && index == 0) {
                  return _currentPage == 0
                      ? VideoPlayerWidget(
                    videoUrl: widget.property.videoUrl!,
                  )
                      : _buildVideoThumbnail();
                }

                final imageIndex = hasVideo ? index - 1 : index;

                final imageUrl = _optimizeCloudinary(
                  widget.property.imageUrls[imageIndex],
                );

                return CachedNetworkImage(
                  imageUrl: imageUrl,
                  fit: BoxFit.cover,
                  width: double.infinity,
                  placeholder: (_, __) => Container(
                    color: AppColors.brandLight,
                    child: const Center(
                      child: CircularProgressIndicator(),
                    ),
                  ),
                  errorWidget: (_, __, ___) => Container(
                    color: AppColors.brandLight,
                    child: const Icon(
                      Icons.home_rounded,
                      size: 80,
                      color: AppColors.brand,
                    ),
                  ),
                );
              },
            ),
          ),
          Positioned(
            bottom: 18,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                totalMedia,
                    (index) => AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: _currentPage == index ? 22 : 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: _currentPage == index
                        ? Colors.white
                        : Colors.white54,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${_currentPage + 1}/$totalMedia',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          if (totalMedia > 1)
            Positioned(
              left: 0,
              right: 0,
              bottom: 45,
              child: SizedBox(
                height: 62,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: totalMedia,
                  itemBuilder: (context, index) {
                    final bool selected = index == _currentPage;

                    Widget thumb;

                    if (hasVideo && index == 0) {
                      thumb = Stack(
                        fit: StackFit.expand,
                        children: [
                          if (widget.property.imageUrls.isNotEmpty)
                            CachedNetworkImage(
                              imageUrl: _optimizeCloudinary(
                                widget.property.imageUrls.first,
                              ),
                              fit: BoxFit.cover,
                            )
                          else
                            Container(color: Colors.black),
                          Container(color: Colors.black38),
                          const Center(
                            child: Icon(
                              Icons.play_circle_fill,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                        ],
                      );
                    } else {
                      final imageIndex = hasVideo ? index - 1 : index;

                      thumb = CachedNetworkImage(
                        imageUrl: _optimizeCloudinary(
                          widget.property.imageUrls[imageIndex],
                        ),
                        fit: BoxFit.cover,
                      );
                    }

                    return GestureDetector(
                      onTap: () {
                        _pageController.animateToPage(
                          index,
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                        );
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        width: 60,
                        margin: const EdgeInsets.only(right: 8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: selected
                                ? AppColors.brand
                                : Colors.white,
                            width: selected ? 3 : 1,
                          ),
                          boxShadow: [
                            if (selected)
                              BoxShadow(
                                color: AppColors.brand.withOpacity(0.35),
                                blurRadius: 8,
                              ),
                          ],
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: thumb,
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}