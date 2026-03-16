import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/models/photo.dart';
import '../../../../core/utils/download_helper.dart';
import '../../data/client_repository.dart';
import 'photographer_public_profile_screen.dart';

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
  bool _isDownloadingAll = false;
  double _downloadAllProgress = 0;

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
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed to load gallery: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleFavorite(int index) async {
    final photo = _photos[index];
    try {
      final isFavorited =
          await _repo.toggleFavorite(photo.id, widget.shareToken);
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

  Future<void> _downloadPhoto(Photo photo, {String? label}) async {
    final url = await _repo.getPhotoDownloadUrl(photo.id, widget.shareToken);
    if (url == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to get download URL')));
      }
      return;
    }

    final filename = label ?? 'photo_${photo.id}.jpg';
    final success = await DownloadHelper.downloadPhoto(url, filename);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(success
            ? 'Photo saved to gallery!'
            : 'Download failed. Try again.'),
      ));
    }
  }

  Future<void> _downloadAll() async {
    setState(() {
      _isDownloadingAll = true;
      _downloadAllProgress = 0;
    });

    try {
      final result = await _repo.getAlbumDownloadUrl(widget.shareToken);
      if (result == null) throw Exception('No download URL');

      final path = await DownloadHelper.downloadZip(
        result['download_url'],
        result['filename'] ?? '${widget.albumName}.zip',
        onProgress: (p) => setState(() => _downloadAllProgress = p),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
            path != null ? 'Album saved to: $path' : 'Download failed.',
          ),
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Download failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _isDownloadingAll = false);
    }
  }

  void _openFullscreen(int startIndex) {
    int _currentIndex = startIndex;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StatefulBuilder(
          builder: (ctx, setModalState) => Scaffold(
            backgroundColor: Colors.black,
            appBar: AppBar(
              backgroundColor: Colors.black,
              foregroundColor: Colors.white,
              title: Text(
                  '${_currentIndex + 1} / ${_photos.length}'),
              actions: [
                IconButton(
                  icon: Icon(
                    _photos[_currentIndex].isFavorited
                        ? Icons.favorite
                        : Icons.favorite_border,
                    color: Colors.red,
                  ),
                  onPressed: () async {
                    await _toggleFavorite(_currentIndex);
                    setModalState(() {});
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.download, color: Colors.white),
                  onPressed: () => _downloadPhoto(
                    _photos[_currentIndex],
                    label: 'photo_${_photos[_currentIndex].id}.jpg',
                  ),
                ),
              ],
            ),
            body: PhotoViewGallery.builder(
              itemCount: _photos.length,
              pageController: PageController(initialPage: startIndex),
              onPageChanged: (i) => setModalState(() => _currentIndex = i),
              builder: (_, i) => PhotoViewGalleryPageOptions(
                imageProvider: CachedNetworkImageProvider(
                  _photos[i].originalUrl ?? _photos[i].originalPath,
                ),
                minScale: PhotoViewComputedScale.contained,
                maxScale: PhotoViewComputedScale.covered * 3,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.albumName),
        actions: [
          // View photographer profile
          IconButton(
            icon: const Icon(Icons.person),
            tooltip: 'About Photographer',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => PhotographerPublicProfileScreen(
                    shareToken: widget.shareToken),
              ),
            ),
          ),
          // Download all as zip
          IconButton(
            icon: _isDownloadingAll
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                      value: _downloadAllProgress > 0
                          ? _downloadAllProgress
                          : null,
                    ),
                  )
                : const Icon(Icons.download_for_offline),
            tooltip: 'Download All',
            onPressed: _isDownloadingAll ? null : _downloadAll,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _photos.isEmpty
              ? const Center(child: Text('No photos in this gallery'))
              : Column(
                  children: [
                    // Info bar
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      color: Theme.of(context)
                          .colorScheme
                          .surfaceContainerHighest,
                      child: Row(
                        children: [
                          Icon(Icons.photo_library,
                              size: 16,
                              color: Theme.of(context).colorScheme.primary),
                          const SizedBox(width: 6),
                          Text('${_photos.length} photos',
                              style: const TextStyle(fontSize: 13)),
                          const Spacer(),
                          TextButton.icon(
                            onPressed: _isDownloadingAll ? null : _downloadAll,
                            icon: const Icon(Icons.download, size: 16),
                            label: const Text('Download All'),
                            style: TextButton.styleFrom(
                                padding: EdgeInsets.zero,
                                tapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap),
                          ),
                        ],
                      ),
                    ),

                    // Photo grid
                    Expanded(
                      child: GridView.builder(
                        padding: const EdgeInsets.all(3),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 3,
                          mainAxisSpacing: 3,
                        ),
                        itemCount: _photos.length,
                        itemBuilder: (context, index) {
                          final photo = _photos[index];
                          return GestureDetector(
                            onTap: () => _openFullscreen(index),
                            onLongPress: () => _showPhotoOptions(index),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                CachedNetworkImage(
                                  imageUrl:
                                      photo.thumbnailUrl ?? photo.thumbnailPath,
                                  fit: BoxFit.cover,
                                  placeholder: (_, __) => const Center(
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2)),
                                  errorWidget: (_, __, ___) =>
                                      const Icon(Icons.broken_image),
                                ),
                                if (photo.isFavorited)
                                  const Positioned(
                                    top: 4,
                                    right: 4,
                                    child:
                                        Icon(Icons.favorite, color: Colors.red, size: 18),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
    );
  }

  void _showPhotoOptions(int index) {
    final photo = _photos[index];
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(
                photo.isFavorited ? Icons.favorite : Icons.favorite_border,
                color: Colors.red,
              ),
              title: Text(
                  photo.isFavorited ? 'Remove from Favorites' : 'Add to Favorites'),
              onTap: () {
                Navigator.pop(ctx);
                _toggleFavorite(index);
              },
            ),
            ListTile(
              leading: const Icon(Icons.download),
              title: const Text('Download Photo'),
              onTap: () {
                Navigator.pop(ctx);
                _downloadPhoto(photo, label: 'photo_${photo.id}.jpg');
              },
            ),
          ],
        ),
      ),
    );
  }
}
