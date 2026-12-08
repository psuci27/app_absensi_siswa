import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'guru_helper.dart';
import 'verifikasi_foto_page.dart';
import 'pengajuan_guru_page.dart';

Stream<QuerySnapshot> _streamMenunggu(String koleksi, String status) {
  return FirebaseFirestore.instance
      .collection(koleksi)
      .where('status', isEqualTo: status)
      .snapshots();
}

// ============================================================
// Ikon lonceng + lencana merah (dipasang di header beranda guru)
// ============================================================
class NotifikasiLonceng extends StatefulWidget {
  const NotifikasiLonceng({super.key});

  @override
  State<NotifikasiLonceng> createState() => _NotifikasiLoncengState();
}

class _NotifikasiLoncengState extends State<NotifikasiLonceng> {
  late final Stream<QuerySnapshot> _foto =
  _streamMenunggu('absensi', 'Menunggu Verifikasi');
  late final Stream<QuerySnapshot> _izin = _streamMenunggu('izin', 'Menunggu');

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: _foto,
      builder: (context, a) {
        return StreamBuilder<QuerySnapshot>(
          stream: _izin,
          builder: (context, b) {
            final total =
                (a.data?.docs.length ?? 0) + (b.data?.docs.length ?? 0);

            return Stack(
              children: [
                IconButton(
                  tooltip: 'Notifikasi',
                  icon: const Icon(Icons.notifications_outlined,
                      color: Colors.black87),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const NotifikasiGuruPage()),
                  ),
                ),
                if (total > 0)
                  Positioned(
                    right: 6,
                    top: 6,
                    child: Container(
                      constraints:
                      const BoxConstraints(minWidth: 16, minHeight: 16),
                      padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        total > 9 ? '9+' : '$total',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}

// ============================================================
// Halaman Notifikasi
// ============================================================
class NotifikasiGuruPage extends StatefulWidget {
  const NotifikasiGuruPage({super.key});

  @override
  State<NotifikasiGuruPage> createState() => _NotifikasiGuruPageState();
}

class _NotifikasiGuruPageState extends State<NotifikasiGuruPage> {
  late final Stream<QuerySnapshot> _foto =
  _streamMenunggu('absensi', 'Menunggu Verifikasi');
  late final Stream<QuerySnapshot> _izin = _streamMenunggu('izin', 'Menunggu');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        title: const Text('Notifikasi'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _foto,
        builder: (context, a) {
          return StreamBuilder<QuerySnapshot>(
            stream: _izin,
            builder: (context, b) {
              if (a.hasError || b.hasError) {
                return Center(
                  child: Text('Terjadi kesalahan: ${a.error ?? b.error}'),
                );
              }
              if (!a.hasData && !b.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final foto = _urutkan(a.data?.docs ?? []);
              final izin = _urutkan(b.data?.docs ?? []);

              if (foto.isEmpty && izin.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.notifications_none_rounded,
                          size: 60, color: Colors.grey.shade400),
                      const SizedBox(height: 12),
                      Text(
                        'Tidak ada notifikasi baru',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                );
              }

              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 700),
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (foto.isNotEmpty)
                        _bagian(
                          judul: 'FOTO MENUNGGU VERIFIKASI',
                          jumlah: foto.length,
                          items: foto.map((doc) {
                            final d = doc.data() as Map<String, dynamic>;
                            return _item(
                              ikon: Icons.hourglass_bottom,
                              warna: Colors.orange.shade700,
                              uid: (d['uid'] ?? '').toString(),
                              sub: 'Mengirim foto absensi · '
                                  '${formatTanggal(d['tanggal']?.toString())} · '
                                  '${d['waktu'] ?? '-'} WITA',
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => const VerifikasiFotoPage()),
                              ),
                            );
                          }).toList(),
                        ),
                      if (foto.isNotEmpty && izin.isNotEmpty)
                        const SizedBox(height: 20),
                      if (izin.isNotEmpty)
                        _bagian(
                          judul: 'PENGAJUAN IZIN / SAKIT',
                          jumlah: izin.length,
                          items: izin.map((doc) {
                            final d = doc.data() as Map<String, dynamic>;
                            return _item(
                              ikon: Icons.assignment_outlined,
                              warna: Colors.blue.shade700,
                              uid: (d['uid'] ?? '').toString(),
                              sub: 'Mengajukan ${d['jenis'] ?? 'izin'} · '
                                  '${formatTanggal(d['tanggal']?.toString())}',
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => const IzinSakitGuruPage()),
                              ),
                            );
                          }).toList(),
                        ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  // Terbaru di atas
  List<QueryDocumentSnapshot> _urutkan(List<QueryDocumentSnapshot> docs) {
    final hasil = docs.toList();
    hasil.sort((x, y) {
      final dx = x.data() as Map<String, dynamic>;
      final dy = y.data() as Map<String, dynamic>;
      final kx = '${dx['tanggal'] ?? ''} ${dx['waktu'] ?? ''}';
      final ky = '${dy['tanggal'] ?? ''} ${dy['waktu'] ?? ''}';
      return ky.compareTo(kx);
    });
    return hasil;
  }

  Widget _bagian({
    required String judul,
    required int jumlah,
    required List<Widget> items,
  }) {
    final kelompok = <Widget>[];
    for (int i = 0; i < items.length; i++) {
      if (i > 0) kelompok.add(Divider(height: 1, color: Colors.grey.shade200));
      kelompok.add(items[i]);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            '$judul ($jumlah)',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
              color: Colors.grey.shade600,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Column(children: kelompok),
          ),
        ),
      ],
    );
  }

  Widget _item({
    required IconData ikon,
    required Color warna,
    required String uid,
    required String sub,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: warna.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(ikon, size: 20, color: warna),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  NamaSiswa(
                    uid: uid,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    sub,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, size: 20, color: Colors.grey.shade500),
          ],
        ),
      ),
    );
  }
}