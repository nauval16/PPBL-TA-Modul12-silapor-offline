import 'package:flutter/material.dart';

const kategoriList = ['Jalan', 'PJU', 'Drainase'];
const tingkatList = ['Ringan', 'Sedang', 'Berat'];

IconData ikonKategori(String kategori) {
  switch (kategori) {
    case 'PJU':
      return Icons.light_outlined;
    case 'Drainase':
      return Icons.water_outlined;
    default:
      return Icons.add_road;
  }
}

Color warnaTingkat(String tingkat) {
  switch (tingkat) {
    case 'Berat':
      return Colors.red;
    case 'Sedang':
      return Colors.orange;
    default:
      return Colors.green;
  }
}

class LaporanItem {
  final String userId;
  final String id;
  final String judul; // nama lokasi / masalah
  final String kategori; // Jalan, PJU, Drainase
  final String tingkat; // Ringan, Sedang, Berat
  final String isi; // deskripsi kerusakan
  final String tanggal; // format YYYY-MM-DD
  final bool deleted;
  final bool dirty;
  final int revision;

  const LaporanItem({
    required this.userId,
    required this.id,
    required this.judul,
    required this.kategori,
    required this.tingkat,
    required this.isi,
    required this.tanggal,
    this.deleted = false,
    this.dirty = false,
    this.revision = 1,
  });

  factory LaporanItem.fromSqlite(Map<String, Object?> map) => LaporanItem(
    userId: map['user_id'] as String,
    id: map['id'] as String,
    judul: map['judul'] as String,
    kategori: map['kategori'] as String,
    tingkat: map['tingkat'] as String,
    isi: map['isi'] as String,
    tanggal: map['tanggal'] as String,
    deleted: (map['deleted'] as int) == 1,
    dirty: (map['dirty'] as int) == 1,
    revision: map['revision'] as int,
  );

  Map<String, Object?> toSqlite() => {
    'user_id': userId,
    'id': id,
    'judul': judul,
    'kategori': kategori,
    'tingkat': tingkat,
    'isi': isi,
    'tanggal': tanggal,
    'deleted': deleted ? 1 : 0,
    'dirty': dirty ? 1 : 0,
    'revision': revision,
  };

  Map<String, dynamic> toSupabase() => {
    'user_id': userId,
    'id': id,
    'judul': judul,
    'kategori': kategori,
    'tingkat': tingkat,
    'isi': isi,
    'tanggal': tanggal,
    'deleted': deleted,
  };
}
