import 'package:flutter/material.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/models/album.dart';
import '../../data/album_repository.dart';
import 'album_detail_screen.dart';
import 'create_album_screen.dart';

class AlbumListScreen extends StatefulWidget {
  final VoidCallback? onMenuTap;

  const AlbumListScreen({super.key, this.onMenuTap});

  @override
  State<AlbumListScreen> createState() => _AlbumListScreenState();
}

class _AlbumListScreenState extends State<AlbumListScreen> {
  late final AlbumRepository _repo;
  List<Album> _albums = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _repo = AlbumRepository(ApiClient());
    _loadAlbums();
  }

  Future<void> _loadAlbums() async {
    setState(() => _isLoading = true);
    try {
      final albums = await _repo.getAlbums();
      setState(() => _albums = albums);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load albums: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Albums'),
        leading: widget.onMenuTap != null
            ? IconButton(
                icon: const Icon(Icons.menu),
                onPressed: widget.onMenuTap,
              )
            : null,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadAlbums,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final created = await Navigator.push<bool>(
            context,
            MaterialPageRoute(builder: (_) => const CreateAlbumScreen()),
          );
          if (created == true) _loadAlbums();
        },
        child: const Icon(Icons.add),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _albums.isEmpty
              ? const Center(child: Text('No albums yet. Create one!'))
              : RefreshIndicator(
                  onRefresh: _loadAlbums,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _albums.length,
                    itemBuilder: (context, index) {
                      final album = _albums[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(16),
                          title: Text(
                            album.eventName,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Client: ${album.clientName}'),
                              Text('${album.photosCount ?? 0} photos'),
                            ],
                          ),
                          trailing: const Icon(Icons.arrow_forward_ios),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => AlbumDetailScreen(albumId: album.id),
                            ),
                          ).then((_) => _loadAlbums()),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
