import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path_provider/path_provider.dart';
import '../../../../core/api/api_client.dart';
import '../../data/album_repository.dart';

class PhotoUploadScreen extends StatefulWidget {
  final int albumId;

  const PhotoUploadScreen({super.key, required this.albumId});

  @override
  State<PhotoUploadScreen> createState() => _PhotoUploadScreenState();
}

class _PhotoUploadScreenState extends State<PhotoUploadScreen> {
  final ImagePicker _picker = ImagePicker();
  List<File> _selectedFiles = [];
  bool _isUploading = false;
  double _uploadProgress = 0;

  Future<void> _pickImages() async {
    final images = await _picker.pickMultiImage();
    if (images.isNotEmpty) {
      setState(() => _selectedFiles = images.map((x) => File(x.path)).toList());
    }
  }

  Future<List<String>> _compressImages() async {
    final tempDir = await getTemporaryDirectory();
    final compressed = <String>[];

    for (int i = 0; i < _selectedFiles.length; i++) {
      final targetPath = '${tempDir.path}/compressed_$i.jpg';
      final result = await FlutterImageCompress.compressAndGetFile(
        _selectedFiles[i].path,
        targetPath,
        quality: 80,
        minWidth: 1920,
        minHeight: 1,
      );
      if (result != null) compressed.add(result.path);
    }

    return compressed;
  }

  Future<void> _uploadPhotos() async {
    if (_selectedFiles.isEmpty) return;

    setState(() {
      _isUploading = true;
      _uploadProgress = 0;
    });

    try {
      final compressedPaths = await _compressImages();
      final repo = AlbumRepository(ApiClient());

      await repo.uploadPhotos(
        widget.albumId,
        compressedPaths,
        (sent, total) {
          setState(() => _uploadProgress = sent / total);
        },
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Photos uploaded successfully!')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Upload failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Upload Photos')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ElevatedButton.icon(
              onPressed: _isUploading ? null : _pickImages,
              icon: const Icon(Icons.photo_library),
              label: const Text('Select Photos'),
            ),
            const SizedBox(height: 16),
            if (_selectedFiles.isNotEmpty)
              Text(
                '${_selectedFiles.length} photo(s) selected',
                textAlign: TextAlign.center,
              ),
            const SizedBox(height: 8),
            if (_selectedFiles.isNotEmpty)
              Expanded(
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 4,
                    mainAxisSpacing: 4,
                  ),
                  itemCount: _selectedFiles.length,
                  itemBuilder: (context, index) => Image.file(
                    _selectedFiles[index],
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            if (_isUploading) ...[
              const SizedBox(height: 16),
              LinearProgressIndicator(value: _uploadProgress),
              const SizedBox(height: 8),
              Text(
                '${(_uploadProgress * 100).toStringAsFixed(0)}%',
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: (_isUploading || _selectedFiles.isEmpty)
                  ? null
                  : _uploadPhotos,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: _isUploading
                  ? const Text('Uploading...')
                  : const Text('Upload', style: TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }
}
