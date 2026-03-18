import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:path_provider/path_provider.dart';
import 'package:photo_view/photo_view.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/models/photographer.dart';
import '../../../../core/models/portfolio_photo.dart';
import '../../../profile/data/profile_repository.dart';

class PortfolioScreen extends StatefulWidget {
  final Photographer photographer;
  final VoidCallback? onMenuTap;

  const PortfolioScreen({super.key, required this.photographer, this.onMenuTap});

  @override
  State<PortfolioScreen> createState() => _PortfolioScreenState();
}

class _PortfolioScreenState extends State<PortfolioScreen> {
  late final ProfileRepository _repo;
  List<PortfolioPhoto> _photos = [];
  bool _isLoading = true;
  String? _selectedCategory;

  @override
  void initState() {
    super.initState();
    _repo = ProfileRepository(ApiClient());
    _loadPortfolio();
  }

  Future<void> _loadPortfolio() async {
    setState(() => _isLoading = true);
    try {
      final p = await _repo.getMyProfile(widget.photographer.id);
      setState(() => _photos = p.portfolioPhotos ?? []);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed to load portfolio: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _uploadPhoto() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;

    String? category;
    bool isFeatured = false;

    await showDialog(
      context: context,
      builder: (ctx) => _UploadDialog(
        onConfirm: (cat, featured) {
          category = cat;
          isFeatured = featured;
        },
      ),
    );

    try {
      final tempDir = await getTemporaryDirectory();
      final compressed = await FlutterImageCompress.compressAndGetFile(
        picked.path,
        '${tempDir.path}/portfolio_${DateTime.now().millisecondsSinceEpoch}.jpg',
        quality: 80,
        minWidth: 1920,
        minHeight: 1,
      );

      if (compressed == null) throw Exception('Compression failed');

      await _repo.uploadPortfolioPhoto(compressed.path, category, isFeatured);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Photo added to portfolio!')),
        );
        _loadPortfolio();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Upload failed: $e')));
      }
    }
  }

  Future<void> _deletePhoto(PortfolioPhoto photo) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove Photo?'),
        content: const Text('This will permanently delete this portfolio photo.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _repo.deletePortfolioPhoto(photo.id);
      _loadPortfolio();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Delete failed: $e')));
      }
    }
  }

  List<String> get _categories {
    final cats = _photos
        .where((p) => p.category != null)
        .map((p) => p.category!)
        .toSet()
        .toList();
    return cats;
  }

  List<PortfolioPhoto> get _filteredPhotos => _selectedCategory == null
      ? _photos
      : _photos.where((p) => p.category == _selectedCategory).toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Portfolio'),
        leading: widget.onMenuTap != null
            ? IconButton(
                icon: const Icon(Icons.menu),
                onPressed: widget.onMenuTap,
              )
            : null,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_photo_alternate),
            tooltip: 'Add Photo',
            onPressed: _uploadPhoto,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Category filter chips
                if (_categories.isNotEmpty)
                  SizedBox(
                    height: 48,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      children: [
                        _FilterChip(
                          label: 'All',
                          selected: _selectedCategory == null,
                          onTap: () => setState(() => _selectedCategory = null),
                        ),
                        ..._categories.map((cat) => _FilterChip(
                              label: cat,
                              selected: _selectedCategory == cat,
                              onTap: () => setState(() => _selectedCategory = cat),
                            )),
                      ],
                    ),
                  ),

                Expanded(
                  child: _filteredPhotos.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.photo_library_outlined,
                                  size: 64, color: Colors.grey),
                              const SizedBox(height: 16),
                              const Text('No portfolio photos yet'),
                              const SizedBox(height: 8),
                              ElevatedButton.icon(
                                onPressed: _uploadPhoto,
                                icon: const Icon(Icons.add),
                                label: const Text('Add Your First Photo'),
                              ),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _loadPortfolio,
                          child: GridView.builder(
                            padding: const EdgeInsets.all(4),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              crossAxisSpacing: 3,
                              mainAxisSpacing: 3,
                            ),
                            itemCount: _filteredPhotos.length,
                            itemBuilder: (context, index) {
                              final photo = _filteredPhotos[index];
                              return _PortfolioTile(
                                photo: photo,
                                onDelete: () => _deletePhoto(photo),
                                onTap: () => _openFullscreen(index),
                              );
                            },
                          ),
                        ),
                ),
              ],
            ),
    );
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
            title: Text(_filteredPhotos[index].category ?? 'Portfolio'),
          ),
          body: PhotoView(
            imageProvider: CachedNetworkImageProvider(
              _filteredPhotos[index].photoUrl ?? _filteredPhotos[index].photoPath,
            ),
            minScale: PhotoViewComputedScale.contained,
            maxScale: PhotoViewComputedScale.covered * 3,
          ),
        ),
      ),
    );
  }
}

class _PortfolioTile extends StatelessWidget {
  final PortfolioPhoto photo;
  final VoidCallback onDelete;
  final VoidCallback onTap;

  const _PortfolioTile({
    required this.photo,
    required this.onDelete,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onDelete,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CachedNetworkImage(
            imageUrl: photo.photoUrl ?? photo.photoPath,
            fit: BoxFit.cover,
            placeholder: (_, __) =>
                const Center(child: CircularProgressIndicator(strokeWidth: 2)),
            errorWidget: (_, __, ___) => const Icon(Icons.broken_image),
          ),
          if (photo.isFeatured)
            const Positioned(
              top: 4,
              left: 4,
              child: Icon(Icons.star, color: Colors.amber, size: 18),
            ),
          if (photo.category != null)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                color: Colors.black54,
                padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
                child: Text(
                  photo.category!,
                  style: const TextStyle(color: Colors.white, fontSize: 10),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip(
      {required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: FilterChip(
          label: Text(label),
          selected: selected,
          onSelected: (_) => onTap(),
        ),
      );
}

class _UploadDialog extends StatefulWidget {
  final void Function(String? category, bool isFeatured) onConfirm;

  const _UploadDialog({required this.onConfirm});

  @override
  State<_UploadDialog> createState() => _UploadDialogState();
}

class _UploadDialogState extends State<_UploadDialog> {
  final _catCtrl = TextEditingController();
  bool _isFeatured = false;

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Portfolio Photo Details'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _catCtrl,
              decoration: const InputDecoration(
                labelText: 'Category (optional)',
                hintText: 'e.g. Wedding, Portrait',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              title: const Text('Mark as Featured'),
              value: _isFeatured,
              onChanged: (v) => setState(() => _isFeatured = v),
              contentPadding: EdgeInsets.zero,
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              widget.onConfirm(
                _catCtrl.text.trim().isEmpty ? null : _catCtrl.text.trim(),
                _isFeatured,
              );
              Navigator.pop(context);
            },
            child: const Text('Continue'),
          ),
        ],
      );
}
