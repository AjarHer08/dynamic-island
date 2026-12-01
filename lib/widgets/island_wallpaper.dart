import 'dart:io';

import 'package:flutter/material.dart';

/// Wallpaper kustom di belakang isi island: gambar memenuhi island
/// (BoxFit.cover) lalu digelapkan sebesar [dim] supaya teks tetap terbaca.
///
/// Gambar didekode kecil (cacheWidth) agar hemat RAM di laptop 4 GB.
class IslandWallpaper extends StatelessWidget {
  const IslandWallpaper(
      {super.key, required this.path, required this.dim, this.opacity = 1});

  final String path;

  /// 0 = gambar apa adanya, 1 = hitam penuh.
  final double dim;

  /// Kepekatan keseluruhan (pengaturan Transparansi): 1 = pekat.
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Stack(fit: StackFit.expand, children: [
      Image.file(
        File(path),
        fit: BoxFit.cover,
        cacheWidth: 900,
        gaplessPlayback: true,
        filterQuality: FilterQuality.low,
        opacity: AlwaysStoppedAnimation<double>(opacity.clamp(0.0, 1.0)),
        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
      ),
      ColoredBox(
          color: Colors.black
              .withValues(alpha: (dim * opacity).clamp(0.0, 1.0))),
    ]);
  }
}
