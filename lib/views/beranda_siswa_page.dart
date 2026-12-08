
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'riwayat_siswa_page.dart';
import 'profil_siswa_page.dart';
import 'ajukan_izin_page.dart';
import 'bantuan_page.dart';

class BerandaSiswaPage extends StatefulWidget {
  const BerandaSiswaPage({super.key});

  @override
  State<BerandaSiswaPage> createState() => _BerandaSiswaPageState();
}

class _BerandaSiswaPageState extends State<BerandaSiswaPage> {
  int _currentNavIndex = 0;

  late final List<Widget> _pages;

  // Fungsi untuk berpindah tab
  void _pindahTab(int index) {
    setState(() {
      _currentNavIndex = index;
    });
  }

  @override
  void initState() {
    super.initState();

    _pages = [
      _BerandaContent(
        onBukaRiwayat: () => _pindahTab(1),
      ),

      RiwayatSiswaPage(
        onKembali: () => _pindahTab(0),
      ),

      ProfilSiswaPage(
        onBack: () => _pindahTab(0),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9),

      body: IndexedStack(
        index: _currentNavIndex,
        children: _pages,
      ),

      // Navigasi bagian bawah
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(
              color: Colors.grey.shade200,
            ),
          ),
        ),

        child: BottomNavigationBar(
          currentIndex: _currentNavIndex,
          onTap: _pindahTab,
          selectedItemColor: const Color(0xFF1E6FFF),
          unselectedItemColor: Colors.grey,
          backgroundColor: Colors.white,
          elevation: 0,
          type: BottomNavigationBarType.fixed,

          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home),
              label: 'Beranda',
            ),

            BottomNavigationBarItem(
              icon: Icon(Icons.access_time_outlined),
              activeIcon: Icon(Icons.access_time_filled),
              label: 'Riwayat',
            ),

            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================================
// HALAMAN UTAMA BERANDA SISWA
// =====================================================

class _BerandaContent extends StatefulWidget {
  final VoidCallback onBukaRiwayat;

  const _BerandaContent({
    required this.onBukaRiwayat,
  });

  @override
  State<_BerandaContent> createState() => _BerandaContentState();
}

class _BerandaContentState extends State<_BerandaContent> {

  // =====================================================
  // FUNGSI ABSENSI SELFIE
  // =====================================================

  Future<void> _ambilAbsenSelfie() async {
    try {
      final ImagePicker picker = ImagePicker();

      final XFile? image = await picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        maxWidth: 800,
        imageQuality: 85,
      );

      if (image == null) return;
      if (!mounted) return;

      // Menampilkan loading
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        },
      );

      try {
        final String userId =
            FirebaseAuth.instance.currentUser?.uid ?? 'unknown_user';

        final DateTime sekarang = DateTime.now();

        final String tanggalHariIni =
        sekarang.toIso8601String().substring(0, 10);

        // Lokasi penyimpanan foto
        final Reference storageRef = FirebaseStorage.instance
            .ref()
            .child('absensi_selfie')
            .child(tanggalHariIni)
            .child('$userId.jpg');

        // Upload foto untuk Web dan Android
        if (kIsWeb) {
          final Uint8List bytes = await image.readAsBytes();

          await storageRef.putData(
            bytes,
            SettableMetadata(
              contentType: 'image/jpeg',
            ),
          );
        } else {
          await storageRef.putFile(
            File(image.path),
          );
        }

        // Mengambil URL foto
        final String downloadUrl =
        await storageRef.getDownloadURL();

        // Menyimpan data absensi ke Firestore
        await FirebaseFirestore.instance
            .collection('absensi')
            .add({
          'uid': userId,
          'tanggal': tanggalHariIni,
          'waktu': sekarang.toString().substring(11, 16),
          'foto_url': downloadUrl,
          'status': 'Menunggu Verifikasi',
        });

        if (!mounted) return;

        // Menutup loading
        Navigator.of(context).pop();

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Absensi selfie berhasil dikirim! Menunggu verifikasi guru.',
            ),
            backgroundColor: Colors.green,
          ),
        );

      } catch (e) {
        if (!mounted) return;

        Navigator.of(context).pop();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengunggah absensi: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }

    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengambil foto: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // =====================================================
  // NAVIGASI IZIN DAN BANTUAN
  // =====================================================

  void _bukaAjukanIzin() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const AjukanIzinSakitPage(),
      ),
    );
  }

  void _bukaBantuan() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const BantuanPage(),
      ),
    );
  }

  // =====================================================
  // TAMPILAN BERANDA
  // =====================================================

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 16,
        ),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // 1. HEADER
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Selamat pagi,',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.black54,
                      ),
                    ),

                    SizedBox(height: 2),

                    Text(
                      'Kak Kia',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                  ],
                ),

                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: Color(0xFF1E6FFF),
                    shape: BoxShape.circle,
                  ),

                  child: const Center(
                    child: Text(
                      'NS',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // 2. KARTU PRESENSI
            Container(
              padding: const EdgeInsets.all(20),

              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),

                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),

              child: Column(
                children: [

                  Row(
                    mainAxisAlignment:
                    MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Senin, 12 Oktober 2026',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.black54,
                        ),
                      ),

                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),

                        decoration: BoxDecoration(
                          color: const Color(0xFFEBF3FF),
                          borderRadius: BorderRadius.circular(20),
                        ),

                        child: const Row(
                          children: [
                            Icon(
                              Icons.access_time,
                              size: 14,
                              color: Color(0xFF1E6FFF),
                            ),

                            SizedBox(width: 4),

                            Text(
                              'Belum absen',
                              style: TextStyle(
                                fontSize: 12,
                                color: Color(0xFF1E6FFF),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  const Row(
                    crossAxisAlignment:
                    CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '06.52',
                        style: TextStyle(
                          fontSize: 40,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),

                      SizedBox(width: 6),

                      Text(
                        'WITA',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),

                      Spacer(),

                      Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.end,
                        children: [
                          Text(
                            'Jendela absen',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.black45,
                            ),
                          ),

                          Text(
                            '06.30 - 07.15',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Tersisa 23 menit sebelum absen ditutup',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFFD97706),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // TOMBOL ABSEN
                  SizedBox(
                    width: double.infinity,
                    height: 50,

                    child: ElevatedButton.icon(
                      onPressed: _ambilAbsenSelfie,

                      icon: const Icon(
                        Icons.camera_alt_outlined,
                        color: Colors.white,
                        size: 20,
                      ),

                      label: const Text(
                        'Absen Sekarang',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                        const Color(0xFF1E6FFF),

                        shape: RoundedRectangleBorder(
                          borderRadius:
                          BorderRadius.circular(14),
                        ),

                        elevation: 0,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // 3. MENU PINTAS
            Row(
              children: [
                _buildQuickMenuCard(
                  Icons.access_time_outlined,
                  'Riwayat',
                  widget.onBukaRiwayat,
                ),

                const SizedBox(width: 12),

                _buildQuickMenuCard(
                  Icons.article_outlined,
                  'Izin / Sakit',
                  _bukaAjukanIzin,
                ),

                const SizedBox(width: 12),

                _buildQuickMenuCard(
                  Icons.help_outline,
                  'Bantuan',
                  _bukaBantuan,
                ),
              ],
            ),

            const SizedBox(height: 24),

            // 4. RINGKASAN
            const Text(
              'Ringkasan Oktober',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                _buildSummaryItem(
                  '18',
                  'Hadir',
                  Colors.green.shade700,
                  Icons.check,
                ),

                const SizedBox(width: 10),

                _buildSummaryItem(
                  '2',
                  'Terlambat',
                  Colors.amber.shade800,
                  Icons.access_time,
                ),

                const SizedBox(width: 10),

                _buildSummaryItem(
                  '0',
                  'Alpa',
                  Colors.red.shade700,
                  Icons.close,
                ),
              ],
            ),

            const SizedBox(height: 24),

            // 5. AKTIVITAS TERAKHIR
            Row(
              mainAxisAlignment:
              MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Aktivitas Terakhir',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),

                TextButton(
                  onPressed: widget.onBukaRiwayat,

                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                  ),

                  child: const Text(
                    'Lihat semua',
                    style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF1E6FFF),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            _buildActivityItem(
              dateText: 'Jumat, 9 Okt',
              timeText: '06.48',
              statusLabel: 'Hadir',
              statusBgColor: const Color(0xFFE6F4EA),
              statusTextColor: Colors.green.shade800,
              icon: Icons.check,
            ),

            const SizedBox(height: 10),

            _buildActivityItem(
              dateText: 'Kamis, 8 Okt',
              timeText: '07.21',
              statusLabel: 'Terlambat',
              statusBgColor: const Color(0xFFFEF3C7),
              statusTextColor: Colors.amber.shade900,
              icon: Icons.access_time,
            ),

            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  // =====================================================
  // WIDGET MENU PINTAS
  // =====================================================

  Widget _buildQuickMenuCard(
      IconData icon,
      String label,
      VoidCallback onTap,
      ) {
    return Expanded(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),

          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),

        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),

          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,

            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: 16,
              ),

              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),

                    decoration: const BoxDecoration(
                      color: Color(0xFFEBF3FF),
                      shape: BoxShape.circle,
                    ),

                    child: Icon(
                      icon,
                      color: const Color(0xFF1E6FFF),
                      size: 20,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // =====================================================
  // WIDGET RINGKASAN
  // =====================================================

  Widget _buildSummaryItem(
      String count,
      String label,
      Color color,
      IconData icon,
      ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: 14,
          horizontal: 12,
        ),

        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              count,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),

            const SizedBox(height: 4),

            Row(
              children: [
                Icon(
                  icon,
                  size: 12,
                  color: color,
                ),

                const SizedBox(width: 4),

                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================
  // WIDGET AKTIVITAS TERAKHIR
  // =====================================================

  Widget _buildActivityItem({
    required String dateText,
    required String timeText,
    required String statusLabel,
    required Color statusBgColor,
    required Color statusTextColor,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),

      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,

            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(10),
            ),

            child: const Icon(
              Icons.person,
              color: Colors.grey,
            ),
          ),

          const SizedBox(width: 12),

          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                dateText,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),

              const SizedBox(height: 2),

              Text(
                timeText,
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.black45,
                ),
              ),
            ],
          ),

          const Spacer(),

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 6,
            ),

            decoration: BoxDecoration(
              color: statusBgColor,
              borderRadius: BorderRadius.circular(20),
            ),

            child: Row(
              children: [
                Icon(
                  icon,
                  size: 12,
                  color: statusTextColor,
                ),

                const SizedBox(width: 4),

                Text(
                  statusLabel,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: statusTextColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
