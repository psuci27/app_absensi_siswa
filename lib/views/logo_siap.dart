import 'package:flutter/material.dart';

/// Logo SiAP + nama sekolah untuk bagian atas sidebar.
/// Gambar: asset/img/logo.png (harus terdaftar di pubspec.yaml).
class LogoSiap extends StatelessWidget {
  final double tinggi;
  const LogoSiap({super.key, this.tinggi = 30});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Image.asset(
        'asset/img/logo.png',
        height: tinggi,
        fit: BoxFit.contain,
        alignment: Alignment.centerLeft,
        // Jika gambar gagal dimuat, tampilkan tulisan biasa.
        errorBuilder: (_, __, ___) => const Text('SiAP',
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF1D5FD8))),
      ),
      const SizedBox(height: 4),
      const Text('SMK Negeri 1 Talaud',
          style: TextStyle(fontSize: 9, color: Color(0xFF6B7385))),
    ],
  );
}