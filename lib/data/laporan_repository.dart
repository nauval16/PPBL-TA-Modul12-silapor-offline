import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'laporan_model.dart';

class LaporanRepository {
  final SupabaseClient _supabase;
  final _uuid = const Uuid();
  Database? _db;

  LaporanRepository(this._supabase);

  Future<void> initDatabase() async {
    final dbPath = p.join(await getDatabasesPath(), 'silapor_offline.db');
    _db = await openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE laporan_lokal (
            user_id TEXT NOT NULL,
            id TEXT NOT NULL,
            judul TEXT NOT NULL,
            kategori TEXT NOT NULL,
            tingkat TEXT NOT NULL,
            isi TEXT NOT NULL,
            tanggal TEXT NOT NULL,
            deleted INTEGER NOT NULL DEFAULT 0,
            dirty INTEGER NOT NULL DEFAULT 1,
            revision INTEGER NOT NULL DEFAULT 1,
            PRIMARY KEY (user_id, id)
          )
        ''');
      },
    );
  }

  Database get _database => _db!;

  // READ: laporan aktif milik akun yang login
  Future<List<LaporanItem>> getLocalLaporan(String userId) async {
    final rows = await _database.query(
      'laporan_lokal',
      where: 'user_id = ? AND deleted = 0',
      whereArgs: [userId],
      orderBy: 'tanggal DESC, revision DESC',
    );
    return rows.map(LaporanItem.fromSqlite).toList();
  }

  // Jumlah perubahan yang belum terkirim ke Supabase
  Future<int> countPending(String userId) async {
    final res = await _database.rawQuery(
      'SELECT COUNT(*) AS cnt FROM laporan_lokal WHERE user_id = ? AND dirty = 1',
      [userId],
    );
    return Sqflite.firstIntValue(res) ?? 0;
  }

  // CREATE: simpan ke SQLite dulu dengan dirty = 1
  Future<void> createLaporan({
    required String userId,
    required String judul,
    required String kategori,
    required String tingkat,
    required String isi,
    required String tanggal,
  }) async {
    final item = LaporanItem(
      userId: userId,
      id: _uuid.v4(),
      judul: judul.trim(),
      kategori: kategori,
      tingkat: tingkat,
      isi: isi.trim(),
      tanggal: tanggal,
      dirty: true,
    );
    await _database.insert('laporan_lokal', item.toSqlite());
  }

  // UPDATE: tandai dirty dan naikkan revision
  Future<void> updateLaporan(
    LaporanItem existing, {
    required String judul,
    required String kategori,
    required String tingkat,
    required String isi,
    required String tanggal,
  }) async {
    await _database.update(
      'laporan_lokal',
      {
        'judul': judul.trim(),
        'kategori': kategori,
        'tingkat': tingkat,
        'isi': isi.trim(),
        'tanggal': tanggal,
        'dirty': 1,
        'revision': existing.revision + 1,
      },
      where: 'user_id = ? AND id = ?',
      whereArgs: [existing.userId, existing.id],
    );
  }

  // DELETE: soft delete (deleted = 1) agar bisa di-UNDO dan ikut tersinkron
  Future<void> softDeleteLaporan(LaporanItem item) async {
    await _database.update(
      'laporan_lokal',
      {'deleted': 1, 'dirty': 1, 'revision': item.revision + 1},
      where: 'user_id = ? AND id = ?',
      whereArgs: [item.userId, item.id],
    );
  }

  Future<void> restoreLaporan(LaporanItem item) async {
    await _database.update(
      'laporan_lokal',
      {'deleted': 0, 'dirty': 1, 'revision': item.revision + 2},
      where: 'user_id = ? AND id = ?',
      whereArgs: [item.userId, item.id],
    );
  }

  // SYNC: unggah data dirty, lalu unduh data cloud
  Future<void> sync(String userId) async {
    final dirtyRows = await _database.query(
      'laporan_lokal',
      where: 'user_id = ? AND dirty = 1',
      whereArgs: [userId],
    );
    for (final row in dirtyRows) {
      final item = LaporanItem.fromSqlite(row);
      await _supabase
          .from('laporan_fasilitas')
          .upsert(item.toSupabase(), onConflict: 'user_id,id');
      // dirty dibersihkan hanya jika tidak ada edit baru selama upload
      await _database.update(
        'laporan_lokal',
        {'dirty': 0},
        where: 'user_id = ? AND id = ? AND revision = ?',
        whereArgs: [userId, item.id, item.revision],
      );
    }

    final remote = await _supabase
        .from('laporan_fasilitas')
        .select('user_id, id, judul, kategori, tingkat, isi, tanggal, deleted')
        .eq('user_id', userId);
    await _database.transaction((txn) async {
      for (final r in remote) {
        final existing = await txn.query(
          'laporan_lokal',
          columns: ['dirty'],
          where: 'user_id = ? AND id = ?',
          whereArgs: [userId, r['id']],
        );
        if (existing.isNotEmpty && (existing.first['dirty'] as int) == 1) {
          continue; // jangan timpa perubahan lokal yang belum terkirim
        }
        await txn.insert('laporan_lokal', {
          'user_id': r['user_id'],
          'id': r['id'],
          'judul': r['judul'],
          'kategori': r['kategori'],
          'tingkat': r['tingkat'],
          'isi': r['isi'],
          'tanggal': r['tanggal'],
          'deleted': (r['deleted'] as bool) ? 1 : 0,
          'dirty': 0,
          'revision': 1,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }
}
