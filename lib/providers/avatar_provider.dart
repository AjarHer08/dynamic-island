import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import '../services/reply_bridge.dart';

/// Foto profil kontak (pengirim pesan / penelepon) untuk avatar di island.
///
/// Sumber, berurutan:
///  1. File gambar yang dilampirkan notifikasi desktop (ikon notifikasi).
///  2. Ekstensi WA Bridge: foto profil dibaca dari daftar chat WhatsApp Web.
/// Bila keduanya tidak ada, avatar tetap berupa huruf awal nama.
class AvatarProvider extends ChangeNotifier {
  static const _maxEntries = 60;
  static const _maxIconBytes = 2 * 1024 * 1024;

  final Map<String, ImageProvider> _img = {};
  final Set<String> _busy = {};

  static String _key(String name) => name.trim().toLowerCase();

  /// Foto untuk [name], atau null bila belum ada.
  ImageProvider? of(String name) => _img[_key(name)];

  /// Cari foto [name] di latar belakang. [iconPath] = ikon dari notifikasi
  /// desktop (boleh kosong). Aman dipanggil berulang untuk nama yang sama.
  Future<void> lookup(String name, {String iconPath = ''}) async {
    final k = _key(name);
    if (k.isEmpty || _img.containsKey(k) || !_busy.add(k)) return;
    try {
      Uint8List? bytes = await _readIcon(iconPath);
      bytes ??= await ReplyBridge.fetchAvatar(name.trim());
      if (bytes != null && bytes.isNotEmpty) {
        if (_img.length >= _maxEntries) _img.remove(_img.keys.first);
        _img[k] = MemoryImage(bytes);
        notifyListeners();
      }
    } catch (_) {
      // Tanpa foto: avatar huruf tetap dipakai.
    } finally {
      _busy.remove(k);
    }
  }

  /// Baca ikon notifikasi bila berupa file gambar milik pengirim. Ikon aplikasi
  /// bawaan sistem (/usr, /opt) dilewati karena itu logo aplikasi, bukan foto.
  static Future<Uint8List?> _readIcon(String raw) async {
    var p = raw.trim();
    if (p.isEmpty) return null;
    if (p.startsWith('file://')) p = Uri.decodeFull(p.substring(7));
    if (!p.startsWith('/')) return null; // nama ikon tema, bukan file
    if (p.startsWith('/usr/') || p.startsWith('/opt/')) return null;
    try {
      final f = File(p);
      if (!await f.exists()) return null;
      final len = await f.length();
      if (len < 64 || len > _maxIconBytes) return null;
      final b = await f.readAsBytes();
      return _looksLikeImage(b) ? b : null;
    } catch (_) {
      return null;
    }
  }

  static bool _looksLikeImage(Uint8List b) {
    if (b.length < 12) return false;
    final png = b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47;
    final jpg = b[0] == 0xFF && b[1] == 0xD8;
    final gif = b[0] == 0x47 && b[1] == 0x49 && b[2] == 0x46;
    final webp = b[0] == 0x52 && b[1] == 0x49 && b[2] == 0x46 && b[3] == 0x46 &&
        b[8] == 0x57 && b[9] == 0x45 && b[10] == 0x42 && b[11] == 0x50;
    return png || jpg || gif || webp;
  }
}
