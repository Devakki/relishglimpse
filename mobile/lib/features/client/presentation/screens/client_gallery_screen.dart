import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/models/photo.dart';
import '../../data/client_repository.dart';

class ClientGalleryScreen extends StatefulWidget {
  final String shareToken;
  final String albumName;

  const ClientGalleryScreen({
    super.key,
    required this.shareToken,
    required this.albumName,
  });

  @override
  State<ClientGalleryScreen> createState() => _ClientGalleryScreenState();
}

class _ClientGalleryScreenState extends State<ClientGalleryScreen> {
  late final ClientRepository _repo;
  List<Photo> _photos = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _repo = ClientRepository(ApiClient());
    _loadGallery();
  }

  Future<void> _loadGallery() async {
    setState(() => _isLoading = true);
    try {
      final data = await _repo.getGallery(widget.shareToken);
      setState(() => _photos = data['photos'] as List<Photo>);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load gallery: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleFavorite(int index) async {
    final photo = _photos[index];
    try {
      final isFavorited = await _repo.toggleFavorite(photo.id, widget.shareToken);
      setState(() {
        _photos[index] = Photo(
          id: photo.id,
          albumId: photo.albumId,
          originalPath: photo.originalPath,
          thumbnailPath: photo.thumbnailPath,
          fileSize: photo.fileSize,
          isFavorited: isFavorited,
          originalUrl: photo.originalUrl,
          thumbnailUrl: photo.thumbnailUrl,
        );
      });
    } catch (_) {}
  }

  void _openFullscreen(int index) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            actions: [
              IconButton(
                icon: Icon(
                  _photos[index].isFavorited
                      ? Icons.favorite
                      : Icons.favorite_border,
                  color: Colors.red,
                ),
                onPressed: () => _toggleFavorite(index),
              ),
            ],
          ),
          body: PhotoViewGallery.builder(
            itemCount: _photos.length,
            pageController: PageController(initialPage: index),
            builder: (context, i) => PhotoViewGalleryPageOptions(
              imageProvider: CachedNetworkImageProvider(
                _photos[i].originalUrl ?? _photos[i].originalPath,
              ),
              minScale: PhotoViewComputedScale.contained,
              maxScale: PhotoViewComputedScale.covered * 3,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.albumName)),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _photos.isEmpty
              ? const Center(child: Text('No photos in this gallery'))
              : GridView.builder(
                  padding: const EdgeInsets.all(4),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 4,
                    mainAxisSpacing: 4,
                  ),
                  itemCount: _photos.length,
                  itemBuilder: (context, index) {
                    final photo = _photos[index];
                    return GestureDetector(
                      onTap: () => _openFullscreen(index),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          CachedNetworkImage(
                            imageUrl: photo.thumbnailUrl ?? photo.thumbnailPath,
                            fit: BoxFit.cover,
                            placeholder: (_, __) =>
                                const Center(child: CircularProgressIndicator()),
                            errorWidget: (_, __, ___) =>
                                const Icon(Icons.broken_image),
                          ),
                          if (photo.isFavorited)
                            const Positioned(
                              top: 4,
                              right: 4,
                              child: Icon(Icons.favorite,
                                  color: Colors.red, size: 20),
                            ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}
