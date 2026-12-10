import 'package:flutter/material.dart';

import '../data/laporan_model.dart';

class HomePage extends StatelessWidget {
  final String userEmail;
  final List<LaporanItem> laporan;
  final int pendingCount;
  final bool isOnline;
  final bool isSyncing;
  final VoidCallback onSyncPressed;
  final VoidCallback onOpenLaporanTab;

  const HomePage({
    super.key,
    required this.userEmail,
    required this.laporan,
    required this.pendingCount,
    required this.isOnline,
    required this.isSyncing,
    required this.onSyncPressed,
    required this.onOpenLaporanTab,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final terbaru = laporan.take(3).toList();
    final berat = laporan.where((l) => l.tingkat == 'Berat').length;
    int jumlah(String k) => laporan.where((l) => l.kategori == k).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('SiLapor'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Chip(
              avatar: Icon(
                isOnline
                    ? Icons.signal_cellular_alt
                    : Icons.signal_cellular_off,
                size: 16,
                color: isOnline ? Colors.green : colors.error,
              ),
              label: Text(
                isSyncing
                    ? 'Menyinkronkan...'
                    : (isOnline ? 'Online' : 'Offline'),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Halo, ${userEmail.split('@').first}!',
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const Text('Pantau kerusakan fasilitas publik di wilayahmu.'),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  label: 'Total Laporan',
                  value: '${laporan.length}',
                  icon: Icons.assignment_outlined,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  label: 'Pending Sync',
                  value: '$pendingCount',
                  icon: Icons.cloud_upload_outlined,
                  highlight: pendingCount > 0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  for (final k in kategoriList)
                    Column(
                      children: [
                        Icon(ikonKategori(k), color: colors.primary),
                        Text(
                          '${jumlah(k)}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(k, style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                ],
              ),
            ),
          ),
          if (berat > 0)
            Card(
              color: Colors.red.withValues(alpha: 0.12),
              child: ListTile(
                leading: const Icon(Icons.warning_amber, color: Colors.red),
                title: Text('$berat laporan kerusakan BERAT'),
                subtitle: const Text(
                  'Prioritaskan penanganan lokasi tersebut.',
                ),
              ),
            ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: onOpenLaporanTab,
                  icon: const Icon(Icons.list_alt),
                  label: const Text('Daftar Laporan'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: isSyncing ? null : onSyncPressed,
                  icon: const Icon(Icons.sync),
                  label: const Text('Sinkronkan'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            'Laporan Terbaru',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          if (terbaru.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text('Belum ada laporan. Tambahkan di tab Laporan.'),
              ),
            )
          else
            ...terbaru.map(
              (l) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: Icon(
                    ikonKategori(l.kategori),
                    color: warnaTingkat(l.tingkat),
                  ),
                  title: Text(
                    l.judul,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text('${l.kategori} • ${l.tingkat} • ${l.tanggal}'),
                  trailing: Icon(
                    l.dirty ? Icons.schedule : Icons.cloud_done,
                    color: l.dirty ? Colors.orange : Colors.green,
                    size: 20,
                  ),
                  onTap: onOpenLaporanTab,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final bool highlight;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      color: highlight ? colors.tertiaryContainer : colors.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: colors.primary),
            const SizedBox(height: 10),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
