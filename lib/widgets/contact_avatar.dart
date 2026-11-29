import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/avatar_provider.dart';

/// Avatar kontak: foto profil bila ada, jika tidak huruf awal nama.
class ContactAvatar extends StatelessWidget {
  const ContactAvatar({
    super.key,
    required this.name,
    required this.radius,
    required this.color,
    this.fontSize = 16,
  });

  final String name;
  final double radius;
  final Color color;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final img =
        context.select<AvatarProvider, ImageProvider?>((p) => p.of(name));
    final initial = name.trim().isEmpty
        ? '?'
        : String.fromCharCode(name.trim().runes.first).toUpperCase();
    return CircleAvatar(
      radius: radius,
      backgroundColor: color,
      // Foto digambar di atas huruf; bila gagal dimuat, huruf tetap terlihat.
      foregroundImage: img,
      onForegroundImageError: img == null ? null : (_, __) {},
      child: Text(initial,
          style: TextStyle(
              color: Colors.white,
              fontSize: fontSize,
              fontWeight: FontWeight.w600)),
    );
  }
}
