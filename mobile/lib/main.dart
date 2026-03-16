import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/api/api_client.dart';
import 'features/auth/presentation/screens/login_screen.dart';
import 'features/albums/presentation/screens/album_list_screen.dart';

void main() {
  runApp(const ProviderScope(child: RelishGlimpseApp()));
}

class RelishGlimpseApp extends StatelessWidget {
  const RelishGlimpseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Relish Glimpse',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1A1A2E),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1A1A2E),
          foregroundColor: Colors.white,
        ),
      ),
      home: const _AppEntry(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class _AppEntry extends StatefulWidget {
  const _AppEntry();

  @override
  State<_AppEntry> createState() => _AppEntryState();
}

class _AppEntryState extends State<_AppEntry> {
  bool _isLoading = true;
  bool _isAuthenticated = false;

  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    final apiClient = ApiClient();
    final hasToken = await apiClient.hasToken();
    setState(() {
      _isAuthenticated = hasToken;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    return _isAuthenticated ? const AlbumListScreen() : const LoginScreen();
  }
}
