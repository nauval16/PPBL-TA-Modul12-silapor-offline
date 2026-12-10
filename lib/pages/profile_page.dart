import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/laporan_model.dart';
import '../utils/snackbar_helper.dart';

class ProfilePage extends StatelessWidget {
  final User user;
  final List<LaporanItem> laporan;
  final int pendingCount;
  final bool isDark;
  final bool isSyncing;
  final ValueChanged<bool> onThemeChanged;
  final VoidCallback onSyncPressed;

  const ProfilePage({
    super.key,
    required this.user,
    required this.laporan,
    required this.pendingCount,
    required this.isDark,
    required this.isSyncing,
    required this.onThemeChanged,
    required this.onSyncPressed,
  });

  Future<void> _confirmLogout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari Akun?'),
        content: Text(
          pendingCount > 0
              ? 'Masih ada $pendingCount laporan belum tersinkron. '
                    'Data tetap tersimpan di perangkat hingga Anda masuk lagi.'
              : 'Anda perlu koneksi internet untuk masuk kembali nanti.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await Supabase.instance.client.auth.signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final email = user.email ?? 'Petugas SiLapor';
    int jumlahTingkat(String t) => laporan.where((l) => l.tingkat == t).length;

    return Scaffold(
      appBar: AppBar(title: const Text('Profil Petugas')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 38,
                  backgroundColor: colors.primaryContainer,
                  child: Icon(
                    Icons.engineering,
                    size: 40,
                    color: colors.primary,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  email.split('@').first,
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                Text(email, style: TextStyle(color: colors.onSurfaceVariant)),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Statistik Laporan (SQLite)',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text('Total laporan aktif: ${laporan.length}'),
                  for (final t in tingkatList)
                    Text('Kerusakan $t: ${jumlahTingkat(t)}'),
                  Text('Menunggu sinkronisasi: $pendingCount'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: SwitchListTile(
              secondary: Icon(isDark ? Icons.dark_mode : Icons.light_mode),
              title: const Text('Mode Gelap'),
              subtitle: const Text('Nyaman untuk inspeksi PJU malam hari'),
              value: isDark,
              onChanged: (val) {
                onThemeChanged(val);
                SnackbarHelper.showInfo(
                  context,
                  val ? 'Mode gelap diaktifkan.' : 'Mode terang diaktifkan.',
                );
              },
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: isSyncing ? null : onSyncPressed,
            icon: const Icon(Icons.sync),
            label: Text(isSyncing ? 'Menyinkronkan...' : 'Sinkronkan Laporan'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => _confirmLogout(context),
            style: OutlinedButton.styleFrom(
              foregroundColor: colors.error,
              side: BorderSide(color: colors.error),
            ),
            icon: const Icon(Icons.logout),
            label: const Text('Keluar'),
          ),
        ],
      ),
    );
  }
}
