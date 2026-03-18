import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/models/photographer.dart';
import '../../../../core/models/user.dart';
import '../../data/profile_repository.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatefulWidget {
  final User user;
  final VoidCallback? onMenuTap;

  const ProfileScreen({super.key, required this.user, this.onMenuTap});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final ProfileRepository _repo;
  Photographer? _photographer;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _repo = ProfileRepository(ApiClient());
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() => _isLoading = true);
    try {
      final p = await _repo.getMyProfile(widget.user.photographer!.id);
      setState(() => _photographer = p);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed to load profile: $e')));
      }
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        leading: widget.onMenuTap != null
            ? IconButton(
                icon: const Icon(Icons.menu),
                onPressed: widget.onMenuTap,
              )
            : null,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: _photographer == null
                ? null
                : () async {
                    final updated = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => EditProfileScreen(
                          photographer: _photographer!,
                          userName: widget.user.name,
                        ),
                      ),
                    );
                    if (updated == true) _loadProfile();
                  },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _photographer == null
              ? const Center(child: Text('Could not load profile'))
              : RefreshIndicator(
                  onRefresh: _loadProfile,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: _ProfileBody(
                      photographer: _photographer!,
                      userName: widget.user.name,
                      userEmail: widget.user.email,
                      onLaunchUrl: _launchUrl,
                    ),
                  ),
                ),
    );
  }
}

class _ProfileBody extends StatelessWidget {
  final Photographer photographer;
  final String userName;
  final String userEmail;
  final Future<void> Function(String) onLaunchUrl;

  const _ProfileBody({
    required this.photographer,
    required this.userName,
    required this.userEmail,
    required this.onLaunchUrl,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        // Header
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: theme.colorScheme.primary,
          ),
          padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
          child: Column(
            children: [
              _Avatar(
                url: photographer.profilePhotoUrl,
                size: 90,
              ),
              const SizedBox(height: 16),
              Text(
                userName,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                userEmail,
                style: const TextStyle(color: Colors.white70, fontSize: 14),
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
              if (photographer.bio != null && photographer.bio!.isNotEmpty) ...[
                _SectionTitle('About'),
                Text(photographer.bio!, style: const TextStyle(height: 1.6)),
                const SizedBox(height: 24),
              ],

              // Services
              if (photographer.services != null &&
                  photographer.services!.isNotEmpty) ...[
                _SectionTitle('Services'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: photographer.services!
                      .map((s) => Chip(label: Text(s)))
                      .toList(),
                ),
                const SizedBox(height: 24),
              ],

              // Contact
              _SectionTitle('Contact'),
              const SizedBox(height: 8),
              if (photographer.phone != null)
                _ContactRow(
                  icon: Icons.phone,
                  text: photographer.phone!,
                  onTap: () => onLaunchUrl('tel:${photographer.phone}'),
                ),
              if (photographer.website != null)
                _ContactRow(
                  icon: Icons.language,
                  text: photographer.website!,
                  onTap: () => onLaunchUrl(photographer.website!),
                ),
              const SizedBox(height: 24),

              // Social Media
              if (_hasSocials(photographer)) ...[
                _SectionTitle('Social Media'),
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (photographer.instagram != null)
                      _SocialButton(
                        label: 'Instagram',
                        icon: Icons.camera_alt,
                        color: const Color(0xFFE1306C),
                        onTap: () => onLaunchUrl(
                            'https://instagram.com/${photographer.instagram}'),
                      ),
                    if (photographer.facebook != null)
                      _SocialButton(
                        label: 'Facebook',
                        icon: Icons.facebook,
                        color: const Color(0xFF1877F2),
                        onTap: () => onLaunchUrl(
                            'https://facebook.com/${photographer.facebook}'),
                      ),
                    if (photographer.twitter != null)
                      _SocialButton(
                        label: 'Twitter / X',
                        icon: Icons.alternate_email,
                        color: Colors.black,
                        onTap: () => onLaunchUrl(
                            'https://twitter.com/${photographer.twitter}'),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  bool _hasSocials(Photographer p) =>
      p.instagram != null || p.facebook != null || p.twitter != null;
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle(this.title);

  @override
  Widget build(BuildContext context) => Padding(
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
}

class _ContactRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final VoidCallback? onTap;

  const _ContactRow({required this.icon, required this.text, this.onTap});

  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
        title: Text(text),
        onTap: onTap,
      );
}

class _SocialButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _SocialButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: color.withAlpha(26),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: color.withAlpha(77)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: color, size: 18),
                const SizedBox(width: 6),
                Text(label, style: TextStyle(color: color, fontSize: 13)),
              ],
            ),
          ),
        ),
      );
}

class _Avatar extends StatelessWidget {
  final String? url;
  final double size;

  const _Avatar({this.url, required this.size});

  @override
  Widget build(BuildContext context) {
    if (url != null && url!.isNotEmpty) {
      return CircleAvatar(
        radius: size / 2,
        backgroundImage: CachedNetworkImageProvider(url!),
      );
    }
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: Colors.white24,
      child: Icon(Icons.person, size: size * 0.55, color: Colors.white),
    );
  }
}
