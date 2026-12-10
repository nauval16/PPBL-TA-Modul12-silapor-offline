import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/laporan_model.dart';
import '../data/laporan_repository.dart';
import '../utils/snackbar_helper.dart';
import 'home_page.dart';
import 'laporan_page.dart';
import 'profile_page.dart';

class MainShell extends StatefulWidget {
  final LaporanRepository repo;
  final User user;
  final bool isDark;
  final ValueChanged<bool> onThemeChanged;

  const MainShell({
    super.key,
    required this.repo,
    required this.user,
    required this.isDark,
    required this.onThemeChanged,
  });

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  int _selectedIndex = 0;
  List<LaporanItem> _laporan = [];
  int _pendingCount = 0;
  bool _isSyncing = false;
  bool _isOnline = true;
  StreamSubscription<List<ConnectivityResult>>? _connSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadLocalAndSync();
    // Sinkron otomatis saat jaringan kembali
    _connSub = Connectivity().onConnectivityChanged.listen((results) {
      final online = !results.contains(ConnectivityResult.none);
      if (mounted) setState(() => _isOnline = online);
      if (online) _syncNow(silent: true);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _connSub?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _syncNow(silent: true);
  }

  Future<void> _loadLocal() async {
    final laporan = await widget.repo.getLocalLaporan(widget.user.id);
    final pending = await widget.repo.countPending(widget.user.id);
    if (mounted) {
      setState(() {
        _laporan = laporan;
        _pendingCount = pending;
      });
    }
  }

  Future<void> _loadLocalAndSync() async {
    await _loadLocal();
    await _syncNow(silent: true);
  }

  Future<void> _syncNow({bool silent = false}) async {
    if (_isSyncing || !mounted) return;
    setState(() => _isSyncing = true);
    try {
      await widget.repo.sync(widget.user.id);
      await _loadLocal();
      if (mounted && !silent) {
        SnackbarHelper.showSuccess(
          context,
          'Laporan berhasil disinkronkan ke server.',
        );
      }
    } catch (_) {
      await _loadLocal();
      if (mounted && !silent) {
        SnackbarHelper.showError(
          context,
          'Sinyal tidak tersedia. Laporan tetap aman di perangkat.',
        );
      }
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          HomePage(
            userEmail: widget.user.email ?? '-',
            laporan: _laporan,
            pendingCount: _pendingCount,
            isOnline: _isOnline,
            isSyncing: _isSyncing,
            onSyncPressed: () => _syncNow(),
            onOpenLaporanTab: () => setState(() => _selectedIndex = 1),
          ),
          LaporanPage(
            repo: widget.repo,
            userId: widget.user.id,
            laporan: _laporan,
            pendingCount: _pendingCount,
            isSyncing: _isSyncing,
            onDataChanged: _loadLocalAndSync,
            onSyncPressed: () => _syncNow(),
          ),
          ProfilePage(
            user: widget.user,
            laporan: _laporan,
            pendingCount: _pendingCount,
            isDark: widget.isDark,
            isSyncing: _isSyncing,
            onThemeChanged: widget.onThemeChanged,
            onSyncPressed: () => _syncNow(),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (i) => setState(() => _selectedIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            selectedIcon: Icon(Icons.assignment),
            label: 'Laporan',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
