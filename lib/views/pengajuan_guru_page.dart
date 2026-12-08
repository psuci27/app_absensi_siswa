import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

enum _FilterIzin { menunggu, disetujui, ditolak }

class _Lampiran {
  final String nama;
  final String url;
  const _Lampiran(this.nama, this.url);
}

class IzinSakitGuruPage extends StatefulWidget {
  const IzinSakitGuruPage({super.key});

  @override
  State<IzinSakitGuruPage> createState() => _IzinSakitGuruPageState();
}

class _IzinSakitGuruPageState extends State<IzinSakitGuruPage> {
  // ---------- Warna ----------
  static const Color _biru = Color(0xFF1E6FFF);
  static const Color _biruMuda = Color(0xFFEBF3FF);
  static const Color _hijau = Color(0xFF1E8E3E);
  static const Color _hijauMuda = Color(0xFFE6F6EC);
  static const Color _ambar = Color(0xFFB26A00);
  static const Color _ambarMuda = Color(0xFFFFF1DB);
  static const Color _merah = Color(0xFFD32F2F);
  static const Color _merahMuda = Color(0xFFFDECEA);

  // ---------- Nilai status di Firestore ----------
  static const String _statusDisetujui = 'Disetujui';
  static const String _statusDitolak = 'Ditolak';

  static const _namaBulan = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
  ];

  _FilterIzin _filter = _FilterIzin.menunggu;

  // =====================================================================
  //                              HELPER
  // =====================================================================

  // Status selain Disetujui / Ditolak dianggap "menunggu"
  _FilterIzin _filterDari(String? status) {
    if (status == _statusDisetujui) return _FilterIzin.disetujui;
    if (status == _statusDitolak) return _FilterIzin.ditolak;
    return _FilterIzin.menunggu;
  }

  // Ambil nilai pertama yang ada dari beberapa kemungkinan nama field
  dynamic _ambil(Map<String, dynamic> data, List<String> kunci) {
    for (final k in kunci) {
      final v = data[k];
      if (v != null && v.toString().isNotEmpty) return v;
    }
    return null;
  }

  String _namaSiswa(Map<String, dynamic> d) =>
      (_ambil(d, ['nama', 'nama_siswa']) ?? 'Siswa SMKN 1 Talaud').toString();

  String? _nis(Map<String, dynamic> d) => _ambil(d, ['nis'])?.toString();

  bool _adalahSakit(Map<String, dynamic> d) {
    final j = (_ambil(d, ['jenis', 'jenis_izin', 'kategori']) ?? '')
        .toString()
        .toLowerCase();
    return j.contains('sakit');
  }

  String _alasan(Map<String, dynamic> d) =>
      (_ambil(d, ['alasan', 'keterangan', 'catatan']) ?? '-').toString();

  String _tanggalTeks(dynamic v) {
    if (v == null) return '-';
    if (v is Timestamp) {
      final t = v.toDate();
      return '${t.day} ${_namaBulan[t.month - 1]} ${t.year}';
    }
    return v.toString();
  }

  String _rentangTanggal(Map<String, dynamic> d) {
    final mulai = _ambil(d, ['tanggal', 'tanggal_mulai']);
    final selesai = _ambil(d, ['tanggal_selesai', 'sampai']);
    final a = _tanggalTeks(mulai);
    if (selesai == null) return a;
    final b = _tanggalTeks(selesai);
    return a == b ? a : '$a - $b';
  }

  // Waktu pengajuan, dipakai hanya untuk mengurutkan (terbaru di atas)
  int _urutan(Map<String, dynamic> d) {
    for (final k in [
      'created_at', 'waktu_pengajuan', 'dibuat', 'timestamp', 'tanggal'
    ]) {
      final v = d[k];
      if (v is Timestamp) return v.millisecondsSinceEpoch;
    }
    return 0;
  }

  String _namaDariUrl(String url, int i) {
    try {
      final segmen = Uri.parse(url).pathSegments;
      if (segmen.isNotEmpty) {
        final akhir = segmen.last;
        final nama = akhir.contains('/') ? akhir.split('/').last : akhir;
        if (nama.isNotEmpty) return nama;
      }
    } catch (_) {}
    return 'Lampiran ${i + 1}';
  }

  List<_Lampiran> _daftarLampiran(Map<String, dynamic> data) {
    final hasil = <_Lampiran>[];

    void tambah(dynamic item, int i) {
      if (item is String && item.isNotEmpty) {
        hasil.add(_Lampiran(_namaDariUrl(item, i), item));
      } else if (item is Map) {
        final url =
        (item['url'] ?? item['link'] ?? item['download_url'])?.toString();
        if (url != null && url.isNotEmpty) {
          final nama =
              (item['nama'] ?? item['name'])?.toString() ?? _namaDariUrl(url, i);
          hasil.add(_Lampiran(nama, url));
        }
      }
    }

    final mentah = data['lampiran'] ??
        data['lampiran_url'] ??
        data['file_url'] ??
        data['foto_url'];
    if (mentah is List) {
      for (int i = 0; i < mentah.length; i++) {
        tambah(mentah[i], i);
      }
    } else if (mentah != null) {
      tambah(mentah, 0);
    }
    return hasil;
  }

  bool _adalahGambar(_Lampiran l) {
    final teks = '${l.nama} ${l.url.split('?').first}'.toLowerCase();
    return teks.contains('.jpg') ||
        teks.contains('.jpeg') ||
        teks.contains('.png') ||
        teks.contains('.webp') ||
        teks.contains('.gif');
  }

  String _inisial(String nama) => nama
      .split(' ')
      .where((e) => e.isNotEmpty)
      .take(2)
      .map((e) => e[0].toUpperCase())
      .join();

  void _snack(String pesan) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
  }

  // =====================================================================
  //                               AKSI
  // =====================================================================

  Future<void> _setujui(DocumentSnapshot<Map<String, dynamic>> doc) async {
    try {
      await doc.reference.update({
        'status': _statusDisetujui,
        'diproses_oleh': FirebaseAuth.instance.currentUser?.uid,
        'waktu_diproses': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      _snack('Pengajuan disetujui');
    } catch (e) {
      if (!mounted) return;
      _snack('Gagal menyetujui: $e');
    }
  }

  Future<void> _tolak(DocumentSnapshot<Map<String, dynamic>> doc) async {
    final alasanController = TextEditingController();

    final lanjut = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tolak Pengajuan'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tulis alasan penolakan (opsional) agar siswa tahu penyebabnya.',
              style: TextStyle(fontSize: 13, color: Colors.black54),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: alasanController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Contoh: surat keterangan tidak terbaca',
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
        'diproses_oleh': FirebaseAuth.instance.currentUser?.uid,
        'waktu_diproses': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      _snack('Pengajuan ditolak');
    } catch (e) {
      if (!mounted) return;
      _snack('Gagal menolak: $e');
    }
  }

  void _lihatGambar(_Lampiran l) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(
                child: Image.network(
                  l.url,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Center(
                    child: Icon(Icons.broken_image_outlined,
                        color: Colors.white, size: 48),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 4,
              right: 4,
              child: IconButton(
                onPressed: () => Navigator.pop(ctx),
                icon: const Icon(Icons.close, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================================
  //                         DETAIL (BOTTOM SHEET)
  // =====================================================================

  void _bukaDetail(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final nama = _namaSiswa(data);
    final nis = _nis(data);
    final sakit = _adalahSakit(data);
    final status = _filterDari(data['status']?.toString());
    final lampiran = _daftarLampiran(data);
    final alasanTolak = data['alasan_penolakan']?.toString() ?? '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.85,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _avatar(nama, sakit),
                        const SizedBox(width: 12),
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
                              if (nis != null && nis.isNotEmpty)
                                Text(
                                  'NIS $nis',
                                  style: const TextStyle(
                                      fontSize: 12, color: Colors.black54),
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
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _badgeJenis(sakit),
                        _badgeStatus(status),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _barisInfo(Icons.calendar_today_outlined, 'Tanggal',
                        _rentangTanggal(data)),
                    const SizedBox(height: 12),
                    _barisInfo(Icons.notes_outlined, 'Alasan', _alasan(data)),
                    if (status == _FilterIzin.ditolak &&
                        alasanTolak.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      _barisInfo(Icons.block, 'Alasan penolakan', alasanTolak),
                    ],
                    const SizedBox(height: 16),
                    Text(
                      'LAMPIRAN (${lampiran.length})',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.black54,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (lampiran.isEmpty)
                      const Text(
                        'Siswa tidak melampirkan file.',
                        style: TextStyle(fontSize: 13, color: Colors.black45),
                      )
                    else
                      Column(
                        children: [
                          for (final l in lampiran) ...[
                            _itemLampiran(l),
                            const SizedBox(height: 8),
                          ],
                        ],
                      ),
                    if (status == _FilterIzin.menunggu) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Navigator.pop(ctx);
                                _tolak(doc);
                              },
                              icon: const Icon(Icons.close,
                                  size: 18, color: _merah),
                              label: const Text('Tolak',
                                  style: TextStyle(color: _merah)),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: _merah),
                                padding:
                                const EdgeInsets.symmetric(vertical: 12),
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
                                _setujui(doc);
                              },
                              icon: const Icon(Icons.check,
                                  size: 18, color: Colors.white),
                              label: const Text('Setujui',
                                  style: TextStyle(color: Colors.white)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _hijau,
                                elevation: 0,
                                padding:
                                const EdgeInsets.symmetric(vertical: 12),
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
        ),
      ),
    );
  }

  Widget _barisInfo(IconData ikon, String label, String isi) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(ikon, size: 18, color: Colors.black45),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: const TextStyle(fontSize: 12, color: Colors.black54)),
              const SizedBox(height: 2),
              Text(isi,
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.black87)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _itemLampiran(_Lampiran l) {
    if (_adalahGambar(l)) {
      return InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _lihatGambar(l),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: double.infinity,
            height: 180,
            child: Image.network(
              l.url,
              fit: BoxFit.cover,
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
              errorBuilder: (_, __, ___) => Container(
                color: const Color(0xFFEFF2F7),
                alignment: Alignment.center,
                child: const Icon(Icons.broken_image_outlined,
                    color: Colors.black38, size: 36),
              ),
            ),
          ),
        ),
      );
    }

    // Bukan gambar (mis. PDF): tampilkan nama file + tombol salin tautan
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F6F9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _biruMuda,
              borderRadius: BorderRadius.circular(10),
            ),
            child:
            const Icon(Icons.description_outlined, color: _biru, size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              l.nama,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
            ),
          ),
          TextButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: l.url));
              if (!mounted) return;
              _snack('Tautan disalin, tempel di browser untuk membuka');
            },
            icon: const Icon(Icons.link, size: 16),
            label: const Text('Salin'),
          ),
        ],
      ),
    );
  }

  // =====================================================================
  //                                UI
  // =====================================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream:
              FirebaseFirestore.instance.collection('izin').snapshots(),
              builder: (context, snapshot) {
                final semua = (snapshot.data?.docs ?? []).toList()
                  ..sort((a, b) => _urutan(b.data()).compareTo(_urutan(a.data())));

                int hitung(_FilterIzin f) => semua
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
                      hitung(_FilterIzin.menunggu),
                      hitung(_FilterIzin.disetujui),
                      hitung(_FilterIzin.ditolak),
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
                child: Icon(Icons.arrow_back_ios_new,
                    size: 18, color: Colors.black87),
              ),
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Pengajuan Izin / Sakit',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chipBaris(int menunggu, int disetujui, int ditolak) {
    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          _chip('Menunggu $menunggu', _FilterIzin.menunggu),
          _chip('Disetujui $disetujui', _FilterIzin.disetujui),
          _chip('Ditolak $ditolak', _FilterIzin.ditolak),
        ],
      ),
    );
  }

  Widget _chip(String label, _FilterIzin nilai) {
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
        case _FilterIzin.menunggu:
          teks = 'Tidak ada pengajuan yang menunggu.';
          break;
        case _FilterIzin.disetujui:
          teks = 'Belum ada pengajuan yang disetujui.';
          break;
        case _FilterIzin.ditolak:
          teks = 'Belum ada pengajuan yang ditolak.';
          break;
      }
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.assignment_turned_in_outlined,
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

  Widget _kartu(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    final nama = _namaSiswa(data);
    final nis = _nis(data);
    final sakit = _adalahSakit(data);
    final status = _filterDari(data['status']?.toString());
    final jumlahLampiran = _daftarLampiran(data).length;

    final subJudul = [
      if (nis != null && nis.isNotEmpty) 'NIS $nis',
      _rentangTanggal(data),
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
            onTap: () => _bukaDetail(doc),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _avatar(nama, sakit),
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
                      Text(
                        _alasan(data),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 13, color: Colors.black87),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _badgeJenis(sakit),
                          _badgeStatus(status),
                          if (jumlahLampiran > 0)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.attach_file,
                                    size: 14, color: Colors.black45),
                                Text(
                                  '$jumlahLampiran lampiran',
                                  style: const TextStyle(
                                      fontSize: 11.5, color: Colors.black54),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
              ],
            ),
          ),

          // Tombol aksi cepat (hanya untuk yang masih menunggu)
          if (status == _FilterIzin.menunggu) ...[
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
                    onPressed: () => _setujui(doc),
                    icon: const Icon(Icons.check, size: 18, color: Colors.white),
                    label: const Text('Setujui',
                        style: TextStyle(color: Colors.white)),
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
        ],
      ),
    );
  }

  Widget _avatar(String nama, bool sakit) {
    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: sakit ? _ambarMuda : _biruMuda,
        shape: BoxShape.circle,
      ),
      child: Text(
        _inisial(nama),
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: sakit ? _ambar : _biru,
        ),
      ),
    );
  }

  Widget _badgeJenis(bool sakit) {
    return _badge(
      sakit ? 'Sakit' : 'Izin',
      sakit ? Icons.medical_services_outlined : Icons.description_outlined,
      sakit ? _ambar : _biru,
      sakit ? _ambarMuda : _biruMuda,
    );
  }

  Widget _badgeStatus(_FilterIzin status) {
    switch (status) {
      case _FilterIzin.menunggu:
        return _badge('Menunggu', Icons.hourglass_bottom, _ambar, _ambarMuda);
      case _FilterIzin.disetujui:
        return _badge('Disetujui', Icons.check, _hijau, _hijauMuda);
      case _FilterIzin.ditolak:
        return _badge('Ditolak', Icons.close, _merah, _merahMuda);
    }
  }

  Widget _badge(String teks, IconData ikon, Color warna, Color latar) {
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
}