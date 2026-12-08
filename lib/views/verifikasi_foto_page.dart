import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

enum _FilterVerifikasi { menunggu, terverifikasi, ditolak }

class VerifikasiFotoPage extends StatefulWidget {
  const VerifikasiFotoPage({super.key});

  @override
  State<VerifikasiFotoPage> createState() => _VerifikasiFotoPageState();
}

class _VerifikasiFotoPageState extends State<VerifikasiFotoPage> {
  // ---------- Warna ----------
  static const Color _biru = Color(0xFF1E6FFF);
  static const Color _hijau = Color(0xFF1E8E3E);
  static const Color _hijauMuda = Color(0xFFE6F6EC);
  static const Color _ambar = Color(0xFFB26A00);
  static const Color _ambarMuda = Color(0xFFFFF1DB);
  static const Color _merah = Color(0xFFD32F2F);
  static const Color _merahMuda = Color(0xFFFDECEA);

  // ---------- Nilai status di Firestore ----------
  static const String _statusTerverifikasi = 'Terverifikasi';
  static const String _statusDitolak = 'Ditolak';

  _FilterVerifikasi _filter = _FilterVerifikasi.menunggu;

  // ---------- Helper ----------
  // Status kosong dianggap "menunggu" (sama seperti di Beranda)
  _FilterVerifikasi _filterDari(String? status) {
    if (status == _statusTerverifikasi) return _FilterVerifikasi.terverifikasi;
    if (status == _statusDitolak) return _FilterVerifikasi.ditolak;
    return _FilterVerifikasi.menunggu;
  }

  String _dua(int n) => n.toString().padLeft(2, '0');

  // 'waktu' bisa berupa teks (mis. 06:31) atau Timestamp
  String _teksWaktu(dynamic w) {
    if (w == null) return '-';
    if (w is Timestamp) {
      final d = w.toDate();
      return '${_dua(d.hour)}.${_dua(d.minute)}';
    }
    return w.toString();
  }

  void _snack(String pesan) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
  }

  // ---------- Aksi ----------
  Future<void> _verifikasi(DocumentSnapshot<Map<String, dynamic>> doc) async {
    try {
      await doc.reference.update({
        'status': _statusTerverifikasi,
        'diverifikasi_oleh': FirebaseAuth.instance.currentUser?.uid,
        'waktu_verifikasi': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      _snack('Foto berhasil diverifikasi');
    } catch (e) {
      if (!mounted) return;
      _snack('Gagal memverifikasi: $e');
    }
  }

  Future<void> _tolak(DocumentSnapshot<Map<String, dynamic>> doc) async {
    final alasanController = TextEditingController();

    final lanjut = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tolak Foto'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tulis alasan penolakan (opsional) agar siswa tahu apa yang perlu diperbaiki.',
              style: TextStyle(fontSize: 13, color: Colors.black54),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: alasanController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Contoh: wajah tidak terlihat jelas',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: _merah),
            child: const Text('Tolak', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    final alasan = alasanController.text.trim();
    alasanController.dispose();
    if (lanjut != true) return;

    try {
      await doc.reference.update({
        'status': _statusDitolak,
        'alasan_penolakan': alasan,
        'diverifikasi_oleh': FirebaseAuth.instance.currentUser?.uid,
        'waktu_verifikasi': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      _snack('Foto ditolak');
    } catch (e) {
      if (!mounted) return;
      _snack('Gagal menolak foto: $e');
    }
  }

  // Foto besar + tombol aksi
  void _bukaFoto(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final nama =
    (data['nama'] ?? data['nama_siswa'] ?? 'Siswa SMKN 1 Talaud').toString();
    final fotoUrl = data['foto_url']?.toString();
    final menunggu =
        _filterDari(data['status']?.toString()) == _FilterVerifikasi.menunggu;

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            nama,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Absen pukul ${_teksWaktu(data['waktu'])} WITA',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 420),
                    child: SizedBox(
                      width: double.infinity,
                      child: _gambar(fotoUrl, fit: BoxFit.contain),
                    ),
                  ),
                ),
                if (menunggu) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            _tolak(doc);
                          },
                          icon: const Icon(Icons.close, size: 18, color: _merah),
                          label: const Text('Tolak',
                              style: TextStyle(color: _merah)),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: _merah),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            _verifikasi(doc);
                          },
                          icon: const Icon(Icons.check,
                              size: 18, color: Colors.white),
                          label: const Text(
                            'Verifikasi',
                            style: TextStyle(color: Colors.white),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _hijau,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------- UI ----------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('absensi')
                  .orderBy('waktu', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                final semua = snapshot.data?.docs ?? [];

                int hitung(_FilterVerifikasi f) => semua
                    .where((d) =>
                _filterDari(d.data()['status']?.toString()) == f)
                    .length;

                final tampil = semua
                    .where((d) =>
                _filterDari(d.data()['status']?.toString()) == _filter)
                    .toList();

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _header(),
                    _chipBaris(
                      hitung(_FilterVerifikasi.menunggu),
                      hitung(_FilterVerifikasi.terverifikasi),
                      hitung(_FilterVerifikasi.ditolak),
                    ),
                    const SizedBox(height: 12),
                    Expanded(child: _isi(snapshot, tampil)),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Row(
        children: [
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => Navigator.pop(context),
              child: const Padding(
                padding: EdgeInsets.all(8),
                child: Icon(
                  Icons.arrow_back_ios_new,
                  size: 18,
                  color: Colors.black87,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Verifikasi Foto',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xFFEBF3FF),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'Kelas X-1',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: _biru,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chipBaris(int menunggu, int terverifikasi, int ditolak) {
    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          _chip('Menunggu $menunggu', _FilterVerifikasi.menunggu),
          _chip('Terverifikasi $terverifikasi', _FilterVerifikasi.terverifikasi),
          _chip('Ditolak $ditolak', _FilterVerifikasi.ditolak),
        ],
      ),
    );
  }

  Widget _chip(String label, _FilterVerifikasi nilai) {
    final aktif = _filter == nilai;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => setState(() => _filter = nilai),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: aktif ? _biru : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: aktif ? _biru : Colors.grey.shade400),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: aktif ? Colors.white : Colors.black87,
            ),
          ),
        ),
      ),
    );
  }

  Widget _isi(
      AsyncSnapshot<QuerySnapshot<Map<String, dynamic>>> snapshot,
      List<QueryDocumentSnapshot<Map<String, dynamic>>> tampil,
      ) {
    if (snapshot.hasError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Gagal memuat data:\n${snapshot.error}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.black54),
          ),
        ),
      );
    }

    if (snapshot.connectionState == ConnectionState.waiting &&
        !snapshot.hasData) {
      return const Center(child: CircularProgressIndicator());
    }

    if (tampil.isEmpty) {
      String teks;
      switch (_filter) {
        case _FilterVerifikasi.menunggu:
          teks = 'Tidak ada foto yang menunggu verifikasi.';
          break;
        case _FilterVerifikasi.terverifikasi:
          teks = 'Belum ada foto yang terverifikasi.';
          break;
        case _FilterVerifikasi.ditolak:
          teks = 'Belum ada foto yang ditolak.';
          break;
      }
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.verified_outlined,
                size: 48, color: Colors.grey.shade400),
            const SizedBox(height: 8),
            Text(teks, style: TextStyle(color: Colors.grey.shade600)),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      itemCount: tampil.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) => _kartu(tampil[i]),
    );
  }

  Widget _kartu(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final nama =
    (data['nama'] ?? data['nama_siswa'] ?? 'Siswa SMKN 1 Talaud').toString();
    final nis = data['nis']?.toString();
    final fotoUrl = data['foto_url']?.toString();
    final status = _filterDari(data['status']?.toString());
    final alasan = data['alasan_penolakan']?.toString() ?? '';

    final subJudul = [
      if (nis != null && nis.isNotEmpty) 'NIS $nis',
      '${_teksWaktu(data['waktu'])} WITA',
    ].join(' · ');

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => _bukaFoto(doc),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 64,
                    height: 64,
                    child: _gambar(fotoUrl),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nama,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subJudul,
                        style: const TextStyle(
                            fontSize: 12, color: Colors.black54),
                      ),
                      const SizedBox(height: 6),
                      _badge(status),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
              ],
            ),
          ),

          // Tombol aksi cepat (hanya untuk yang masih menunggu)
          if (status == _FilterVerifikasi.menunggu) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _tolak(doc),
                    icon: const Icon(Icons.close, size: 18, color: _merah),
                    label: const Text('Tolak', style: TextStyle(color: _merah)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: _merah),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _verifikasi(doc),
                    icon:
                    const Icon(Icons.check, size: 18, color: Colors.white),
                    label: const Text(
                      'Verifikasi',
                      style: TextStyle(color: Colors.white),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _hijau,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],

          // Alasan penolakan
          if (status == _FilterVerifikasi.ditolak && alasan.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'Alasan: $alasan',
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ],
        ],
      ),
    );
  }

  Widget _badge(_FilterVerifikasi status) {
    late final String teks;
    late final IconData ikon;
    late final Color warna;
    late final Color latar;

    switch (status) {
      case _FilterVerifikasi.menunggu:
        teks = 'Menunggu';
        ikon = Icons.hourglass_bottom;
        warna = _ambar;
        latar = _ambarMuda;
        break;
      case _FilterVerifikasi.terverifikasi:
        teks = 'Terverifikasi';
        ikon = Icons.check;
        warna = _hijau;
        latar = _hijauMuda;
        break;
      case _FilterVerifikasi.ditolak:
        teks = 'Ditolak';
        ikon = Icons.close;
        warna = _merah;
        latar = _merahMuda;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: latar,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(ikon, size: 13, color: warna),
          const SizedBox(width: 4),
          Text(
            teks,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: warna,
            ),
          ),
        ],
      ),
    );
  }

  // Gambar dari URL dengan loading dan fallback bila gagal dimuat
  Widget _gambar(String? url, {BoxFit fit = BoxFit.cover}) {
    Widget placeholder(IconData ikon) => Container(
      color: const Color(0xFFC9D3E3),
      alignment: Alignment.center,
      child: Icon(ikon, color: Colors.white, size: 32),
    );

    if (url == null || url.isEmpty) return placeholder(Icons.person);

    return Image.network(
      url,
      fit: fit,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return Container(
          color: const Color(0xFFEFF2F7),
          alignment: Alignment.center,
          child: const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        );
      },
      errorBuilder: (context, error, stackTrace) =>
          placeholder(Icons.broken_image_outlined),
    );
  }
}