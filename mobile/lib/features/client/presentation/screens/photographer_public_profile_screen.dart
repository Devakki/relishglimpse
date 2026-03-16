import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/models/photographer.dart';
import '../../../../core/models/portfolio_photo.dart';
import '../../../profile/data/profile_repository.dart';

/// Public read-only profile shown to clients after they access a gallery.
class PhotographerPublicProfileScreen extends StatefulWidget {
  final String shareToken;

  const PhotographerPublicProfileScreen({super.key, required this.shareToken});

  @override
  State<PhotographerPublicProfileScreen> createState() =>
      _PhotographerPublicProfileScreenState();
}

class _PhotographerPublicProfileScreenState
    extends State<PhotographerPublicProfileScreen> {
  late final ProfileRepository _repo;
  Photographer? _photographer;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _repo = ProfileRepository(ApiClient());
    _load();
  }

  Future<void> _load() async {
    try {
      final p = await _repo.getProfileByToken(widget.shareToken);
      setState(() => _photographer = p);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.tryParse(url.startsWith('http') ? url : 'https://$url');
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('About Photographer')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _photographer == null
              ? const Center(child: Text('Profile not available'))
              : SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header banner
                      Container(
                        width: double.infinity,
                        color: theme.colorScheme.primary,
                        padding: const EdgeInsets.symmetric(
                            vertical: 32, horizontal: 24),
                        child: Column(
                          children: [
                            _avatar(_photographer!.profilePhotoUrl, 80),
                            const SizedBox(height: 14),
                            Text(
                              _photographer!.user?.name ?? 'Photographer',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),

                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Bio
                            if (_photographer!.bio != null &&
                                _photographer!.bio!.isNotEmpty) ...[
                              _sectionTitle(context, 'About'),
                              Text(_photographer!.bio!,
                                  style: const TextStyle(height: 1.6)),
                              const SizedBox(height: 24),
                            ],

                            // Services
                            if (_photographer!.services != null &&
                                _photographer!.services!.isNotEmpty) ...[
                              _sectionTitle(context, 'Services'),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: _photographer!.services!
                                    .map((s) => Chip(label: Text(s)))
                                    .toList(),
                              ),
                              const SizedBox(height: 24),
                            ],

                            // Contact
                            _sectionTitle(context, 'Get In Touch'),
                            if (_photographer!.phone != null)
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: Icon(Icons.phone,
                                    color: theme.colorScheme.primary),
                                title: Text(_photographer!.phone!),
                                onTap: () => _launchUrl(
                                    'tel:${_photographer!.phone}'),
                              ),
                            if (_photographer!.website != null)
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: Icon(Icons.language,
                                    color: theme.colorScheme.primary),
                                title: Text(_photographer!.website!),
                                onTap: () =>
                                    _launchUrl(_photographer!.website!),
                              ),
                            const SizedBox(height: 16),

                            // Social buttons
                            if (_hasSocials()) ...[
                              Row(
                                children: [
                                  if (_photographer!.instagram != null)
                                    _socialBtn(
                                      'Instagram',
                                      Icons.camera_alt,
                                      const Color(0xFFE1306C),
                                      () => _launchUrl(
                                          'https://instagram.com/${_photographer!.instagram}'),
                                    ),
                                  if (_photographer!.facebook != null)
                                    _socialBtn(
                                      'Facebook',
                                      Icons.facebook,
                                      const Color(0xFF1877F2),
                                      () => _launchUrl(
                                          'https://facebook.com/${_photographer!.facebook}'),
                                    ),
                                  if (_photographer!.twitter != null)
                                    _socialBtn(
                                      'Twitter',
                                      Icons.alternate_email,
                                      Colors.black87,
                                      () => _launchUrl(
                                          'https://twitter.com/${_photographer!.twitter}'),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 24),
                            ],

                            // Portfolio grid
                            if (_photographer!.portfolioPhotos != null &&
                                _photographer!.portfolioPhotos!.isNotEmpty) ...[
                              _sectionTitle(context, 'Portfolio'),
                              const SizedBox(height: 12),
                              GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                gridDelegate:
                                    const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 3,
                                  crossAxisSpacing: 3,
                                  mainAxisSpacing: 3,
                                ),
                                itemCount:
                                    _photographer!.portfolioPhotos!.length,
                                itemBuilder: (context, index) {
                                  final photo =
                                      _photographer!.portfolioPhotos![index];
                                  return GestureDetector(
                                    onTap: () => _openPortfolioFullscreen(index),
                                    child: CachedNetworkImage(
                                      imageUrl: photo.photoUrl ?? photo.photoPath,
                                      fit: BoxFit.cover,
                                      placeholder: (_, __) => const Center(
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2)),
                                      errorWidget: (_, __, ___) =>
                                          const Icon(Icons.broken_image),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }

  bool _hasSocials() =>
      _photographer!.instagram != null ||
      _photographer!.facebook != null ||
      _photographer!.twitter != null;

  void _openPortfolioFullscreen(int index) {
    final photos = _photographer!.portfolioPhotos!;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            title: Text(photos[index].category ?? 'Portfolio'),
          ),
          body: PhotoViewGallery.builder(
            itemCount: photos.length,
            pageController: PageController(initialPage: index),
            builder: (_, i) => PhotoViewGalleryPageOptions(
              imageProvider: CachedNetworkImageProvider(
                  photos[i].photoUrl ?? photos[i].photoPath),
              minScale: PhotoViewComputedScale.contained,
              maxScale: PhotoViewComputedScale.covered * 3,
            ),
          ),
        ),
      ),
    );
  }

  Widget _avatar(String? url, double size) {
    if (url != null && url.isNotEmpty) {
      return CircleAvatar(
        radius: size / 2,
        backgroundImage: CachedNetworkImageProvider(url),
      );
    }
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: Colors.white24,
      child: Icon(Icons.person, size: size * 0.6, color: Colors.white),
    );
  }

  Widget _sectionTitle(BuildContext context, String title) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      );

  Widget _socialBtn(
      String label, IconData icon, Color color, VoidCallback onTap) =>
      Padding(
        padding: const EdgeInsets.only(right: 10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: color.withAlpha(26),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: color.withAlpha(77)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: color, size: 16),
                const SizedBox(width: 5),
                Text(label, style: TextStyle(color: color, fontSize: 12)),
              ],
            ),
          ),
        ),
      );
}
