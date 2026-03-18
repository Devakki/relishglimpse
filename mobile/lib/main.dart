import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/api/api_client.dart';
import 'core/models/user.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/auth/presentation/screens/login_screen.dart';
import 'features/albums/presentation/screens/album_list_screen.dart';
import 'features/portfolio/presentation/screens/portfolio_screen.dart';
import 'features/profile/presentation/screens/profile_screen.dart';
import 'features/client/presentation/screens/client_access_screen.dart';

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
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          selectedItemColor: Color(0xFF1A1A2E),
          unselectedItemColor: Colors.grey,
        ),
      ),
      home: const _AppEntry(),
      debugShowCheckedModeBanner: false,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Entry: checks auth then routes to photographer shell or login
// ─────────────────────────────────────────────────────────────────────────────

class _AppEntry extends StatefulWidget {
  const _AppEntry();

  @override
  State<_AppEntry> createState() => _AppEntryState();
}

class _AppEntryState extends State<_AppEntry> {
  bool _isLoading = true;
  User? _user;

  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    final apiClient = ApiClient();
    if (await apiClient.hasToken()) {
      try {
        final repo = AuthRepository(apiClient);
        final user = await repo.me();
        setState(() => _user = user);
      } catch (_) {
        // Token expired — clear it
        await apiClient.clearToken();
      }
    }
    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_user != null) {
      return PhotographerShell(user: _user!);
    }
    return LoginScreen(onLogin: (user) => setState(() => _user = user));
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Photographer shell — bottom navigation for Albums / Portfolio / Profile
// ─────────────────────────────────────────────────────────────────────────────

class PhotographerShell extends StatefulWidget {
  final User user;

  const PhotographerShell({super.key, required this.user});

  @override
  State<PhotographerShell> createState() => _PhotographerShellState();
}

class _PhotographerShellState extends State<PhotographerShell> {
  int _currentIndex = 0;
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  void _openDrawer() => _scaffoldKey.currentState?.openDrawer();

  Future<void> _logout() async {
    try {
      await AuthRepository(ApiClient()).logout();
    } catch (_) {}
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const _AppEntry()),
        (_) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final photographer = widget.user.photographer;

    final pages = [
      AlbumListScreen(onMenuTap: _openDrawer),
      if (photographer != null)
        PortfolioScreen(photographer: photographer, onMenuTap: _openDrawer)
      else
        const Center(child: Text('Profile not set up')),
      ProfileScreen(user: widget.user, onMenuTap: _openDrawer),
      const ClientAccessScreen(),
    ];

    return Scaffold(
      key: _scaffoldKey,
      body: IndexedStack(index: _currentIndex, children: pages),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.folder_open),
            label: 'Albums',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.photo_library),
            label: 'Portfolio',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profile',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.qr_code_scanner),
            label: 'Client View',
          ),
        ],
      ),
      // Drawer with logout
      drawer: Drawer(
        child: Column(
          children: [
            UserAccountsDrawerHeader(
              accountName: Text(widget.user.name),
              accountEmail: Text(widget.user.email),
              currentAccountPicture: CircleAvatar(
                backgroundColor: Colors.white,
                child: Text(
                  widget.user.name.isNotEmpty
                      ? widget.user.name[0].toUpperCase()
                      : '?',
                  style: const TextStyle(
                      fontSize: 28, color: Color(0xFF1A1A2E)),
                ),
              ),
              decoration: const BoxDecoration(color: Color(0xFF1A1A2E)),
            ),
            ListTile(
              leading: const Icon(Icons.folder_open),
              title: const Text('Albums'),
              onTap: () {
                setState(() => _currentIndex = 0);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Portfolio'),
              onTap: () {
                setState(() => _currentIndex = 1);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.person),
              title: const Text('Profile'),
              onTap: () {
                setState(() => _currentIndex = 2);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.qr_code_scanner),
              title: const Text('Client Gallery View'),
              onTap: () {
                setState(() => _currentIndex = 3);
                Navigator.pop(context);
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text('Logout',
                  style: TextStyle(color: Colors.red)),
              onTap: _logout,
            ),
          ],
        ),
      ),
    );
  }
}
