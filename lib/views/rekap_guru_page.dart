import 'dart:convert';
import 'dart:typed_data';

import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

/// Data kehadiran (satu hari, atau satu siswa selama sebulan)
class _HariRekap {
  final int hadir;
  final int terlambat;
  final int izin;
  final int alpa;

  const _HariRekap(this.hadir, this.terlambat, this.izin, this.alpa);

  int get total => hadir + terlambat + izin + alpa;
  int get masuk => hadir + terlambat; // hadir + terlambat dihitung "hadir"
  double get persen => total == 0 ? 0 : masuk / total * 100;
}

class _SiswaRekap {
  final String nama;
  final String nis;
  final _HariRekap rekap;

  const _SiswaRekap(this.nama, this.nis, this.rekap);
}

class RekapGuruPage extends StatefulWidget {
  // Tombol panah kiri (kembali ke Beranda)
  final VoidCallback? onBack;

  // Tombol "Lihat Daftar Siswa Hari Itu"
  final void Function(DateTime tanggal)? onLihatDaftarSiswa;

  const RekapGuruPage({super.key, this.onBack, this.onLihatDaftarSiswa});

  @override
  State<RekapGuruPage> createState() => _RekapGuruPageState();
}

class _RekapGuruPageState extends State<RekapGuruPage> {
  // ---------- Warna ----------
  static const Color _biru = Color(0xFF1E5FD8);
  static const Color _hijauTua = Color(0xFF1E7F3E);
  static const Color _hijauMuda = Color(0xFFA9E2C0);
  static const Color _hijauTeks = Color(0xFF1B5E37);
  static const Color _krem = Color(0xFFFFF1D6);
  static const Color _ambar = Color(0xFF9A6200);
  static const Color _merah = Color(0xFFD32F2F);

  // ---------- Nama bulan & hari ----------
  static const _namaBulan = [
    'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
    'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
  ];
  static const _namaBulanPendek = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
  ];
  static const _namaHari = [
    'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'
  ];
  static const _headerHari = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

  // ---------- DATA CONTOH ----------
  // Nanti ganti dengan data dari Firestore.
  // Format: hari -> (hadir, terlambat, izin, alpa), total 30 siswa
  static const Map<int, _HariRekap> _contohOkt2026 = {
    1: _HariRekap(26, 3, 1, 0), // 29/30
    2: _HariRekap(25, 3, 1, 1), // 28/30
    5: _HariRekap(28, 2, 0, 0), // 30/30
    6: _HariRekap(26, 3, 1, 0), // 29/30
    7: _HariRekap(23, 3, 2, 2), // 26/30
    8: _HariRekap(21, 3, 2, 4), // 24/30
    9: _HariRekap(25, 3, 1, 1), // 28/30
    12: _HariRekap(22, 3, 3, 2), // 25/30
  };

  // Rekap per siswa (satu bulan, contoh 20 hari efektif)
  static const List<_SiswaRekap> _daftarSiswa = [
    _SiswaRekap('Ayu Lestari', '2401', _HariRekap(18, 1, 1, 0)),
    _SiswaRekap('Budi Santoso', '2402', _HariRekap(15, 2, 1, 2)),
    _SiswaRekap('Citra Dewi', '2403', _HariRekap(19, 1, 0, 0)),
    _SiswaRekap('Dimas Pratama', '2404', _HariRekap(14, 3, 1, 2)),
    _SiswaRekap('Eka Wulandari', '2405', _HariRekap(12, 5, 1, 2)),
    _SiswaRekap('Fajar Nugroho', '2406', _HariRekap(10, 2, 2, 6)),
    _SiswaRekap('Gita Permata', '2407', _HariRekap(16, 0, 4, 0)),
  ];

  // ---------- State ----------
  late DateTime _bulan; // selalu tanggal 1
  late DateTime _terpilih;
  int _tab = 1; // 0 = Per Siswa, 1 = Kalender Kelas
  bool _sedangUnduh = false;

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    _bulan = DateTime(n.year, n.month, 1);
    _terpilih = _tanggalDefault(_bulan);
  }

  // ---------- Helper ----------
  DateTime get _hariIni {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  bool _samaHari(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  // Tanggal awal yang dipilih saat bulan dibuka (hari sekolah terakhir)
  DateTime _tanggalDefault(DateTime bulan) {
    final hariIni = _hariIni;
    DateTime d = (bulan.year == hariIni.year && bulan.month == hariIni.month)
        ? hariIni
        : DateTime(bulan.year, bulan.month + 1, 0);
    while (d.weekday > 5) {
      d = d.subtract(const Duration(days: 1));
    }
    return d;
  }

  // Data kehadiran satu hari. null = akhir pekan / belum terjadi
  _HariRekap? _dataHari(DateTime d) {
    if (d.weekday > 5) return null;
    if (d.isAfter(_hariIni)) return null;

    if (d.year == 2026 && d.month == 10 && _contohOkt2026.containsKey(d.day)) {
      return _contohOkt2026[d.day];
    }

    // Data contoh otomatis untuk hari lain
    final seed = d.day * 7 + d.month * 3;
    final masuk = 22 + (seed % 9); // 22 s/d 30
    final terlambat = seed % 4;
    final sisa = 30 - masuk;
    final izin = (sisa / 2).ceil();
    return _HariRekap(masuk - terlambat, terlambat, izin, sisa - izin);
  }

  Color _warnaIsi(double p) {
    if (p >= 95) return _hijauTua;
    if (p >= 85) return _hijauMuda;
    return _krem;
  }

  Color _warnaTeks(double p) {
    if (p >= 95) return Colors.white;
    if (p >= 85) return _hijauTeks;
    return _ambar;
  }

  Color _warnaPersen(double p) {
    if (p >= 95) return _hijauTua;
    if (p >= 85) return _hijauTeks;
    return _ambar;
  }

  void _gantiBulan(int selisih) {
    setState(() {
      _bulan = DateTime(_bulan.year, _bulan.month + selisih, 1);
      _terpilih = _tanggalDefault(_bulan);
    });
  }

  void _snack(String pesan) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
  }

  // =====================================================================
  //                           FITUR UNDUH (CSV)
  // =====================================================================

  String _formatTanggal(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  // Menghindari kolom rusak bila ada tanda ; " atau baris baru di dalam teks
  String _sel(String teks) {
    if (teks.contains(';') || teks.contains('"') || teks.contains('\n')) {
      return '"${teks.replaceAll('"', '""')}"';
    }
    return teks;
  }

  // Pemisah ; dipakai karena Excel berbahasa Indonesia membaca CSV dengan titik koma.
  // BOM UTF-8 di depan supaya huruf/simbol tampil benar di Excel.
  Uint8List _buatBytesCsv(List<List<String>> baris) {
    final csv = baris.map((b) => b.map(_sel).join(';')).join('\r\n');
    return Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode(csv)]);
  }

  Future<void> _tampilPilihanUnduh() async {
    if (_sedangUnduh) return;

    final jenis = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Unduh Rekap',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 2),
              Text(
                'Kelas X-1 · ${_namaBulan[_bulan.month - 1]} ${_bulan.year} · format CSV',
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
              const SizedBox(height: 8),
              _opsiUnduh(
                ctx,
                ikon: Icons.calendar_month_outlined,
                judul: 'Rekap Harian (Kalender)',
                subjudul: 'Hadir, terlambat, izin, alpa dan persentase tiap tanggal',
                nilai: 'harian',
              ),
              _opsiUnduh(
                ctx,
                ikon: Icons.people_outline,
                judul: 'Rekap Per Siswa',
                subjudul: 'Ringkasan kehadiran setiap siswa dalam sebulan',
                nilai: 'siswa',
              ),
            ],
          ),
        ),
      ),
    );

    if (jenis == null) return;
    await _unduhCsv(jenis);
  }

  Widget _opsiUnduh(
      BuildContext ctx, {
        required IconData ikon,
        required String judul,
        required String subjudul,
        required String nilai,
      }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFFEBF3FF),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(ikon, color: _biru, size: 22),
      ),
      title: Text(
        judul,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      subtitle: Text(subjudul, style: const TextStyle(fontSize: 12)),
      trailing: const Icon(Icons.download_rounded, color: Colors.black45),
      onTap: () => Navigator.pop(ctx, nilai),
    );
  }

  Future<void> _unduhCsv(String jenis) async {
    final periode = '${_namaBulan[_bulan.month - 1]} ${_bulan.year}';
    final baris = <List<String>>[
      ['Rekap Kehadiran Kelas X-1'],
      ['Periode', periode],
      [],
    ];

    if (jenis == 'harian') {
      baris.add([
        'Tanggal', 'Hari', 'Hadir', 'Terlambat', 'Izin', 'Alpa',
        'Total Siswa', 'Masuk (Hadir + Terlambat)', 'Persentase',
      ]);

      final jumlahHari = DateTime(_bulan.year, _bulan.month + 1, 0).day;
      int jumlahData = 0;
      for (int h = 1; h <= jumlahHari; h++) {
        final tanggal = DateTime(_bulan.year, _bulan.month, h);
        final d = _dataHari(tanggal);
        if (d == null) continue; // akhir pekan / belum terjadi
        jumlahData++;
        baris.add([
          _formatTanggal(tanggal),
          _namaHari[tanggal.weekday - 1],
          '${d.hadir}',
          '${d.terlambat}',
          '${d.izin}',
          '${d.alpa}',
          '${d.total}',
          '${d.masuk}',
          '${d.persen.round()}%',
        ]);
      }

      if (jumlahData == 0) {
        _snack('Belum ada data kehadiran pada bulan ini');
        return;
      }
    } else {
      baris.add([
        'No', 'Nama', 'NIS', 'Hadir', 'Terlambat', 'Izin', 'Alpa', 'Persentase',
      ]);
      for (int i = 0; i < _daftarSiswa.length; i++) {
        final s = _daftarSiswa[i];
        baris.add([
          '${i + 1}',
          s.nama,
          s.nis,
          '${s.rekap.hadir}',
          '${s.rekap.terlambat}',
          '${s.rekap.izin}',
          '${s.rekap.alpa}',
          '${s.rekap.persen.round()}%',
        ]);
      }
    }

    final bulanAngka = _bulan.month.toString().padLeft(2, '0');
    final namaFile =
        'Rekap_${jenis == 'harian' ? 'Harian' : 'Per_Siswa'}_Kelas_X-1_${_bulan.year}-$bulanAngka';
    final bytes = _buatBytesCsv(baris);

    setState(() => _sedangUnduh = true);
    try {
      String? hasil;
      if (kIsWeb) {
        // Chrome: langsung terunduh ke folder Downloads
        hasil = await FileSaver.instance.saveFile(
          name: namaFile,
          bytes: bytes,
          fileExtension: 'csv',
          mimeType: MimeType.csv,
        );
      } else {
        // Android/iOS: muncul dialog "simpan sebagai" untuk memilih lokasi
        hasil = await FileSaver.instance.saveAs(
          name: namaFile,
          bytes: bytes,
          fileExtension: 'csv',
          mimeType: MimeType.csv,
        );
        if (hasil == null) return; // pengguna membatalkan
      }

      if (!mounted) return;
      _snack('Rekap berhasil diunduh: $namaFile.csv');
    } catch (e) {
      if (!mounted) return;
      _snack('Gagal mengunduh rekap: $e');
    } finally {
      if (mounted) setState(() => _sedangUnduh = false);
    }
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
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _header(),
                  const SizedBox(height: 16),
                  _barisFilter(),
                  const SizedBox(height: 12),
                  _toggle(),
                  const SizedBox(height: 12),
                  if (_tab == 1) ...[
                    _kartuKalender(),
                    const SizedBox(height: 12),
                    _kartuRingkasan(),
                  ] else
                    _daftarPerSiswa(),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Row(
      children: [
        if (widget.onBack != null) ...[
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: widget.onBack,
              child: const Padding(
                padding: EdgeInsets.all(8),
                child: Icon(Icons.arrow_back_ios_new,
                    size: 18, color: Colors.black87),
              ),
            ),
          ),
          const SizedBox(width: 12),
        ],
        const Expanded(
          child: Text(
            'Rekap Kehadiran',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
        ),
        Tooltip(
          message: 'Unduh rekap',
          child: Material(
            color: Colors.white,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: _sedangUnduh ? null : _tampilPilihanUnduh,
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: _sedangUnduh
                    ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
                    : const Icon(Icons.download_rounded,
                    size: 22, color: Colors.black87),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _barisFilter() {
    final bulanIni = DateTime(DateTime.now().year, DateTime.now().month, 1);
    final bisaMaju = _bulan.isBefore(bulanIni);
    final bisaMundur = _bulan.isAfter(DateTime(2024, 1, 1));

    return Row(
      children: [
        // Pilihan kelas (sementara tampilan saja)
        Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: const Row(
            children: [
              Text('Kelas X-1',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              SizedBox(width: 4),
              Icon(Icons.keyboard_arrow_down, size: 18, color: Colors.black54),
            ],
          ),
        ),
        const SizedBox(width: 10),
        // Pilihan bulan
        Expanded(
          child: Container(
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Row(
              children: [
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 40),
                  onPressed: bisaMundur ? () => _gantiBulan(-1) : null,
                  icon: const Icon(Icons.chevron_left, size: 22),
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      '${_namaBulanPendek[_bulan.month - 1]} ${_bulan.year}',
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 40),
                  onPressed: bisaMaju ? () => _gantiBulan(1) : null,
                  icon: const Icon(Icons.chevron_right, size: 22),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _toggle() {
    Widget item(String label, int idx) {
      final aktif = _tab == idx;
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => setState(() => _tab = idx),
          child: Container(
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: aktif ? _biru : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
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

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFE6E9EF),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          item('Per Siswa', 0),
          item('Kalender Kelas', 1),
        ],
      ),
    );
  }

  // ---------- Tab: Kalender Kelas ----------
  Widget _kartuKalender() {
    final offset = DateTime(_bulan.year, _bulan.month, 1).weekday - 1;
    final jumlahHari = DateTime(_bulan.year, _bulan.month + 1, 0).day;
    final jumlahBaris = ((offset + jumlahHari) / 7).ceil();

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 14, 10, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          // Nama hari
          Row(
            children: [
              for (final h in _headerHari)
                Expanded(
                  child: Center(
                    child: Text(
                      h,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.black54,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),

          // Baris tanggal
          for (int r = 0; r < jumlahBaris; r++)
            Row(
              children: List.generate(7, (c) {
                final hari = r * 7 + c - offset + 1;
                if (hari < 1 || hari > jumlahHari) {
                  return const Expanded(child: SizedBox(height: 54));
                }
                return Expanded(child: _selTanggal(hari));
              }),
            ),

          const SizedBox(height: 10),
          const Divider(height: 1),
          const SizedBox(height: 10),

          // Legenda
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              _legenda(_kotak(_hijauTua), '≥ 95%'),
              _legenda(_kotak(_hijauMuda), '85–94%'),
              _legenda(_kotak(_krem), '< 85%'),
              _legenda(
                CustomPaint(
                  size: const Size(16, 16),
                  painter: _DashedRRectPainter(color: _biru, radius: 4),
                ),
                'Hari ini',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _kotak(Color warna) {
    return Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        color: warna,
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }

  Widget _legenda(Widget kotak, String teks) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        kotak,
        const SizedBox(width: 6),
        Text(teks, style: const TextStyle(fontSize: 11, color: Colors.black54)),
      ],
    );
  }

  Widget _selTanggal(int hari) {
    final tanggal = DateTime(_bulan.year, _bulan.month, hari);
    final data = _dataHari(tanggal);
    final hariIni = _samaHari(tanggal, _hariIni);
    final dipilih = _samaHari(tanggal, _terpilih);

    // Tanggal tanpa data (akhir pekan / belum terjadi)
    if (data == null) {
      return Padding(
        padding: const EdgeInsets.all(2),
        child: CustomPaint(
          foregroundPainter: hariIni
              ? _DashedRRectPainter(color: _biru, radius: 8)
              : null,
          child: Container(
            height: 50,
            alignment: Alignment.center,
            child: Text(
              '$hari',
              style: TextStyle(
                fontSize: 13,
                color: hariIni ? _biru : Colors.grey.shade500,
                fontWeight: hariIni ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ),
      );
    }

    // Hari ini (belum dipilih): putih, garis putus-putus biru
    final tampilHariIni = hariIni && !dipilih;
    final warnaIsi = tampilHariIni ? Colors.white : _warnaIsi(data.persen);
    final warnaTeks = tampilHariIni ? _biru : _warnaTeks(data.persen);

    return Padding(
      padding: const EdgeInsets.all(2),
      child: GestureDetector(
        onTap: () => setState(() => _terpilih = tanggal),
        child: CustomPaint(
          foregroundPainter: tampilHariIni
              ? _DashedRRectPainter(color: _biru, radius: 8)
              : null,
          child: Container(
            height: 50,
            decoration: BoxDecoration(
              color: warnaIsi,
              borderRadius: BorderRadius.circular(8),
              border: dipilih ? Border.all(color: _biru, width: 2) : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '$hari',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: warnaTeks,
                  ),
                ),
                Text(
                  '${data.masuk}/${data.total}',
                  style: TextStyle(fontSize: 10, color: warnaTeks),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Kartu ringkasan untuk tanggal yang dipilih
  Widget _kartuRingkasan() {
    final data = _dataHari(_terpilih);
    final judul =
        '${_namaHari[_terpilih.weekday - 1]}, ${_terpilih.day} ${_namaBulan[_terpilih.month - 1]} ${_terpilih.year}';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: data == null
          ? Text(judul,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold))
          : Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  judul,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '${data.masuk} dari ${data.total} hadir (${data.persen.round()}%)',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _warnaPersen(data.persen),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _stat(data.hadir, 'Hadir', Icons.check, _hijauTua),
              _stat(data.terlambat, 'Terlambat', Icons.schedule, _ambar),
              _stat(data.izin, 'Izin', Icons.description_outlined, _biru),
              _stat(data.alpa, 'Alpa', Icons.close, _merah),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: OutlinedButton(
              onPressed: () {
                if (widget.onLihatDaftarSiswa != null) {
                  widget.onLihatDaftarSiswa!(_terpilih);
                } else {
                  _snack('Daftar siswa belum dibuat');
                }
              },
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: _biru),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Lihat Daftar Siswa Hari Itu',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: _biru,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(int angka, String label, IconData ikon, Color warna) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$angka',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.bold,
            color: warna,
          ),
        ),
        const SizedBox(height: 2),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(ikon, size: 12, color: warna),
            const SizedBox(width: 3),
            Text(label, style: TextStyle(fontSize: 12, color: warna)),
          ],
        ),
      ],
    );
  }

  // ---------- Tab: Per Siswa ----------
  Widget _daftarPerSiswa() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            'Rekap ${_namaBulan[_bulan.month - 1]} ${_bulan.year}',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Colors.black54,
              letterSpacing: 0.5,
            ),
          ),
        ),
        for (final s in _daftarSiswa) ...[
          _kartuSiswa(s),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _kartuSiswa(_SiswaRekap s) {
    final r = s.rekap;
    final inisial = s.nama
        .split(' ')
        .where((e) => e.isNotEmpty)
        .take(2)
        .map((e) => e[0].toUpperCase())
        .join();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: Color(0xFFEBF3FF),
              shape: BoxShape.circle,
            ),
            child: Text(
              inisial,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: _biru,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.nama,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'NIS ${s.nis}',
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
                const SizedBox(height: 4),
                Text(
                  'Hadir ${r.hadir} · Terlambat ${r.terlambat} · Izin ${r.izin} · Alpa ${r.alpa}',
                  style: const TextStyle(fontSize: 11, color: Colors.black45),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: _warnaIsi(r.persen),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '${r.persen.round()}%',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: _warnaTeks(r.persen),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Garis tepi putus-putus untuk penanda "Hari ini"
class _DashedRRectPainter extends CustomPainter {
  final Color color;
  final double radius;

  const _DashedRRectPainter({required this.color, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(1, 1, size.width - 2, size.height - 2),
          Radius.circular(radius),
        ),
      );

    const dash = 4.0;
    const gap = 3.0;
    for (final metric in path.computeMetrics()) {
      double jarak = 0;
      while (jarak < metric.length) {
        canvas.drawPath(metric.extractPath(jarak, jarak + dash), paint);
        jarak += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}