import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'data/laporan_repository.dart';
import 'pages/auth_page.dart';
import 'pages/main_shell.dart';
import 'pages/splash_page.dart';

const String themeKey = 'silapor_theme';
const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const String supabaseKey = String.fromEnvironment('SUPABASE_KEY');

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SiLaporApp());
}

class _AppBootstrap {
  final LaporanRepository repo;

  _AppBootstrap(this.repo);
}

class SiLaporApp extends StatefulWidget {
  const SiLaporApp({super.key});

  @override
  State<SiLaporApp> createState() => _SiLaporAppState();
}

class _SiLaporAppState extends State<SiLaporApp> {
  late final Future<_AppBootstrap> _initFuture;
  bool _isDark = false;
  SharedPreferencesAsync? _prefs;

  @override
  void initState() {
    super.initState();
    _initFuture = _initializeApp();
  }

  Future<_AppBootstrap> _initializeApp() async {
    if (supabaseUrl.isEmpty || supabaseKey.isEmpty) {
      throw Exception('SUPABASE_URL atau SUPABASE_KEY belum diatur.');
    }
    // Baca tema tersimpan
    final prefs = SharedPreferencesAsync();
    final savedTheme = await prefs.getString(themeKey);

    await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseKey);
    final repo = LaporanRepository(Supabase.instance.client);
    await repo.initDatabase();

    await Future<void>.delayed(const Duration(milliseconds: 900));

    _prefs = prefs;
    _isDark = savedTheme == 'dark';
    return _AppBootstrap(repo);
  }

  Future<void> _toggleTheme(bool darkValue) async {
    setState(() => _isDark = darkValue);
    await _prefs?.setString(themeKey, darkValue ? 'dark' : 'light');
  }

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFFE65100);
    return MaterialApp(
      title: 'SiLapor',
      debugShowCheckedModeBanner: false,
      themeMode: _isDark ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: seed),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.dark,
        ),
      ),
      home: FutureBuilder<_AppBootstrap>(
        future: _initFuture,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const SplashPage();
          }
          if (snap.hasError || !snap.hasData) {
            return SplashPage(errorMessage: snap.error.toString());
          }
          final boot = snap.data!;
          // Pemeriksaan sesi: belum login -> AuthPage, sudah -> MainShell
          return StreamBuilder<AuthState>(
            stream: Supabase.instance.client.auth.onAuthStateChange,
            builder: (context, _) {
              final session = Supabase.instance.client.auth.currentSession;
              if (session == null) return const AuthPage();
              return MainShell(
                key: ValueKey(session.user.id),
                repo: boot.repo,
                user: session.user,
                isDark: _isDark,
                onThemeChanged: _toggleTheme,
              );
            },
          );
        },
      ),
    );
  }
}
