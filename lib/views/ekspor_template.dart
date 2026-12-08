import 'package:flutter/material.dart';
import 'dart:typed_data';
import 'package:excel/excel.dart' as xl;
import 'package:pdf/pdf.dart' as pdf;
import 'package:pdf/widgets.dart' as pw;
import 'data_master_page.dart';
import 'rekap_page.dart' show RekapPage;
import 'logo_siap.dart';
import 'admin_tools.dart' show HasilAbsenPage, ImporCsvPage;
import 'unduh_stub.dart' if (dart.library.js_interop) 'unduh_web.dart';

const _bg = Color(0xFFF1F3F9);
const _line = Color(0xFFE3E7EF);
const _text = Color(0xFF1B2030);
const _muted = Color(0xFF6B7385);
const _blue = Color(0xFF1D5FD8);
const _blueSoft = Color(0xFFE6EFFC);
const _warnBg = Color(0xFFFDF3E1);
const _warnFg = Color(0xFF8A5A00);
const _okBg = Color(0xFFE4F6EA);
const _okFg = Color(0xFF1E7B45);

const _semuaEntity = [
  kSiswa,
  kGuru,
  kKelas,
  kTahunAjaran,
  kJamAbsen,
  kHariLibur,
  kAkun,
];

InputDecoration _dec([String? hint]) {
  OutlineInputBorder b(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: c));
  return InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: Colors.white,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
    enabledBorder: b(_line),
    disabledBorder: b(_line),
    focusedBorder: b(_blue),
  );
}

class EksporTemplatePage extends StatefulWidget {
  const EksporTemplatePage({super.key});

  @override
  State<EksporTemplatePage> createState() => _EksporTemplatePageState();
}

class _EksporTemplatePageState extends State<EksporTemplatePage> {
  // ---- state ekspor
  DataEntity _ent = kSiswa;
  String _kelas = 'Semua kelas';
  String _status = 'Aktif dan nonaktif';
  String _format = 'xlsx';
  late Set<String> _kolom = _ent.fields.map((f) => f.label).toSet();
  String? _hasilFile;
  Uint8List? _hasilBytes;
  String _hasilMime = '';

  // ---- state template
  DataEntity _tplEnt = kSiswa;
  String _tplFormat = 'xlsx';

  bool get _adaKelas => _ent.fields.any((f) => f.label == 'Kelas');
  bool get _adaStatus => _ent.fields.any((f) => f.label == 'Status');

  List<Map<String, String>> get _rows {
    return DataStore.of(_ent.key).where((m) {
      if (_adaKelas && _kelas != 'Semua kelas' && m['Kelas'] != _kelas) return false;
      if (_adaStatus && _status != 'Aktif dan nonaktif' && m['Status'] != _status) {
        return false;
      }
      return true;
    }).toList();
  }

  String _esc(String s) => '"${s.replaceAll('"', '""')}"';
  String _slug(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');

  void _ganti(DataEntity e) => setState(() {
    _ent = e;
    _kelas = 'Semua kelas';
    _status = 'Aktif dan nonaktif';
    _kolom = e.fields.map((f) => f.label).toSet();
    _hasilFile = null;
  });

  void _reset() => setState(() {
    _kelas = 'Semua kelas';
    _status = 'Aktif dan nonaktif';
    _kolom = _ent.fields.map((f) => f.label).toSet();
    _hasilFile = null;
  });

  void _pesan(String t) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  static const _mimeXlsx =
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

  String _tanggal() {
    final n = DateTime.now();
    String d(int v) => v.toString().padLeft(2, '0');
    return '${n.year}${d(n.month)}${d(n.day)}';
  }

  /// Membuat file .xlsx. [petunjuk] (opsional) menjadi lembar kedua.
  Uint8List _buatXlsx(String lembar, List<String> header, List<List<String>> baris,
      {List<List<String>>? petunjuk}) {
    // Nama lembar Excel maksimal 31 karakter dan tidak boleh memuat / \\ * ? : [ ]
    lembar = lembar.replaceAll(RegExp(r'[\\/*?:\[\]]'), '-');
    if (lembar.length > 31) lembar = lembar.substring(0, 31);
    final ex = xl.Excel.createExcel();
    ex.rename('Sheet1', lembar);
    final s = ex[lembar];
    s.appendRow([for (final h in header) xl.TextCellValue(h)]);
    for (var i = 0; i < header.length; i++) {
      s
          .cell(xl.CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0))
          .cellStyle = xl.CellStyle(bold: true);
      s.setColumnWidth(i, 24);
    }
    for (final r in baris) {
      s.appendRow([for (final v in r) xl.TextCellValue(v)]);
    }
    if (petunjuk != null) {
      final p = ex['Petunjuk'];
      for (var i = 0; i < petunjuk.length; i++) {
        p.appendRow([for (final v in petunjuk[i]) xl.TextCellValue(v)]);
      }
      for (var i = 0; i < 3; i++) {
        p
            .cell(xl.CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0))
            .cellStyle = xl.CellStyle(bold: true);
        p.setColumnWidth(i, 30);
      }
    }
    ex.setDefaultSheet(lembar);
    return Uint8List.fromList(ex.encode()!);
  }

  List<int> _utf8(String s) => s.runes.expand(_enc).toList();

  Iterable<int> _enc(int c) {
    if (c < 0x80) return [c];
    if (c < 0x800) return [0xC0 | (c >> 6), 0x80 | (c & 0x3F)];
    if (c < 0x10000) {
      return [0xE0 | (c >> 12), 0x80 | ((c >> 6) & 0x3F), 0x80 | (c & 0x3F)];
    }
    return [
      0xF0 | (c >> 18),
      0x80 | ((c >> 12) & 0x3F),
      0x80 | ((c >> 6) & 0x3F),
      0x80 | (c & 0x3F),
    ];
  }

  /// Membuat file PDF berisi tabel data.
  Future<Uint8List> _buatPdf(
      String judul, List<String> header, List<List<String>> baris) async {
    final n = DateTime.now();
    String d(int v) => v.toString().padLeft(2, '0');
    final cetak = '${d(n.day)}/${d(n.month)}/${n.year} ${d(n.hour)}:${d(n.minute)}';
    final doc = pw.Document();
    doc.addPage(pw.MultiPage(
      pageFormat: header.length > 5 ? pdf.PdfPageFormat.a4.landscape : pdf.PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(28),
      header: (c) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Text('SMK Negeri 1 Talaud',
            style: pw.TextStyle(fontSize: 9, color: pdf.PdfColors.grey700)),
        pw.SizedBox(height: 2),
        pw.Text(judul, style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 2),
        pw.Text('Dicetak: $cetak  |  Jumlah data: ${baris.length}',
            style: pw.TextStyle(fontSize: 8, color: pdf.PdfColors.grey700)),
        pw.SizedBox(height: 10),
      ]),
      footer: (c) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text('Halaman ${c.pageNumber} dari ${c.pagesCount}',
            style: pw.TextStyle(fontSize: 8, color: pdf.PdfColors.grey700)),
      ),
      build: (c) => [
        if (baris.isEmpty)
          pw.Text('Tidak ada data.', style: const pw.TextStyle(fontSize: 10))
        else
          pw.TableHelper.fromTextArray(
            headers: header,
            data: baris,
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
    return doc.save();
  }

  void _simpan(String nama, Uint8List bytes, String mime) {
    try {
      simpanFile(nama, bytes, mime); // langsung ke folder Download browser
    } catch (_) {
      _pesan('Unduhan langsung hanya tersedia di versi web.');
    }
  }

  Future<void> _ekspor() async {
    if (_kolom.isEmpty) return _pesan('Pilih minimal satu kolom.');
    final kolom =
    _ent.fields.where((f) => _kolom.contains(f.label)).map((f) => f.label).toList();
    final baris = [
      for (final m in _rows) [for (final k in kolom) m[k] ?? ''],
    ];
    final nama = 'data_${_slug(_ent.key)}_${_tanggal()}.$_format';
    final mime = {
      'xlsx': _mimeXlsx,
      'csv': 'text/csv;charset=utf-8',
      'pdf': 'application/pdf',
    }[_format]!;
    final Uint8List bytes;
    if (_format == 'xlsx') {
      bytes = _buatXlsx(_ent.title, kolom, baris);
    } else if (_format == 'pdf') {
      bytes = await _buatPdf(_ent.title, kolom, baris);
    } else {
      bytes = Uint8List.fromList(_utf8('\uFEFF${kolom.map(_esc).join(',')}\n'
          '${baris.map((r) => r.map(_esc).join(',')).join('\n')}'));
    }
    _simpan(nama, bytes, mime);
    DataStore.catat('Mengekspor ${_ent.noun} (${baris.length} baris)',
        jenis: 'Impor/ekspor');
    if (!mounted) return;
    setState(() {
      _hasilFile = nama;
      _hasilBytes = bytes;
      _hasilMime = mime;
    });
  }

  void _unduhHasil() {
    if (_hasilBytes == null || _hasilFile == null) return;
    _simpan(_hasilFile!, _hasilBytes!, _hasilMime);
  }

  String _contoh(DataField f) {
    if (f.hint != null) return f.hint!;
    if (f.type == FieldType.dropdown && f.options.isNotEmpty) return f.options.first;
    if (f.type == FieldType.date) return 'dd/mm/yyyy';
    if (f.type == FieldType.time) return 'jj:mm';
    return '[${f.label}]';
  }

  Future<void> _unduhTemplate() async {
    final header = _tplEnt.fields.map((f) => f.label).toList();
    final contoh = [for (final f in _tplEnt.fields) _contoh(f)];
    final xlsx = _tplFormat == 'xlsx';
    final nama = 'template_${_slug(_tplEnt.key)}.${xlsx ? 'xlsx' : 'csv'}';
    final Uint8List bytes;
    if (xlsx) {
      bytes = _buatXlsx('Data', header, [contoh], petunjuk: [
        ['Kolom', 'Wajib', 'Contoh isian'],
        for (final f in _tplEnt.fields) [f.label, 'Ya', _contoh(f)],
      ]);
    } else {
      bytes = Uint8List.fromList(_utf8('\uFEFF${header.map(_esc).join(',')}\n'
          '${contoh.map(_esc).join(',')}\n'));
    }
    _simpan(nama, bytes, xlsx ? _mimeXlsx : 'text/csv;charset=utf-8');
    DataStore.catat('Mengunduh template ${_tplEnt.noun}', jenis: 'Impor/ekspor');
    if (!mounted) return;
    _pesan('Template $nama diunduh.');
  }

  // ============================================================ BUILD
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: Row(children: [
        const _Sidebar(),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                InkWell(
                  onTap: () => Navigator.pop(context),
                  child: const Text('Data Master',
                      style: TextStyle(fontSize: 10, color: _blue)),
                ),
                const Text(' / Ekspor dan Template',
                    style: TextStyle(fontSize: 10, color: _muted)),
              ]),
              const SizedBox(height: 4),
              const Text('Ekspor Data dan Unduh Template',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: _text)),
              const SizedBox(height: 18),
              LayoutBuilder(builder: (context, c) {
                final lebar = c.maxWidth >= 900;
                final kiri = _kartuEkspor();
                final kanan = _kartuTemplate();
                return lebar
                    ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: kiri),
                  const SizedBox(width: 16),
                  Expanded(child: kanan),
                ])
                    : Column(children: [kiri, const SizedBox(height: 16), kanan]);
              }),
            ]),
          ),
        ),
      ]),
    );
  }

  // ============================================================ KARTU EKSPOR
  Widget _kartuEkspor() {
    final kelasOpsi = ['Semua kelas', ...kDaftarKelas];
    const statusOpsi = ['Aktif dan nonaktif', 'Aktif', 'Nonaktif'];
    return _Kartu(
      judul: 'Ekspor Data',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _label('Jenis data *'),
        _dropdown<DataEntity>(_ent, _semuaEntity, (e) => e.title, (e) => _ganti(e!)),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _label('Kelas'),
              _dropdown<String>(_kelas, kelasOpsi, (s) => s,
                  _adaKelas ? (v) => setState(() => _kelas = v!) : null),
            ]),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _label('Status'),
              _dropdown<String>(_status, statusOpsi, (s) => s,
                  _adaStatus ? (v) => setState(() => _status = v!) : null),
            ]),
          ),
        ]),
        const SizedBox(height: 12),
        _label('Format file *'),
        Row(children: [
          for (final f in const [
            ['xlsx', 'Excel (.xlsx)'],
            ['csv', 'CSV (.csv)'],
            ['pdf', 'PDF'],
          ])
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(right: 8),
                child: _radioTile(f[1], _format == f[0], () => setState(() => _format = f[0])),
              ),
            ),
        ]),
        const SizedBox(height: 12),
        _label('Kolom yang diekspor'),
        Wrap(spacing: 18, runSpacing: 4, children: [
          for (final f in _ent.fields)
            InkWell(
              onTap: () => setState(() =>
              _kolom.contains(f.label) ? _kolom.remove(f.label) : _kolom.add(f.label)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Checkbox(
                  value: _kolom.contains(f.label),
                  activeColor: _blue,
                  visualDensity: VisualDensity.compact,
                  onChanged: (v) => setState(
                          () => v == true ? _kolom.add(f.label) : _kolom.remove(f.label)),
                ),
                Text(f.label, style: const TextStyle(fontSize: 11, color: _text)),
              ]),
            ),
        ]),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: _warnBg, borderRadius: BorderRadius.circular(8)),
          child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.lock_outline, size: 14, color: _warnFg),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'File berisi data pribadi. Penyimpanan dan pembagiannya mengikuti '
                    'kebijakan privasi sekolah. Ekspor dicatat di log aktivitas.',
                style: TextStyle(fontSize: 10, color: _warnFg),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
            child: Text('${_rows.length} data akan diekspor',
                style: const TextStyle(fontSize: 10, color: _muted)),
          ),
          _Tombol('Batal', onTap: _reset),
          const SizedBox(width: 8),
          _Tombol('Ekspor Data', primary: true, onTap: _ekspor),
        ]),
        if (_hasilFile != null) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(color: _okBg, borderRadius: BorderRadius.circular(8)),
            child: Row(children: [
              Expanded(
                child: Text('✓ File terunduh: $_hasilFile',
                    style: const TextStyle(
                        fontSize: 11, fontWeight: FontWeight.w600, color: _okFg)),
              ),
              InkWell(
                onTap: _unduhHasil,
                child: const Text('Unduh lagi',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: _okFg,
                        decoration: TextDecoration.underline)),
              ),
            ]),
          ),
        ],
      ]),
    );
  }

  // ============================================================ KARTU TEMPLATE
  Widget _kartuTemplate() {
    return _Kartu(
      judul: 'Unduh Template',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _label('Template untuk *'),
        _dropdown<DataEntity>(
            _tplEnt, _semuaEntity, (e) => e.title, (e) => setState(() => _tplEnt = e!)),
        const SizedBox(height: 12),
        _label('Format file *'),
        Row(children: [
          for (final f in const [
            ['xlsx', 'Excel (.xlsx)'],
            ['csv', 'CSV (.csv)'],
          ])
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(right: 8),
                child: _radioTile(
                    f[1], _tplFormat == f[0], () => setState(() => _tplFormat = f[0])),
              ),
            ),
        ]),
        const SizedBox(height: 12),
        _label('Kolom pada template'),
        Container(
          decoration: BoxDecoration(
              border: Border.all(color: _line), borderRadius: BorderRadius.circular(8)),
          child: Column(children: [
            _barisTabel('Kolom', 'Wajib', 'Contoh isian', header: true),
            for (final f in _tplEnt.fields) _barisTabel(f.label, 'Ya', _contoh(f), wajib: true),
          ]),
        ),
        const SizedBox(height: 10),
        for (final t in const [
          'Jangan ubah nama kolom pada baris pertama.',
          'Satu baris untuk satu data. Hapus baris contoh sebelum mengunggah.',
          'Template berisi lembar Petunjuk yang menjelaskan tiap kolom.',
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 3),
            child: Text('•  $t', style: const TextStyle(fontSize: 10, color: _muted)),
          ),
        const SizedBox(height: 12),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          _Tombol('Lanjut ke Impor',
              outlineBlue: true,
              onTap: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => const ImporCsvPage()))),
          const SizedBox(width: 8),
          _Tombol('Unduh Template', primary: true, onTap: _unduhTemplate),
        ]),
      ]),
    );
  }

  // ============================================================ KOMPONEN KECIL
  Widget _label(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(t, style: const TextStyle(fontSize: 10, color: _muted)),
  );

  Widget _dropdown<T>(
      T value, List<T> items, String Function(T) nama, ValueChanged<T?>? onChanged) {
    return DropdownButtonFormField<T>(
      // ignore: deprecated_member_use
      value: value,
      isExpanded: true,
      style: const TextStyle(fontSize: 12, color: _text),
      decoration: _dec(),
      items: [for (final i in items) DropdownMenuItem(value: i, child: Text(nama(i)))],
      onChanged: onChanged,
    );
  }

  Widget _radioTile(String label, bool aktif, VoidCallback onTap) => InkWell(
    borderRadius: BorderRadius.circular(8),
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: aktif ? _blueSoft : Colors.white,
        border: Border.all(color: aktif ? _blue : _line, width: aktif ? 1.4 : 1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(children: [
        Icon(aktif ? Icons.radio_button_checked : Icons.radio_button_unchecked,
            size: 15, color: aktif ? _blue : _muted),
        const SizedBox(width: 6),
        Flexible(
          child: Text(label,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: _text)),
        ),
      ]),
    ),
  );

  Widget _barisTabel(String a, String b, String c,
      {bool header = false, bool wajib = false}) {
    final s = TextStyle(
        fontSize: 10,
        fontWeight: header ? FontWeight.w500 : FontWeight.w400,
        color: header ? _muted : _text);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: header ? const Color(0xFFF6F7FB) : Colors.white,
        border: header ? null : const Border(top: BorderSide(color: _line, width: 0.6)),
      ),
      child: Row(children: [
        Expanded(flex: 3, child: Text(a, style: s.copyWith(fontWeight: FontWeight.w600))),
        Expanded(
            flex: 2,
            child: Text(b,
                style: s.copyWith(color: header ? _muted : (wajib ? Colors.red : _muted)))),
        Expanded(flex: 4, child: Text(c, style: s)),
      ]),
    );
  }
}

class _Kartu extends StatelessWidget {
  final String judul;
  final Widget child;
  const _Kartu({required this.judul, required this.child});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration:
    BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(judul,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _text)),
      const SizedBox(height: 14),
      child,
    ]),
  );
}

class _Tombol extends StatelessWidget {
  final String label;
  final bool primary;
  final bool outlineBlue;
  final VoidCallback onTap;
  const _Tombol(this.label,
      {this.primary = false, this.outlineBlue = false, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final fg = primary ? Colors.white : (outlineBlue ? _blue : _text);
    return Material(
      color: primary ? _blue : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: primary || outlineBlue ? _blue : _line),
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
      _nav('Data Master', Icons.storage_outlined, active: true),
      _nav('Hasil Absen', Icons.photo_camera_outlined,
          onTap: () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => const HasilAbsenPage()))),
      _nav('Rekap', Icons.bar_chart,
          onTap: () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => const RekapPage()))),
    ]),
  );
}