import 'dart:math' as math;
import 'dart:typed_data';
import 'package:excel/excel.dart' as xl;
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart' as pdf;
import 'package:pdf/widgets.dart' as pw;
import 'admin_tools.dart' show HasilAbsenPage;
import 'data_master_page.dart';
import 'logo_siap.dart';
import 'ekspor_template.dart' show EksporTemplatePage;
import 'unduh_stub.dart' if (dart.library.js_interop) 'unduh_web.dart';

const _bg = Color(0xFFF1F3F9);
const _line = Color(0xFFE3E7EF);
const _text = Color(0xFF1B2030);
const _muted = Color(0xFF6B7385);
const _blue = Color(0xFF1D5FD8);
const _blueSoft = Color(0xFFE6EFFC);
const _amber = Color(0xFF8A5A00);
const _amberSoft = Color(0xFFFDF3E1);
const _gray = Color(0xFF9AA3B5);
const _red = Color(0xFFD92D20);

// ============================================================ PENGATURAN DATA
// Nama kolom pada data absensi (DataStore.of('absensi')).
// Sesuaikan jika di admin_tools.dart nama kolomnya berbeda.
const _kTanggal = 'Tanggal'; // format dd/mm/yyyy
const _kKelas = 'Kelas';
const _kStatus = 'Status'; // Hadir, Terlambat, Izin, Sakit, Tidak hadir
const _kNama = 'Nama';

bool _perluVerifikasi(Map<String, String> m) =>
    (m[_kStatus] ?? '').toLowerCase().contains('verifikasi');

bool _mencurigakan(Map<String, String> m) =>
    m['Mencurigakan'] == 'Ya' ||
        (m[_kStatus] ?? '').toLowerCase().contains('curiga');

bool _dikoreksi(Map<String, String> m) =>
    m['Dikoreksi'] == 'Ya' || ((m['Koreksi'] ?? '').isNotEmpty && m['Koreksi'] != '-');

const _bln = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

DateTime? _parseTgl(String? s) {
  if (s == null) return null;
  final t = s.trim();
  final a = t.split('/');
  if (a.length == 3) {
    final d = int.tryParse(a[0]);
    final m = int.tryParse(a[1]);
    final y = int.tryParse(a[2].split(' ').first);
    if (d != null && m != null && y != null) return DateTime(y, m, d);
  }
  final iso = DateTime.tryParse(t);
  return iso == null ? null : DateTime(iso.year, iso.month, iso.day);
}

String _tgl(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
String _dm(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';

class _Hitung {
  int hadir = 0, terlambat = 0, izin = 0, sakit = 0, alpa = 0;

  void tambah(String status) {
    final s = status.toLowerCase().trim();
    if (s.contains('tidak') || s.contains('alpa') || s.contains('alfa')) {
      alpa++;
    } else if (s.contains('terlambat') || s.contains('telat')) {
      terlambat++;
    } else if (s.contains('izin')) {
      izin++;
    } else if (s.contains('sakit')) {
      sakit++;
    } else if (s.contains('hadir')) {
      hadir++;
    }
  }

  int get total => hadir + terlambat + izin + sakit + alpa;
  // Hadir tepat waktu dan terlambat sama-sama dihitung hadir.
  double get persen => total == 0 ? 0 : (hadir + terlambat) * 100 / total;
  String get persenTeks => total == 0 ? '-' : '${persen.toStringAsFixed(1)}%';
}

class _Bucket {
  final String label;
  final _Hitung h;
  _Bucket(this.label, this.h);
}

// ============================================================ HALAMAN
class RekapPage extends StatefulWidget {
  const RekapPage({super.key});

  @override
  State<RekapPage> createState() => _RekapPageState();
}

class _RekapPageState extends State<RekapPage> {
  static const _tabs = ['Harian', 'Mingguan', 'Bulanan', 'Semester'];
  static const _mimeXlsx =
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

  int _tab = 0;
  DateTimeRange? _rentang;
  String _kelas = 'Semua';
  String _tahun = 'Semua';

  // ---------------------------------------------------------- data
  List<Map<String, String>> get _absensi => DataStore.of('absensi');

  DateTimeRange? _rangeTahun() {
    if (_tahun == 'Semua') return null;
    DateTime? a;
    DateTime? b;
    for (final t in DataStore.of('tahun_ajaran')) {
      if (t['Tahun Ajaran'] != _tahun) continue;
      final s = _parseTgl(t['Tanggal Mulai']);
      final e = _parseTgl(t['Tanggal Selesai']);
      if (s != null && (a == null || s.isBefore(a))) a = s;
      if (e != null && (b == null || e.isAfter(b))) b = e;
    }
    return (a != null && b != null) ? DateTimeRange(start: a, end: b) : null;
  }

  /// Prioritas: rentang manual > tahun ajaran > mengikuti tab.
  DateTimeRange get _range {
    if (_rentang != null) return _rentang!;
    final ta = _rangeTahun();
    if (ta != null) return ta;
    final n = DateTime.now();
    final hariIni = DateTime(n.year, n.month, n.day);
    switch (_tab) {
      case 1:
        return DateTimeRange(
            start: DateTime(n.year, n.month, n.day - 6), end: hariIni);
      case 2:
        return DateTimeRange(start: DateTime(n.year, n.month, 1), end: hariIni);
      case 3:
        return DateTimeRange(start: DateTime(n.year, n.month - 5, 1), end: hariIni);
      default:
        return DateTimeRange(start: hariIni, end: hariIni);
    }
  }

  List<Map<String, String>> _ambil(DateTime s, DateTime e) {
    return _absensi.where((m) {
      if (_kelas != 'Semua' && (m[_kKelas] ?? '').trim() != _kelas) return false;
      final d = _parseTgl(m[_kTanggal]);
      if (d == null) return false;
      return !d.isBefore(s) && !d.isAfter(e);
    }).toList();
  }

  List<String> _daftarKelas() {
    final set = <String>{};
    final dariData = DataStore.of('kelas')
        .map((e) => (e['Nama Kelas'] ?? '').trim())
        .where((e) => e.isNotEmpty)
        .toList();
    set.addAll(dariData.isEmpty ? kDaftarKelas : dariData);
    for (final m in _absensi) {
      final c = (m[_kKelas] ?? '').trim();
      if (c.isNotEmpty) set.add(c);
    }
    return set.toList()..sort();
  }

  List<String> _daftarTahun() {
    final set = <String>{};
    for (final t in DataStore.of('tahun_ajaran')) {
      final v = (t['Tahun Ajaran'] ?? '').trim();
      if (v.isNotEmpty) set.add(v);
    }
    return ['Semua', ...(set.toList()..sort())];
  }

  _Hitung _hitung(Iterable<Map<String, String>> rows) {
    final h = _Hitung();
    for (final m in rows) {
      h.tambah(m[_kStatus] ?? '');
    }
    return h;
  }

  List<_Bucket> _buckets() {
    final end = _range.end;
    final out = <_Bucket>[];
    for (var i = 5; i >= 0; i--) {
      DateTime s;
      DateTime e;
      String label;
      if (_tab == 0) {
        s = e = DateTime(end.year, end.month, end.day - i);
        label = _dm(s);
      } else if (_tab == 1) {
        e = DateTime(end.year, end.month, end.day - 7 * i);
        s = DateTime(e.year, e.month, e.day - 6);
        label = _dm(s);
      } else {
        s = DateTime(end.year, end.month - i, 1);
        e = DateTime(s.year, s.month + 1, 0);
        label = _bln[s.month - 1];
      }
      out.add(_Bucket(label, _hitung(_ambil(s, e))));
    }
    return out;
  }

  List<String> get _header =>
      const ['Kelas', 'Hadir', 'Terlambat', 'Izin', 'Sakit', 'Tidak hadir', '% Hadir'];

  /// Baris tabel rekap per kelas (sesuai filter yang aktif).
  List<MapEntry<String, _Hitung>> _perKelas(List<Map<String, String>> rows) {
    final kelas = _kelas == 'Semua' ? _daftarKelas() : [_kelas];
    return [
      for (final k in kelas)
        MapEntry(k, _hitung(rows.where((m) => (m[_kKelas] ?? '').trim() == k))),
    ];
  }

  // ---------------------------------------------------------- aksi
  void _pesan(String t) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  void _simpan(String nama, Uint8List bytes, String mime) {
    try {
      simpanFile(nama, bytes, mime);
    } catch (_) {
      _pesan('Unduhan langsung hanya tersedia di versi web.');
    }
  }

  String _tanggalFile() {
    final n = DateTime.now();
    String d(int v) => v.toString().padLeft(2, '0');
    return '${n.year}${d(n.month)}${d(n.day)}';
  }

  Future<void> _pilihRentang() async {
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDateRange: _range,
    );
    if (r != null) setState(() => _rentang = r);
  }

  Future<void> _excel() async {
    final rows = _ambil(_range.start, _range.end);
    final data = _perKelas(rows);
    final total = _hitung(rows);
    final ex = xl.Excel.createExcel();
    ex.rename('Sheet1', 'Rekap Absensi');
    final s = ex['Rekap Absensi'];
    final tebal = xl.CellStyle(bold: true);
    s.appendRow([xl.TextCellValue('Rekap Absensi')]);
    s.appendRow([xl.TextCellValue('Periode: ${_tgl(_range.start)} - ${_tgl(_range.end)}')]);
    s.appendRow([xl.TextCellValue('Kelas: $_kelas')]);
    s.appendRow([xl.TextCellValue('')]);
    s.appendRow([for (final h in _header) xl.TextCellValue(h)]);
    for (var i = 0; i < _header.length; i++) {
      s.cell(xl.CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 4)).cellStyle = tebal;
      s.setColumnWidth(i, i == 0 ? 22 : 14);
    }
    s.cell(xl.CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0)).cellStyle = tebal;
    void baris(String nama, _Hitung h) => s.appendRow([
      xl.TextCellValue(nama),
      xl.IntCellValue(h.hadir),
      xl.IntCellValue(h.terlambat),
      xl.IntCellValue(h.izin),
      xl.IntCellValue(h.sakit),
      xl.IntCellValue(h.alpa),
      xl.TextCellValue(h.persenTeks),
    ]);
    for (final e in data) {
      baris(e.key, e.value);
    }
    baris('Total', total);
    final bytes = Uint8List.fromList(ex.encode()!);
    _simpan('rekap_absensi_${_tanggalFile()}.xlsx', bytes, _mimeXlsx);
    DataStore.catat('Mengekspor rekap absensi (xlsx)', jenis: 'Impor/ekspor');
    if (mounted) _pesan('Rekap Excel diunduh.');
  }

  Future<void> _pdf() async {
    final rows = _ambil(_range.start, _range.end);
    final data = _perKelas(rows);
    final total = _hitung(rows);
    final doc = pw.Document();
    doc.addPage(pw.MultiPage(
      pageFormat: pdf.PdfPageFormat.a4.landscape,
      margin: const pw.EdgeInsets.all(28),
      header: (c) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Text('SMK Negeri 1 Talaud',
            style: pw.TextStyle(fontSize: 9, color: pdf.PdfColors.grey700)),
        pw.SizedBox(height: 2),
        pw.Text('Rekap Absensi',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 2),
        pw.Text(
            'Periode: ${_tgl(_range.start)} - ${_tgl(_range.end)}  |  Kelas: $_kelas',
            style: pw.TextStyle(fontSize: 8, color: pdf.PdfColors.grey700)),
        pw.SizedBox(height: 10),
      ]),
      footer: (c) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text('Halaman ${c.pageNumber} dari ${c.pagesCount}',
            style: pw.TextStyle(fontSize: 8, color: pdf.PdfColors.grey700)),
      ),
      build: (c) => [
        pw.TableHelper.fromTextArray(
          headers: _header,
          data: [
            for (final e in data)
              [
                e.key,
                '${e.value.hadir}',
                '${e.value.terlambat}',
                '${e.value.izin}',
                '${e.value.sakit}',
                '${e.value.alpa}',
                e.value.persenTeks,
              ],
            [
              'Total',
              '${total.hadir}',
              '${total.terlambat}',
              '${total.izin}',
              '${total.sakit}',
              '${total.alpa}',
              total.persenTeks,
            ],
          ],
          headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
          cellStyle: const pw.TextStyle(fontSize: 9),
          headerDecoration: const pw.BoxDecoration(color: pdf.PdfColor.fromInt(0xFFE6EFFC)),
          border: pw.TableBorder.all(color: pdf.PdfColors.grey400, width: 0.4),
          cellAlignment: pw.Alignment.centerLeft,
          headerAlignment: pw.Alignment.centerLeft,
          cellPadding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 4),
        ),
      ],
    ));
    final bytes = await doc.save();
    _simpan('rekap_absensi_${_tanggalFile()}.pdf', bytes, 'application/pdf');
    DataStore.catat('Mengekspor rekap absensi (pdf)', jenis: 'Impor/ekspor');
    if (mounted) _pesan('Rekap PDF diunduh.');
  }

  void _detailKelas(String kelas) {
    final rows = _absensi.where((m) {
      if ((m[_kKelas] ?? '').trim() != kelas) return false;
      final d = _parseTgl(m[_kTanggal]);
      return d != null && !d.isBefore(_range.start) && !d.isAfter(_range.end);
    });
    final perSiswa = <String, _Hitung>{};
    for (final m in rows) {
      perSiswa.putIfAbsent((m[_kNama] ?? '-').trim(), () => _Hitung()).tambah(m[_kStatus] ?? '');
    }
    final nama = perSiswa.keys.toList()..sort();
    showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Rekap siswa - $kelas', style: const TextStyle(fontSize: 15)),
        content: SizedBox(
          width: 640,
          child: nama.isEmpty
              ? const Text('Belum ada data absensi pada periode ini.',
              style: TextStyle(fontSize: 12, color: _muted))
              : SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SingleChildScrollView(
              child: DataTable(
                headingRowHeight: 38,
                dataRowMinHeight: 38,
                dataRowMaxHeight: 38,
                headingTextStyle: const TextStyle(
                    fontSize: 11, fontWeight: FontWeight.w700, color: _muted),
                dataTextStyle: const TextStyle(fontSize: 11, color: _text),
                columns: const [
                  DataColumn(label: Text('Nama')),
                  DataColumn(label: Text('Hadir')),
                  DataColumn(label: Text('Terlambat')),
                  DataColumn(label: Text('Izin')),
                  DataColumn(label: Text('Sakit')),
                  DataColumn(label: Text('Tidak hadir')),
                ],
                rows: [
                  for (final n in nama)
                    DataRow(cells: [
                      DataCell(Text(n)),
                      DataCell(Text('${perSiswa[n]!.hadir}')),
                      DataCell(Text('${perSiswa[n]!.terlambat}')),
                      DataCell(Text('${perSiswa[n]!.izin}')),
                      DataCell(Text('${perSiswa[n]!.sakit}')),
                      DataCell(Text('${perSiswa[n]!.alpa}')),
                    ]),
                ],
              ),
            ),
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Tutup'))],
      ),
    );
  }

  void _keHasilAbsen() => Navigator.push(
      context, MaterialPageRoute(builder: (_) => const HasilAbsenPage()));

  // ---------------------------------------------------------- build
  @override
  Widget build(BuildContext context) {
    final rows = _ambil(_range.start, _range.end);
    final total = _hitung(rows);
    return Scaffold(
      backgroundColor: _bg,
      body: Row(children: [
        const _Sidebar(),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _header2(),
              const SizedBox(height: 16),
              _filter(),
              const SizedBox(height: 16),
              _statistik(total),
              const SizedBox(height: 16),
              LayoutBuilder(builder: (context, c) {
                final tren = _kartuTren();
                final tinjau = _kartuTinjau(rows);
                return c.maxWidth >= 900
                    ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(flex: 2, child: tren),
                  const SizedBox(width: 16),
                  Expanded(child: tinjau),
                ])
                    : Column(children: [tren, const SizedBox(height: 16), tinjau]);
              }),
              const SizedBox(height: 16),
              _kartuKelas(rows),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _header2() => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Expanded(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Rekap Absensi',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: _text)),
        SizedBox(height: 2),
        Text('Ringkasan kehadiran per kelas dan periode.',
            style: TextStyle(fontSize: 11, color: _muted)),
      ]),
    ),
    _Tombol('Unduh PDF', outline: true, onTap: _pdf),
    const SizedBox(width: 8),
    _Tombol('Ekspor Excel', primary: true, onTap: _excel),
  ]);

  Widget _pill(String label, {Widget? trailing}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: _line),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Text(label,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: _text)),
      if (trailing != null) ...[const SizedBox(width: 6), trailing],
    ]),
  );

  Widget _menu(String label, String nilai, List<String> opsi, void Function(String) pilih) =>
      PopupMenuButton<String>(
        onSelected: (v) => setState(() => pilih(v)),
        itemBuilder: (_) => [
          for (final o in opsi)
            PopupMenuItem(value: o, child: Text(o, style: const TextStyle(fontSize: 12))),
        ],
        child: _pill('$label: $nilai'),
      );

  Widget _filter() {
    final segmen = Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _line),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < _tabs.length; i++)
          InkWell(
            borderRadius: BorderRadius.circular(6),
            onTap: () => setState(() {
              _tab = i;
              _rentang = null;
            }),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: _tab == i ? _blue : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(_tabs[i],
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: _tab == i ? FontWeight.w600 : FontWeight.w400,
                      color: _tab == i ? Colors.white : _text)),
            ),
          ),
      ]),
    );
    return Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
      segmen,
      InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: _pilihRentang,
        child: _pill(
          'Rentang: ${_tgl(_range.start)} – ${_tgl(_range.end)}',
          trailing: _rentang == null
              ? null
              : InkWell(
            onTap: () => setState(() => _rentang = null),
            child: const Icon(Icons.close, size: 14, color: _muted),
          ),
        ),
      ),
      _menu('Kelas', _kelas, ['Semua', ..._daftarKelas()], (v) => _kelas = v),
      _menu('Tahun ajaran', _tahun, _daftarTahun(), (v) => _tahun = v),
    ]);
  }

  Widget _statistik(_Hitung t) {
    final items = [
      ('Hadir', t.hadir, _blue),
      ('Terlambat', t.terlambat, _amber),
      ('Izin', t.izin, _gray),
      ('Sakit', t.sakit, _gray),
      ('Tidak hadir', t.alpa, _red),
    ];
    return LayoutBuilder(builder: (context, c) {
      const gap = 12.0;
      final cols = c.maxWidth >= 800 ? 5 : (c.maxWidth >= 500 ? 3 : 2);
      final w = (c.maxWidth - gap * (cols - 1)) / cols;
      return Wrap(spacing: gap, runSpacing: gap, children: [
        for (final it in items)
          SizedBox(
            width: w,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                color: Colors.white,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(height: 3, color: it.$3),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${it.$2}',
                          style: const TextStyle(
                              fontSize: 20, fontWeight: FontWeight.w700, color: _text)),
                      Text(it.$1, style: const TextStyle(fontSize: 10, color: _muted)),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
      ]);
    });
  }

  Widget _kartu({required Widget child}) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration:
    BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
    child: child,
  );

  Widget _kartuTren() {
    final b = _buckets();
    final maks = b.map((x) => x.h.total).fold<int>(0, math.max);
    const tinggi = 150.0;

    Widget batang(_Hitung h) {
      final tinggiBar = tinggi * h.total / maks;
      Widget seg(int n, Color c) =>
          n == 0 ? const SizedBox.shrink() : Expanded(flex: n, child: Container(color: c));
      return SizedBox(
        height: tinggiBar,
        child: Column(children: [
          seg(h.alpa, _red),
          seg(h.terlambat, _amber),
          seg(h.izin + h.sakit, _gray),
          seg(h.hadir, _blue),
        ]),
      );
    }

    Widget legend(String t, Color c) => Row(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 8, height: 8, color: c),
      const SizedBox(width: 5),
      Text(t, style: const TextStyle(fontSize: 9, color: _muted)),
    ]);

    return _kartu(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('Tren Kehadiran',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _text)),
          Text('Berdasarkan data absensi', style: TextStyle(fontSize: 9, color: _muted)),
        ]),
        const SizedBox(height: 14),
        if (maks == 0)
          const SizedBox(
            height: tinggi + 22,
            child: Center(
              child: Text('Belum ada data absensi pada periode ini.',
                  style: TextStyle(fontSize: 11, color: _muted)),
            ),
          )
        else
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            for (final x in b)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Column(children: [
                    SizedBox(
                      height: tinggi,
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: x.h.total == 0 ? const SizedBox.shrink() : batang(x.h),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(x.label, style: const TextStyle(fontSize: 9, color: _muted)),
                  ]),
                ),
              ),
          ]),
        const SizedBox(height: 12),
        Wrap(spacing: 14, runSpacing: 4, children: [
          legend('Hadir', _blue),
          legend('Izin/Sakit', _gray),
          legend('Terlambat', _amber),
          legend('Tidak hadir', _red),
        ]),
      ]),
    );
  }

  Widget _kartuTinjau(List<Map<String, String>> rows) {
    Widget baris(String label, int n, Color bg, Color fg, {bool tinjau = true}) => Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Row(children: [
        Expanded(child: Text(label, style: TextStyle(fontSize: 11, color: fg))),
        if (tinjau && n > 0)
          InkWell(
            onTap: _keHasilAbsen,
            child: Text('$n · Tinjau',
                style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: fg,
                    decoration: TextDecoration.underline)),
          )
        else
          Text('$n',
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: fg)),
      ]),
    );

    return _kartu(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Perlu Ditinjau',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _text)),
        const SizedBox(height: 12),
        baris('Transaksi mencurigakan', rows.where(_mencurigakan).length, _amberSoft, _amber),
        baris('Perlu verifikasi', rows.where(_perluVerifikasi).length, _amberSoft, _amber),
        baris('Dikoreksi Admin', rows.where(_dikoreksi).length, _blueSoft, _blue,
            tinjau: false),
      ]),
    );
  }

  Widget _kartuKelas(List<Map<String, String>> rows) {
    final data = _perKelas(rows);
    const head = TextStyle(fontSize: 10, color: _muted);
    const sel = TextStyle(fontSize: 11, color: _text);

    Widget kolom(String t, TextStyle s, {int flex = 1}) =>
        Expanded(flex: flex, child: Text(t, style: s));

    return _kartu(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Rekap per Kelas',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _text)),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, c) => SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: math.max(c.maxWidth, 700),
              child: Column(children: [
                Container(
                  color: const Color(0xFFF6F7FB),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Row(children: [
                    for (final h in _header) kolom(h, head),
                  ]),
                ),
                if (data.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(28),
                    child: Text('Belum ada data kelas.',
                        style: TextStyle(fontSize: 12, color: _muted)),
                  ),
                for (final e in data)
                  InkWell(
                    onTap: () => _detailKelas(e.key),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
                      decoration: const BoxDecoration(
                          border: Border(bottom: BorderSide(color: _line, width: 0.6))),
                      child: Row(children: [
                        kolom(e.key, sel.copyWith(fontWeight: FontWeight.w600)),
                        kolom('${e.value.hadir}', sel),
                        kolom('${e.value.terlambat}', sel),
                        kolom('${e.value.izin}', sel),
                        kolom('${e.value.sakit}', sel),
                        kolom('${e.value.alpa}', sel),
                        kolom(e.value.persenTeks, sel),
                      ]),
                    ),
                  ),
              ]),
            ),
          ),
        ),
        const SizedBox(height: 10),
        const Text('Klik baris kelas untuk membuka rekap per siswa.',
            style: TextStyle(fontSize: 9, color: _muted)),
      ]),
    );
  }
}

// ============================================================ KOMPONEN
class _Tombol extends StatelessWidget {
  final String label;
  final bool primary;
  final bool outline;
  final VoidCallback onTap;
  const _Tombol(this.label, {this.primary = false, this.outline = false, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final fg = primary ? Colors.white : (outline ? _blue : _text);
    return Material(
      color: primary ? _blue : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: primary || outline ? _blue : _line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Text(label,
              style: TextStyle(
                  fontSize: 11,
                  color: fg,
                  fontWeight: primary ? FontWeight.w600 : FontWeight.w500)),
        ),
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar();

  Widget _nav(String label, IconData icon, {bool active = false, VoidCallback? onTap}) {
    final color = active ? _blue : _muted;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: active ? _blueSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Text(label,
              style: TextStyle(
                  fontSize: 11,
                  color: color,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w400)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Container(
    width: 150,
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(right: BorderSide(color: _line)),
    ),
    padding: const EdgeInsets.fromLTRB(10, 16, 10, 10),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const LogoSiap(),
      const SizedBox(height: 18),
      _nav('Dashboard', Icons.dashboard_outlined,
          onTap: () => Navigator.popUntil(context, (r) => r.isFirst)),
      _nav('Data Master', Icons.storage_outlined,
          onTap: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const EksporTemplatePage()))),
      _nav('Hasil Absen', Icons.photo_camera_outlined,
          onTap: () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => const HasilAbsenPage()))),
      _nav('Rekap', Icons.bar_chart, active: true),
    ]),
  );
}