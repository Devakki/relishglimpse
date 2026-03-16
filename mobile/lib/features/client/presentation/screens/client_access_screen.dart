import 'package:flutter/material.dart';
import '../../../../core/api/api_client.dart';
import '../../data/client_repository.dart';
import 'client_gallery_screen.dart';
import 'qr_scanner_screen.dart';

class ClientAccessScreen extends StatefulWidget {
  const ClientAccessScreen({super.key});

  @override
  State<ClientAccessScreen> createState() => _ClientAccessScreenState();
}

class _ClientAccessScreenState extends State<ClientAccessScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tokenController = TextEditingController();
  final _accessCodeController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _tokenController.dispose();
    _accessCodeController.dispose();
    super.dispose();
  }

  /// Extract share token from a full URL or use the raw string directly.
  String _extractToken(String input) {
    input = input.trim();
    // Handle URLs like https://example.com/client/some-uuid-token
    try {
      final uri = Uri.parse(input);
      final segments = uri.pathSegments;
      // last segment after 'client/' is the token
      final idx = segments.indexOf('client');
      if (idx != -1 && idx + 1 < segments.length) {
        return segments[idx + 1];
      }
    } catch (_) {}
    return input;
  }

  Future<void> _scanQr() async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const QrScannerScreen()),
    );
    if (result != null && result.isNotEmpty) {
      setState(() => _tokenController.text = _extractToken(result));
    }
  }

  Future<void> _access() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      final token = _extractToken(_tokenController.text);
      final repo = ClientRepository(ApiClient());
      final result = await repo.access(
        token,
        _accessCodeController.text.trim(),
      );

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ClientGalleryScreen(
              shareToken: token,
              albumName: result['album_name'] ?? 'Gallery',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Access denied: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Logo / title
                Icon(Icons.photo_camera,
                    size: 64, color: Theme.of(context).colorScheme.primary),
                const SizedBox(height: 16),
                const Text(
                  'View Your Photos',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Scan the QR code or enter the link/token shared by your photographer',
                  style: TextStyle(color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 36),

                // QR scan button
                OutlinedButton.icon(
                  onPressed: _scanQr,
                  icon: const Icon(Icons.qr_code_scanner),
                  label: const Text('Scan QR Code'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),

                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Row(children: [
                    Expanded(child: Divider()),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Text('OR', style: TextStyle(color: Colors.grey)),
                    ),
                    Expanded(child: Divider()),
                  ]),
                ),

                TextFormField(
                  controller: _tokenController,
                  decoration: const InputDecoration(
                    labelText: 'Gallery Token or Link',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.link),
                  ),
                  validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _accessCodeController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Access Code (if required)',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.lock_outline),
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _isLoading ? null : _access,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('View Gallery', style: TextStyle(fontSize: 16)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
