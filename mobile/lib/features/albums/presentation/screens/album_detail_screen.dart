import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:share_plus/share_plus.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/models/album.dart';
import '../../../../core/models/photo.dart';
import '../../data/album_repository.dart';
import 'photo_upload_screen.dart';

class AlbumDetailScreen extends StatefulWidget {
  final int albumId;

  const AlbumDetailScreen({super.key, required this.albumId});

  @override
  State<AlbumDetailScreen> createState() => _AlbumDetailScreenState();
}

class _AlbumDetailScreenState extends State<AlbumDetailScreen> {
  late final AlbumRepository _repo;
  Album? _album;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _repo = AlbumRepository(ApiClient());
    _loadAlbum();
  }

  Future<void> _loadAlbum() async {
    setState(() => _isLoading = true);
    try {
      final album = await _repo.getAlbum(widget.albumId);
      setState(() => _album = album);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load album: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _deletePhoto(Photo photo) async {
    try {
      await _repo.deletePhoto(photo.id);
      _loadAlbum();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Delete failed: $e')));
      }
    }
  }

  Future<void> _shareAlbum() async {
    try {
      final shareUrl = await _repo.getShareLink(widget.albumId);
      if (mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Share Album'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                QrImageView(data: shareUrl, size: 200),
                const SizedBox(height: 16),
                Text(shareUrl, textAlign: TextAlign.center),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  SharePlus.instance.share(ShareParams(text: shareUrl));
                  Navigator.pop(ctx);
                },
                child: const Text('Share'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed to get share link: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_album?.eventName ?? 'Album'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: _shareAlbum,
          ),
          IconButton(
            icon: const Icon(Icons.upload),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PhotoUploadScreen(albumId: widget.albumId),
                ),
              );
              _loadAlbum();
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _album == null
              ? const Center(child: Text('Album not found'))
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Client: ${_album!.clientName}'),
                                Text('Photos: ${_album!.photos?.length ?? 0}'),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: _album!.photos == null || _album!.photos!.isEmpty
                          ? const Center(child: Text('No photos yet'))
                          : GridView.builder(
                              padding: const EdgeInsets.all(8),
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 3,
                                crossAxisSpacing: 4,
                                mainAxisSpacing: 4,
                              ),
                              itemCount: _album!.photos!.length,
                              itemBuilder: (context, index) {
                                final photo = _album!.photos![index];
                                return GestureDetector(
                                  onLongPress: () => showDialog(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                      title: const Text('Delete Photo?'),
                                      actions: [
                                        TextButton(
                                          onPressed: () => Navigator.pop(ctx),
                                          child: const Text('Cancel'),
                                        ),
                                        TextButton(
                                          onPressed: () {
                                            Navigator.pop(ctx);
                                            _deletePhoto(photo);
                                          },
                                          child: const Text('Delete',
                                              style: TextStyle(color: Colors.red)),
                                        ),
                                      ],
                                    ),
                                  ),
                                  child: CachedNetworkImage(
                                    imageUrl: photo.thumbnailUrl ?? photo.thumbnailPath,
                                    fit: BoxFit.cover,
                                    placeholder: (_, __) =>
                                        const Center(child: CircularProgressIndicator()),
                                    errorWidget: (_, __, ___) =>
                                        const Icon(Icons.broken_image),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
    );
  }
}
