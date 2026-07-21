import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../models/property_model.dart';
import 'video_player_widget.dart';

class FullScreenGallery extends StatefulWidget {
  final PropertyModel property;
  final int initialIndex;

  const FullScreenGallery({
    super.key,
    required this.property,
    required this.initialIndex,
  });

  @override
  State<FullScreenGallery> createState() => _FullScreenGalleryState();
}

class _FullScreenGalleryState extends State<FullScreenGallery> {
  late final PageController _pageController;
  late int _currentPage;

  bool get hasVideo =>
      widget.property.videoUrl != null &&
          widget.property.videoUrl!.isNotEmpty;

  int get totalMedia =>
      widget.property.imageUrls.length +
          (hasVideo ? 1 : 0);

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialIndex;
    _pageController = PageController(
      initialPage: widget.initialIndex,
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  String _optimized(String url) {
    if (!url.contains('/upload/')) {
      return url;
    }

    return url.replaceFirst(
      '/upload/',
      '/upload/f_auto,q_auto/',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            itemCount: totalMedia,
            onPageChanged: (index) {
              setState(() {
                _currentPage = index;
              });
            },
            itemBuilder: (context, index) {
              // ---------------- VIDEO ----------------
              if (hasVideo && index == 0) {
                return Hero(
                  tag: 'property_video_${widget.property.id}',
                  child: SafeArea(
                    child: Center(
                      child: VideoPlayerWidget(
                        videoUrl: widget.property.videoUrl!,
                        autoPlay: true,
                      ),
                    ),
                  ),
                );
              }

              // ---------------- IMAGE ----------------
              final imageIndex = hasVideo ? index - 1 : index;

              final imageUrl = _optimized(
                widget.property.imageUrls[imageIndex],
              );

              return Hero(
                tag: 'property_image_${widget.property.id}_$imageIndex',
                child: InteractiveViewer(
                  minScale: 1,
                  maxScale: 5,
                  child: Center(
                    child: CachedNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.contain,
                      placeholder: (_, __) => const Center(
                        child: CircularProgressIndicator(),
                      ),
                      errorWidget: (_, __, ___) => const Icon(
                        Icons.broken_image,
                        color: Colors.white,
                        size: 60,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topLeft,
              child: IconButton(
                icon: const Icon(
                  Icons.close,
                  color: Colors.white,
                  size: 30,
                ),
                onPressed: () {
                  Navigator.pop(context);
                },
              ),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: Container(
                margin: const EdgeInsets.only(
                  top: 10,
                  right: 16,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${_currentPage + 1} / $totalMedia',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
          if (totalMedia > 1)
            SafeArea(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  height: 82,
                  margin: const EdgeInsets.only(bottom: 16),
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: totalMedia,
                    itemBuilder: (context, index) {
                      final bool selected = index == _currentPage;

                      Widget thumbnail;

                      if (hasVideo && index == 0) {
                        thumbnail = Stack(
                          fit: StackFit.expand,
                          children: [
                            if (widget.property.imageUrls.isNotEmpty)
                              CachedNetworkImage(
                                imageUrl: _optimized(
                                  widget.property.imageUrls.first,
                                ),
                                fit: BoxFit.cover,
                              )
                            else
                              Container(color: Colors.black),
                            Container(color: Colors.black45),
                            const Center(
                              child: Icon(
                                Icons.play_circle_fill,
                                color: Colors.white,
                                size: 34,
                              ),
                            ),
                          ],
                        );
                      } else {
                        final imageIndex = hasVideo ? index - 1 : index;

                        thumbnail = CachedNetworkImage(
                          imageUrl: _optimized(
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
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: 64,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: selected
                                  ? AppColors.brand
                                  : Colors.white54,
                              width: selected ? 3 : 1,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: thumbnail,
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}