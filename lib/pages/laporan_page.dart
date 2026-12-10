import 'package:flutter/material.dart';

import '../data/laporan_model.dart';
import '../data/laporan_repository.dart';
import '../utils/snackbar_helper.dart';

class LaporanPage extends StatefulWidget {
  final LaporanRepository repo;
  final String userId;
  final List<LaporanItem> laporan;
  final int pendingCount;
  final bool isSyncing;
  final Future<void> Function() onDataChanged;
  final VoidCallback onSyncPressed;

  const LaporanPage({
    super.key,
    required this.repo,
    required this.userId,
    required this.laporan,
    required this.pendingCount,
    required this.isSyncing,
    required this.onDataChanged,
    required this.onSyncPressed,
  });

  @override
  State<LaporanPage> createState() => _LaporanPageState();
}

class _LaporanPageState extends State<LaporanPage> {
  String _query = '';
  String? _filterKategori;

  Future<void> _openForm({LaporanItem? editItem}) async {
    final judulCtrl = TextEditingController(text: editItem?.judul ?? '');
    final isiCtrl = TextEditingController(text: editItem?.isi ?? '');
    String kategori = editItem?.kategori ?? kategoriList.first;
    String tingkat = editItem?.tingkat ?? tingkatList.first;
    DateTime pickedDate = editItem != null
        ? DateTime.tryParse(editItem.tanggal) ?? DateTime.now()
        : DateTime.now();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          final dateStr = pickedDate.toIso8601String().substring(0, 10);
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              MediaQuery.of(sheetCtx).viewInsets.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  editItem == null ? 'Tambah Laporan' : 'Edit Laporan',
                  style: Theme.of(sheetCtx).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: judulCtrl,
                  maxLength: 100,
                  decoration: const InputDecoration(
                    labelText: 'Lokasi / Masalah',
                    hintText: 'contoh: Jl. Sukabirus No. 12 berlubang',
                    border: OutlineInputBorder(),
                  ),
                ),
                const Text('Kategori'),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final k in kategoriList)
                      ChoiceChip(
                        avatar: Icon(ikonKategori(k), size: 18),
                        label: Text(k),
                        selected: kategori == k,
                        onSelected: (_) => setSheetState(() => kategori = k),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text('Tingkat kerusakan'),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final t in tingkatList)
                      ChoiceChip(
                        label: Text(t),
                        selected: tingkat == t,
                        selectedColor: warnaTingkat(t).withValues(alpha: 0.3),
                        onSelected: (_) => setSheetState(() => tingkat = t),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: isiCtrl,
                  maxLines: 3,
                  maxLength: 1000,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi Kerusakan',
                    border: OutlineInputBorder(),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: sheetCtx,
                      initialDate: pickedDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                    );
                    if (d != null) setSheetState(() => pickedDate = d);
                  },
                  icon: const Icon(Icons.calendar_today),
                  label: Text('Tanggal: $dateStr'),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () async {
                    if (judulCtrl.text.trim().isEmpty ||
                        isiCtrl.text.trim().isEmpty) {
                      SnackbarHelper.showError(
                        context,
                        'Lokasi dan deskripsi kerusakan wajib diisi.',
                      );
                      return;
                    }
                    if (editItem == null) {
                      await widget.repo.createLaporan(
                        userId: widget.userId,
                        judul: judulCtrl.text,
                        kategori: kategori,
                        tingkat: tingkat,
                        isi: isiCtrl.text,
                        tanggal: dateStr,
                      );
                      if (mounted) {
                        SnackbarHelper.showSuccess(
                          context,
                          'Laporan disimpan di perangkat (menunggu sync).',
                        );
                      }
                    } else {
                      await widget.repo.updateLaporan(
                        editItem,
                        judul: judulCtrl.text,
                        kategori: kategori,
                        tingkat: tingkat,
                        isi: isiCtrl.text,
                        tanggal: dateStr,
                      );
                      if (mounted) {
                        SnackbarHelper.showInfo(
                          context,
                          'Perubahan laporan disimpan.',
                        );
                      }
                    }
                    if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                    await widget.onDataChanged();
                  },
                  child: const Text('Simpan Laporan'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _deleteWithUndo(LaporanItem item) async {
    await widget.repo.softDeleteLaporan(item);
    await widget.onDataChanged();
    if (!mounted) return;
    SnackbarHelper.showUndo(
      context,
      message: 'Laporan "${item.judul}" dihapus.',
      onUndo: () async {
        await widget.repo.restoreLaporan(item);
        await widget.onDataChanged();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.toLowerCase();
    final filtered = widget.laporan.where((l) {
      final cocokKategori =
          _filterKategori == null || l.kategori == _filterKategori;
      final cocokCari =
          l.judul.toLowerCase().contains(q) || l.isi.toLowerCase().contains(q);
      return cocokKategori && cocokCari;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text('Laporan (${widget.pendingCount} pending)'),
        actions: [
          IconButton(
            tooltip: 'Sinkronkan',
            onPressed: widget.isSyncing ? null : widget.onSyncPressed,
            icon: const Icon(Icons.sync),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Lapor'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: SearchBar(
              hintText: 'Cari lokasi atau deskripsi...',
              leading: const Icon(Icons.search),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('Semua'),
                  selected: _filterKategori == null,
                  onSelected: (_) => setState(() => _filterKategori = null),
                ),
                for (final k in kategoriList)
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: FilterChip(
                      label: Text(k),
                      selected: _filterKategori == k,
                      onSelected: (_) => setState(() => _filterKategori = k),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const Center(child: Text('Tidak ada laporan ditemukan.'))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final l = filtered[i];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: warnaTingkat(l.tingkat),
                            child: Icon(
                              ikonKategori(l.kategori),
                              color: Colors.white,
                            ),
                          ),
                          title: Text(
                            l.judul,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            '${l.kategori} • ${l.tingkat} • ${l.tanggal}\n${l.isi}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          isThreeLine: true,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () => _openForm(editItem: l),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () => _deleteWithUndo(l),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
