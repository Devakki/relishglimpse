import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:path_provider/path_provider.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/models/photographer.dart';
import '../../data/profile_repository.dart';

class EditProfileScreen extends StatefulWidget {
  final Photographer photographer;
  final String userName;

  const EditProfileScreen({
    super.key,
    required this.photographer,
    required this.userName,
  });

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final ProfileRepository _repo;

  late final TextEditingController _bioCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _websiteCtrl;
  late final TextEditingController _instagramCtrl;
  late final TextEditingController _facebookCtrl;
  late final TextEditingController _twitterCtrl;

  final List<String> _services = [];
  final TextEditingController _serviceCtrl = TextEditingController();

  bool _isSaving = false;
  bool _isUploadingPhoto = false;
  String? _currentPhotoUrl;

  @override
  void initState() {
    super.initState();
    _repo = ProfileRepository(ApiClient());
    final p = widget.photographer;
    _bioCtrl = TextEditingController(text: p.bio ?? '');
    _phoneCtrl = TextEditingController(text: p.phone ?? '');
    _websiteCtrl = TextEditingController(text: p.website ?? '');
    _instagramCtrl = TextEditingController(text: p.instagram ?? '');
    _facebookCtrl = TextEditingController(text: p.facebook ?? '');
    _twitterCtrl = TextEditingController(text: p.twitter ?? '');
    _services.addAll(p.services ?? []);
    _currentPhotoUrl = p.profilePhotoUrl;
  }

  @override
  void dispose() {
    for (final c in [
      _bioCtrl, _phoneCtrl, _websiteCtrl,
      _instagramCtrl, _facebookCtrl, _twitterCtrl, _serviceCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickAndUploadAvatar() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;

    setState(() => _isUploadingPhoto = true);
    try {
      final tempDir = await getTemporaryDirectory();
      final compressed = await FlutterImageCompress.compressAndGetFile(
        picked.path,
        '${tempDir.path}/avatar.jpg',
        quality: 80,
        minWidth: 500,
        minHeight: 500,
      );

      if (compressed == null) throw Exception('Compression failed');

      await _repo.uploadProfilePhoto(compressed.path);
      // Reload profile to get new signed URL
      final updated = await _repo.getMyProfile(widget.photographer.id);
      setState(() => _currentPhotoUrl = updated.profilePhotoUrl);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile photo updated!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Upload failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _isUploadingPhoto = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      await _repo.updateProfile({
        'bio': _bioCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        'website': _websiteCtrl.text.trim(),
        'instagram': _instagramCtrl.text.trim(),
        'facebook': _facebookCtrl.text.trim(),
        'twitter': _twitterCtrl.text.trim(),
        'services': _services,
      });
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Save failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : _save,
            child: _isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Text('Save', style: TextStyle(color: Colors.white, fontSize: 16)),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar picker
              Center(
                child: Stack(
                  children: [
                    GestureDetector(
                      onTap: _isUploadingPhoto ? null : _pickAndUploadAvatar,
                      child: CircleAvatar(
                        radius: 50,
                        backgroundColor: Colors.grey.shade200,
                        backgroundImage: _currentPhotoUrl != null
                            ? CachedNetworkImageProvider(_currentPhotoUrl!)
                            : null,
                        child: _currentPhotoUrl == null
                            ? const Icon(Icons.person, size: 50, color: Colors.grey)
                            : null,
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: CircleAvatar(
                        radius: 16,
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        child: _isUploadingPhoto
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.camera_alt, size: 16, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              _SectionHeader('About'),
              TextFormField(
                controller: _bioCtrl,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Bio',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 20),

              _SectionHeader('Contact'),
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone',
                  prefixIcon: Icon(Icons.phone),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _websiteCtrl,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'Website',
                  prefixIcon: Icon(Icons.language),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),

              _SectionHeader('Social Media'),
              TextFormField(
                controller: _instagramCtrl,
                decoration: const InputDecoration(
                  labelText: 'Instagram',
                  prefixText: '@',
                  prefixIcon: Icon(Icons.camera_alt),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _facebookCtrl,
                decoration: const InputDecoration(
                  labelText: 'Facebook',
                  prefixIcon: Icon(Icons.facebook),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _twitterCtrl,
                decoration: const InputDecoration(
                  labelText: 'Twitter / X',
                  prefixText: '@',
                  prefixIcon: Icon(Icons.alternate_email),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),

              _SectionHeader('Services'),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: _services
                    .map((s) => Chip(
                          label: Text(s),
                          onDeleted: () => setState(() => _services.remove(s)),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _serviceCtrl,
                      decoration: const InputDecoration(
                        hintText: 'Add a service (e.g. Wedding)',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      onSubmitted: (_) => _addService(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _addService,
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  void _addService() {
    final s = _serviceCtrl.text.trim();
    if (s.isNotEmpty && !_services.contains(s)) {
      setState(() => _services.add(s));
      _serviceCtrl.clear();
    }
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      );
}
