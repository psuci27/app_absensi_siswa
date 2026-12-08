import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'login_page.dart';
import 'hasil_absen_guru_page.dart';
import 'rekap_guru_page.dart';
import 'profil_guru_page.dart';
import 'verifikasi_foto_page.dart';
import 'pengajuan_guru_page.dart';
import 'daftar_siswa_page.dart';
import 'notifikasi_guru_page.dart';

class BerandaGuruPage extends StatefulWidget {
  const BerandaGuruPage({super.key});

  @override
  State<BerandaGuruPage> createState() => _BerandaGuruPageState();
}

class _BerandaGuruPageState extends State<BerandaGuruPage> {
  int _currentIndex = 0;

  Future<void> _logout() async {
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Konfirmasi Keluar'),
        content: const Text('Apakah Anda yakin ingin keluar dan kembali ke halaman login?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Keluar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await FirebaseAuth.instance.signOut();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const LoginPage()),
            (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    bool isDesktop = screenWidth > 768;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      body: SafeArea(
        child: Column(
          children: [
            // Header hanya tampil di tab Beranda
            if (_currentIndex == 0) _buildHeader(isDesktop),

            // Isi halaman sesuai tab yang dipilih
            Expanded(child: _buildBody(isDesktop)),

            // Bottom Navigation Bar
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Colors.grey.shade200)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildNavItem(Icons.home_rounded, 'Beranda', 0),
                  _buildNavItem(Icons.assignment_outlined, 'Hasil Absen', 1),
                  _buildNavItem(Icons.bar_chart_rounded, 'Rekap', 2),
                  _buildNavItem(Icons.person_outline_rounded, 'Profil', 3),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- Pemilih isi halaman per tab ----------
  Widget _buildBody(bool isDesktop) {
    switch (_currentIndex) {
      case 1:
      // Tombol panah kiri di Hasil Absen kembali ke Beranda
        return HasilAbsenGuruPage(
          onBack: () => setState(() => _currentIndex = 0),
        );
      case 2:
      // Rekap: panah kiri kembali ke Beranda,
      // "Lihat Daftar Siswa Hari Itu" membuka tab Hasil Absen
        return RekapGuruPage(
          onBack: () => setState(() => _currentIndex = 0),
          onLihatDaftarSiswa: (tanggal) => setState(() => _currentIndex = 1),
        );
      case 3:
      // Profil guru: panah kiri (<) kembali ke Beranda,
      // tombol Keluar di dalam halaman profil tetap untuk logout
        return ProfilGuruPage(
          onBack: () => setState(() => _currentIndex = 0),
        );
      default:
        return _buildBeranda(isDesktop);
    }
  }

  // ---------- Nama guru dari Firestore (users/{uid}, field 'nama') ----------
  Widget _buildNamaGuru() {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'tidak_ada';
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('users').doc(uid).snapshots(),
      builder: (context, snapshot) {
        final nama = snapshot.data?.data()?['nama']?.toString();
        return ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 220),
          child: Text(
            (nama == null || nama.isEmpty) ? 'Bapak/Ibu Guru' : nama,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
        );
      },
    );
  }

  // ---------- Header atas (khusus Beranda) ----------
  Widget _buildHeader(bool isDesktop) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 48.0 : 20.0,
        vertical: 16.0,
      ),
      color: Colors.white,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              // Logo SiAP (menggantikan ikon kamera)
              Image.asset(
                'asset/img/logo.png',
                height: 34,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.camera_alt_rounded, color: Colors.blue.shade600, size: 24),
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Selamat pagi,',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                  _buildNamaGuru(),
                ],
              ),
            ],
          ),

          // Aksi Kanan: Dropdown Kelas, Notifikasi & Tombol Logout
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: const [
                    Icon(Icons.people_outline, size: 16, color: Colors.blue),
                    SizedBox(width: 6),
                    Text('Kelas X-1', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
                    Icon(Icons.keyboard_arrow_down, size: 16, color: Colors.grey),
                  ],
                ),
              ),
              const SizedBox(width: 12),

              // Lonceng notifikasi (lencana real-time, membuka halaman Notifikasi)
              const NotifikasiLonceng(),
              const SizedBox(width: 8),

              // Tombol Logout Utama
              InkWell(
                onTap: _logout,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.logout_rounded, color: Colors.red.shade700, size: 18),
                      if (isDesktop) ...[
                        const SizedBox(width: 6),
                        Text(
                          'Keluar',
                          style: TextStyle(
                            color: Colors.red.shade700,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------- Isi tab Beranda ----------
  Widget _buildBeranda(bool isDesktop) {
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 48.0 : 16.0,
        vertical: 20.0,
      ),
      child: Center(
        child: Container(
          constraints: BoxConstraints(maxWidth: isDesktop ? 1000 : 500),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Kartu Ringkasan Absensi Berlangsung (StreamBuilder Firestore)
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('absensi').snapshots(),
                builder: (context, snapshot) {
                  int totalAbsen = 0;
                  if (snapshot.hasData) {
                    totalAbsen = snapshot.data!.docs.length;
                  }
                  double progress = totalAbsen / 30;
                  if (progress > 1.0) progress = 1.0;

                  return Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.03),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Hari Ini • Live Data',
                              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.blue.shade50,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                'Absen berlangsung',
                                style: TextStyle(fontSize: 12, color: Colors.blue.shade700, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              '$totalAbsen',
                              style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.black87),
                            ),
                            Text(
                              '/30 sudah absen',
                              style: TextStyle(fontSize: 15, color: Colors.grey.shade600),
                            ),
                            const Spacer(),
                            const Text(
                              'Sinkronisasi Live',
                              style: TextStyle(fontSize: 13, color: Colors.grey, fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: progress,
                            backgroundColor: Colors.grey.shade200,
                            valueColor: const AlwaysStoppedAnimation<Color>(Colors.green),
                            minHeight: 8,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _buildStatusItem('$totalAbsen', 'Hadir', Colors.green),
                            _buildStatusItem('0', 'Terlambat', Colors.amber.shade700),
                            _buildStatusItem('0', 'Izin', Colors.blue),
                            _buildStatusItem('${30 - totalAbsen > 0 ? 30 - totalAbsen : 0}', 'Belum absen', Colors.grey),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 24),

              // Layout Grid/Row untuk Desktop
              isDesktop
                  ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _buildActionSection()),
                  const SizedBox(width: 24),
                  Expanded(child: _buildRecentSection()),
                ],
              )
                  : Column(
                children: [
                  _buildActionSection(),
                  const SizedBox(height: 24),
                  _buildRecentSection(),
                ],
              ),
              const SizedBox(height: 24),

              // Menu Pintasan (Shortcut Buttons)
              Row(
                children: [
                  Expanded(
                    child: _buildShortcutButton(
                      Icons.people_outline,
                      'Daftar Siswa',
                      Colors.blue,
                          () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const DaftarSiswaPage()),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildShortcutButton(
                      Icons.verified_outlined,
                      'Verifikasi Foto',
                      Colors.blue,
                          () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const VerifikasiFotoPage()),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- Perlu Tindakan (tanpa "Koreksi dari siswa") ----------
  Widget _buildActionSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: const [
            Text(
              'Perlu Tindakan',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
            ),
            Text('Item Baru', style: TextStyle(fontSize: 13, color: Colors.grey)),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 6, offset: const Offset(0, 2)),
            ],
          ),
          child: Column(
            children: [
              _buildActionTileLive(
                icon: Icons.hourglass_bottom,
                title: 'Foto verifikasi absensi',
                koleksi: 'absensi',
                statusMenunggu: 'Menunggu Verifikasi',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const VerifikasiFotoPage()),
                ),
              ),
              const Divider(height: 1),
              _buildActionTileLive(
                icon: Icons.assignment_outlined,
                title: 'Pengajuan izin / sakit',
                koleksi: 'izin',
                statusMenunggu: 'Menunggu',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const IzinSakitGuruPage()),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRecentSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Absen Terbaru (Live)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
            ),
            TextButton(
              // "Lihat semua" membuka tab Hasil Absen
              onPressed: () => setState(() => _currentIndex = 1),
              child: const Text('Lihat semua', style: TextStyle(fontSize: 13)),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 6, offset: const Offset(0, 2)),
            ],
          ),
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('absensi').orderBy('waktu', descending: true).limit(5).snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.all(20.0),
                  child: Center(child: CircularProgressIndicator()),
                );
              }

              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(20.0),
                  child: Center(child: Text('Belum ada siswa yang absen hari ini.', style: TextStyle(color: Colors.grey, fontSize: 13))),
                );
              }

              final docs = snapshot.data!.docs;

              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: docs.length,
                separatorBuilder: (context, index) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final data = docs[index].data() as Map<String, dynamic>;
                  final waktu = data['waktu'] ?? '-';
                  final status = data['status'] ?? 'Menunggu Verifikasi';
                  final fotoUrl = data['foto_url'];

                  return ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFFE2E8F0),
                      child: Icon(Icons.person, color: Colors.grey),
                    ),
                    title: const Text('Siswa SMKN 1 Talaud', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                    subtitle: Text('Pukul: $waktu WITA', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                    trailing: InkWell(
                      onTap: fotoUrl != null
                          ? () {
                        showDialog(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Verifikasi Foto Selfie'),
                            content: Image.network(fotoUrl),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('Tutup'),
                              ),
                            ],
                          ),
                        );
                      }
                          : null,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.purple.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.purple.shade200),
                        ),
                        child: Text(
                          status,
                          style: TextStyle(color: Colors.purple.shade700, fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildStatusItem(String count, String label, Color color) {
    return Column(
      children: [
        Row(
          children: [
            Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
            const SizedBox(width: 6),
            Text(count, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
          ],
        ),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
      ],
    );
  }

  // Item dengan angka lencana real-time dari Firestore
  Widget _buildActionTileLive({
    required IconData icon,
    required String title,
    required String koleksi,
    required String statusMenunggu,
    required VoidCallback onTap,
  }) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection(koleksi)
          .where('status', isEqualTo: statusMenunggu)
          .snapshots(),
      builder: (context, snapshot) {
        final jumlah = snapshot.hasData ? snapshot.data!.docs.length : 0;
        return _buildActionTile(icon, title, '$jumlah', onTap);
      },
    );
  }

  Widget _buildActionTile(IconData icon, String title, String badgeCount, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: Colors.orange.shade700, size: 22),
      title: Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(color: Colors.amber.shade700, borderRadius: BorderRadius.circular(10)),
            child: Text(badgeCount, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right, size: 18, color: Colors.grey),
        ],
      ),
      onTap: onTap,
    );
  }

  // Tombol pintasan yang bisa diklik
  Widget _buildShortcutButton(IconData icon, String label, Color color, VoidCallback onTap) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 4, offset: const Offset(0, 2)),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Column(
              children: [
                Icon(icon, color: color, size: 24),
                const SizedBox(height: 8),
                Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, int index) {
    bool isActive = _currentIndex == index;
    final color = isActive ? Colors.blue.shade700 : Colors.grey;
    return InkWell(
      onTap: () {
        setState(() {
          _currentIndex = index;
        });
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 10, color: color, fontWeight: isActive ? FontWeight.bold : FontWeight.normal)),
        ],
      ),
    );
  }
}