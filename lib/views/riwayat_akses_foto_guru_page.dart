
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Mencatat satu kejadian akses foto ke koleksi 'akses_foto'.
/// Panggil dari halaman verifikasi foto, contoh:
///   catatAksesFoto(siswaUid: uid, absensiId: doc.id, aksi: 'Melihat foto');
Future<void> catatAksesFoto({
  required String siswaUid,
  required String absensiId,
  required String aksi, // 'Melihat foto' | 'Memverifikasi' | 'Menolak'
}) async {
  final guru = FirebaseAuth.instance.currentUser;
  if (guru == null) return;
  try {
    await FirebaseFirestore.instance.collection('akses_foto').add({
      'guru_uid': guru.uid,
      'siswa_uid': siswaUid,
      'absensi_id': absensiId,
      'aksi': aksi,
      'waktu': FieldValue.serverTimestamp(),
    });
  } catch (_) {
    // Pencatatan gagal tidak boleh mengganggu alur utama
  }
}

class RiwayatAksesFotoGuruPage extends StatefulWidget {
  const RiwayatAksesFotoGuruPage({super.key});

  @override
  State<RiwayatAksesFotoGuruPage> createState() =>
      _RiwayatAksesFotoGuruPageState();
}

class _RiwayatAksesFotoGuruPageState extends State<RiwayatAksesFotoGuruPage> {
  late final Stream<QuerySnapshot> _stream = FirebaseFirestore.instance
      .collection('akses_foto')
      .orderBy('waktu', descending: true)
      .limit(50)
      .snapshots();

  static const List<String> _bulan = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];

  String _formatWaktu(dynamic waktu) {
    if (waktu is! Timestamp) return 'Baru saja';
    final t = waktu.toDate().toLocal();
    final jam = t.hour.toString().padLeft(2, '0');
    final menit = t.minute.toString().padLeft(2, '0');
    return '${t.day} ${_bulan[t.month - 1]} ${t.year} · $jam.$menit';
  }

  IconData _ikon(String aksi) {
    switch (aksi) {
      case 'Memverifikasi':
        return Icons.check_circle_outline;
      case 'Menolak':
        return Icons.cancel_outlined;
      default:
        return Icons.visibility_outlined;
    }
  }

  Color _warna(String aksi) {
    switch (aksi) {
      case 'Memverifikasi':
        return Colors.green.shade700;
      case 'Menolak':
        return Colors.red.shade700;
      default:
        return Colors.blue.shade700;
    }
  }

  @override
  Widget build(BuildContext context) {
    final uidSaya = FirebaseAuth.instance.currentUser?.uid ?? '';

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        title: const Text('Riwayat Akses Foto'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Terjadi kesalahan: ${snapshot.error}'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.visibility_off_outlined,
                        size: 56, color: Colors.grey.shade400),
                    const SizedBox(height: 12),
                    Text(
                      'Belum ada catatan akses foto',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
            );
          }

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 700),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 10),
                    child: Text(
                      'Catatan siapa yang melihat foto absen '
                          '(${docs.length} terakhir)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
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
                      child: Column(
                        children: [
                          for (int i = 0; i < docs.length; i++) ...[
                            if (i > 0)
                              Divider(height: 1, color: Colors.grey.shade200),
                            _baris(
                              docs[i].data() as Map<String, dynamic>,
                              uidSaya,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _baris(Map<String, dynamic> data, String uidSaya) {
    final guruUid = (data['guru_uid'] ?? '').toString();
    final siswaUid = (data['siswa_uid'] ?? '').toString();
    final aksi = (data['aksi'] ?? 'Melihat foto').toString();
    final warna = _warna(aksi);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: warna.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(_ikon(aksi), size: 20, color: warna),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _NamaPengguna(
                  uid: guruUid,
                  cadangan: 'Guru',
                  akhiran: guruUid == uidSaya ? ' (Anda)' : '',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Text(
                      '$aksi · ',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                    ),
                    Flexible(
                      child: _NamaPengguna(
                        uid: siswaUid,
                        cadangan: 'Siswa SMKN 1 Talaud',
                        style: TextStyle(
                            fontSize: 12, color: Colors.grey.shade700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  _formatWaktu(data['waktu']),
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Nama pengguna dari users/{uid} (field 'nama'), dengan teks cadangan.
class _NamaPengguna extends StatefulWidget {
  final String uid;
  final String cadangan;
  final String akhiran;
  final TextStyle? style;

  const _NamaPengguna({
    required this.uid,
    required this.cadangan,
    this.akhiran = '',
    this.style,
  });

  @override
  State<_NamaPengguna> createState() => _NamaPenggunaState();
}

class _NamaPenggunaState extends State<_NamaPengguna> {
  late final Future<DocumentSnapshot<Map<String, dynamic>>> _future =
  FirebaseFirestore.instance
      .collection('users')
      .doc(widget.uid.isEmpty ? 'tidak_ada' : widget.uid)
      .get();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future: _future,
      builder: (context, snapshot) {
        final nama = snapshot.data?.data()?['nama']?.toString();
        final tampil = (nama == null || nama.isEmpty) ? widget.cadangan : nama;
        return Text(
          '$tampil${widget.akhiran}',
          style: widget.style,
          overflow: TextOverflow.ellipsis,
        );
      },
    );
  }
}