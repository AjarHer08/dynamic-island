import 'dart:io';

/// Hasil dialog pilih gambar.
class PickResult {
  const PickResult({this.path, this.unavailable = false});

  /// Path gambar yang dipilih (null = dibatalkan atau dialog tidak ada).
  final String? path;

  /// Tidak ada program dialog file di sistem (zenity/kdialog di Linux).
  final bool unavailable;
}

/// Wallpaper kustom island: dialog pilih gambar + penyimpanan salinan.
///
/// Dialog memakai program bawaan sistem (zenity/kdialog di Linux, PowerShell
/// di Windows) supaya tidak perlu plugin tambahan. Gambar yang dipilih disalin
/// ke folder konfigurasi island, jadi tetap tampil walau file aslinya dihapus.
class WallpaperService {
  static const _exts = {'png', 'jpg', 'jpeg', 'webp', 'gif', 'bmp'};
  static const _maxBytes = 25 * 1024 * 1024; // 25 MB

  static Directory _dir() {
    final env = Platform.environment;
    if (Platform.isWindows) {
      final base = env['APPDATA'] ?? env['USERPROFILE'] ?? '.';
      return Directory('$base\\DynamicIsland');
    }
    final base = env['XDG_CONFIG_HOME'] ?? '${env['HOME'] ?? '.'}/.config';
    return Directory('$base/dynamic_island');
  }

  static Future<PickResult> pickImage() async {
    try {
      if (Platform.isWindows) return await _pickWindows();
      if (Platform.isLinux) return await _pickLinux();
    } catch (_) {}
    return const PickResult(unavailable: true);
  }

  static Future<PickResult> _pickLinux() async {
    try {
      final r = await Process.run('zenity', [
        '--file-selection',
        '--title=Wallpaper Dynamic Island',
        '--file-filter=Gambar | *.png *.jpg *.jpeg *.webp *.gif *.bmp *.PNG *.JPG *.JPEG',
      ]);
      if (r.exitCode == 0) {
        final p = r.stdout.toString().trim();
        return PickResult(path: p.isEmpty ? null : p);
      }
      return const PickResult(); // dibatalkan
    } on ProcessException {
      // zenity tidak ada: coba kdialog
    }
    try {
      final r = await Process.run('kdialog', [
        '--getopenfilename',
        Platform.environment['HOME'] ?? '/',
        '*.png *.jpg *.jpeg *.webp *.gif *.bmp|Gambar',
      ]);
      if (r.exitCode == 0) {
        final p = r.stdout.toString().trim();
        return PickResult(path: p.isEmpty ? null : p);
      }
      return const PickResult();
    } on ProcessException {
      return const PickResult(unavailable: true);
    }
  }

  static Future<PickResult> _pickWindows() async {
    // Form TopMost sebagai pemilik dialog: island selalu di atas, tanpa ini
    // dialog bisa muncul di belakangnya.
    const script = r'''
Add-Type -AssemblyName System.Windows.Forms
$f = New-Object System.Windows.Forms.Form
$f.TopMost = $true
$d = New-Object System.Windows.Forms.OpenFileDialog
$d.Filter = 'Gambar|*.png;*.jpg;*.jpeg;*.webp;*.gif;*.bmp'
$d.Title = 'Wallpaper Dynamic Island'
if ($d.ShowDialog($f) -eq [System.Windows.Forms.DialogResult]::OK) { [Console]::Out.Write($d.FileName) }
''';
    try {
      final r = await Process.run(
          'powershell', ['-NoProfile', '-STA', '-Command', script]);
      final p = r.stdout.toString().trim();
      return PickResult(path: p.isEmpty ? null : p);
    } on ProcessException {
      return const PickResult(unavailable: true);
    }
  }

  /// Salin [src] ke folder konfigurasi. Mengembalikan path salinan, atau null
  /// bila bukan gambar yang didukung / terlalu besar.
  static Future<String?> importImage(String src) async {
    final f = File(src);
    if (!await f.exists()) return null;
    final dot = src.lastIndexOf('.');
    final ext = dot < 0 ? '' : src.substring(dot + 1).toLowerCase();
    if (!_exts.contains(ext)) return null;
    if (await f.length() > _maxBytes) return null;

    final dir = _dir();
    await dir.create(recursive: true);
    await clear(); // buang wallpaper lama
    // Nama baru tiap kali: cache gambar Flutter tidak menampilkan yang lama.
    final dest = File(
        '${dir.path}${Platform.pathSeparator}wallpaper_${DateTime.now().millisecondsSinceEpoch}.$ext');
    await f.copy(dest.path);
    return dest.path;
  }

  /// Hapus semua salinan wallpaper di folder konfigurasi.
  static Future<void> clear() async {
    try {
      final dir = _dir();
      if (!await dir.exists()) return;
      await for (final e in dir.list()) {
        final name = e.path.split(Platform.pathSeparator).last;
        if (e is File && name.startsWith('wallpaper_')) {
          try {
            await e.delete();
          } catch (_) {}
        }
      }
    } catch (_) {}
  }
}
