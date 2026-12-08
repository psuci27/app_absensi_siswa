import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'data_master_page.dart';

const _bg = Color(0xFFF1F3F9);
const _line = Color(0xFFE3E7EF);
const _text = Color(0xFF1B2030);
const _muted = Color(0xFF6B7385);
const _blue = Color(0xFF1D5FD8);
const _blueSoft = Color(0xFFE6EFFC);
const _warnBg = Color(0xFFFDF3E1);
const _warnText = Color(0xFF8A5A00);

const kSemuaEntitas = [
  kSiswa,
  kGuru,
  kKelas,
  kTahunAjaran,
  kJamAbsen,
  kHariLibur,
  kAkun,
];

const kStatusAbsen = ['Hadir', 'Tidak hadir', 'Perlu verifikasi'];

// ============================================================ UTILITAS
void _snack(BuildContext c, String t) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(t)));

String _d2(int n) => n.toString().padLeft(2, '0');

String _hariIni() {
  final n = DateTime.now();
  return '${_d2(n.day)}/${_d2(n.month)}/${n.year}';
}

InputDecoration _deco(String label, {String? hint}) {
  OutlineInputBorder b(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: c));
  return InputDecoration(
    labelText: label.isEmpty ? null : label,
    hintText: hint,
    filled: true,
    fillColor: Colors.white,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
    labelStyle: const TextStyle(fontSize: 12, color: _muted),
    hintStyle: const TextStyle(fontSize: 12, color: _muted),
    enabledBorder: b(_line),
    focusedBorder: b(_blue),
    errorBorder: b(Colors.red),
    focusedErrorBorder: b(Colors.red),
  );
}

class _Kartu extends StatelessWidget {
  final Widget child;
  const _Kartu({required this.child});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration:
    BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
    child: child,
  );
}

class _Judul extends StatelessWidget {
  final String title;
  final String subtitle;
  const _Judul(this.title, this.subtitle);

  @override
  Widget build(BuildContext context) => Row(children: [
    InkWell(
      onTap: () => Navigator.pop(context),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: _line),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(Icons.arrow_back, size: 16, color: _text),
      ),
    ),
    const SizedBox(width: 12),
    Expanded(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title,
            style: const TextStyle(
                fontSize: 16, fontWeight: FontWeight.w700, color: _text)),
        Text(subtitle, style: const TextStyle(fontSize: 10, color: _muted)),
      ]),
    ),
  ]);
}

Widget _pil(String teks, Color bg, Color fg) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
  decoration:
  BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
  child: Text(teks,
      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: fg)),
);

Widget _pilStatus(String s) {
  switch (s) {
    case 'Hadir':
      return _pil(s, const Color(0xFFE4F6EA), const Color(0xFF1E7B45));
    case 'Tidak hadir':
      return _pil(s, const Color(0xFFFDE8E8), const Color(0xFFB42318));
    default:
      return _pil(s, _warnBg, _warnText);
  }
}

// ============================================================ CSV
String _esc(String s) => (s.contains(',') || s.contains('"') || s.contains('\n'))
    ? '"${s.replaceAll('"', '""')}"'
    : s;

String csvDari(DataEntity e, Iterable<Map<String, String>> rows) {
  final b = StringBuffer(e.fields.map((f) => _esc(f.label)).join(','));
  b.writeln();
  for (final r in rows) {
    b.writeln(e.fields.map((f) => _esc(r[f.label] ?? '')).join(','));
  }
  return b.toString();
}

String _contoh(DataField f) {
  switch (f.type) {
    case FieldType.dropdown:
      return f.options.first;
    case FieldType.date:
      return '17/08/2026';
    case FieldType.time:
      return '07:00';
    case FieldType.text:
      if (f.digitsOnly) return '1001';
      if (f.lettersOnly) return 'Budi Santoso';
      if (f.label == 'NIP') return '198001012005011001';
      if (f.label == 'Email') return 'nama@sekolah.sch.id';
      final h = f.hint;
      if (h != null) return h.replaceFirst('Contoh: ', '');
      return 'Contoh ${f.label}';
  }
}

String templateCsv(DataEntity e) => csvDari(e, [
  <String, String>{for (final f in e.fields) f.label: _contoh(f)}
]);

/// Membaca CSV. Pemisah dikenali otomatis: koma, titik koma, atau tab
/// (tab = hasil salin langsung dari Excel).
List<List<String>> parseCsv(String teks) {
  final text = teks.replaceFirst('\uFEFF', '').replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  final baris1 =
  text.split('\n').firstWhere((l) => l.trim().isNotEmpty, orElse: () => '');
  String d = ',';
  if (baris1.contains('\t')) {
    d = '\t';
  } else if (';'.allMatches(baris1).length > ','.allMatches(baris1).length) {
    d = ';';
  }

  final rows = <List<String>>[];
  var row = <String>[];
  final sb = StringBuffer();
  var kutip = false;

  for (var i = 0; i < text.length; i++) {
    final ch = text[i];
    if (kutip) {
      if (ch == '"') {
        if (i + 1 < text.length && text[i + 1] == '"') {
          sb.write('"');
          i++;
        } else {
          kutip = false;
        }
      } else {
        sb.write(ch);
      }
    } else if (ch == '"') {
      kutip = true;
    } else if (ch == d) {
      row.add(sb.toString().trim());
      sb.clear();
    } else if (ch == '\n') {
      row.add(sb.toString().trim());
      sb.clear();
      if (row.any((c) => c.isNotEmpty)) rows.add(row);
      row = <String>[];
    } else {
      sb.write(ch);
    }
  }
  row.add(sb.toString().trim());
  if (row.any((c) => c.isNotEmpty)) rows.add(row);
  return rows;
}

bool _tglValid(String v) {
  final p = v.split('/');
  if (p.length != 3) return false;
  final d = int.tryParse(p[0]), m = int.tryParse(p[1]), y = int.tryParse(p[2]);
  if (d == null || m == null || y == null) return false;
  final t = DateTime(y, m, d);
  return t.day == d && t.month == m && t.year == y;
}

/// Mengembalikan pesan kesalahan, atau null kalau baris valid.
/// Nilai dropdown otomatis dirapikan (misalnya "aktif" menjadi "Aktif").
String? validasiBaris(DataEntity e, Map<String, String> m) {
  for (final f in e.fields) {
    final v = (m[f.label] ?? '').trim();
    if (v.isEmpty) return '${f.label} kosong';
    m[f.label] = v;
    if (f.type == FieldType.dropdown) {
      final cocok = f.options.where((o) => o.toLowerCase() == v.toLowerCase());
      if (cocok.isEmpty) {
        return '${f.label} "$v" tidak valid (pilihan: ${f.options.join(' / ')})';
      }
      m[f.label] = cocok.first;
    } else if (f.digitsOnly && !RegExp(r'^[0-9]+$').hasMatch(v)) {
      return '${f.label} hanya boleh angka';
    } else if (f.lettersOnly &&
        !RegExp(r'^[\p{L} ]+$', unicode: true).hasMatch(v)) {
      return '${f.label} hanya boleh huruf';
    } else if (f.type == FieldType.date && !_tglValid(v)) {
      return '${f.label} harus berformat dd/mm/yyyy';
    } else if (f.type == FieldType.time &&
        !RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(v)) {
      return '${f.label} harus berformat jj:mm';
    }
  }
  return null;
}

// ============================================================ PILIH JENIS DATA
Future<DataEntity?> pilihEntitas(BuildContext context,
    {required String judul, required String keterangan}) {
  return showDialog<DataEntity>(
    context: context,
    builder: (dc) => Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(judul,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w700, color: _text)),
              const SizedBox(height: 2),
              Text(keterangan,
                  style: const TextStyle(fontSize: 11, color: _muted)),
              const SizedBox(height: 10),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(children: [
                    for (final e in kSemuaEntitas)
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () => Navigator.pop(dc, e),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 10),
                          child: Row(children: [
                            Container(
                              width: 30,
                              height: 30,
                              decoration: const BoxDecoration(
                                  color: _blueSoft, shape: BoxShape.circle),
                              child: Icon(e.icon, size: 15, color: _blue),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(e.title,
                                  style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: _text)),
                            ),
                            Text('${DataStore.of(e.key).length} data',
                                style: const TextStyle(
                                    fontSize: 10, color: _muted)),
                            const Icon(Icons.chevron_right,
                                size: 16, color: _muted),
                          ]),
                        ),
                      ),
                  ]),
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                    onPressed: () => Navigator.pop(dc),
                    child: const Text('Batal')),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

// ============================================================ AKSI TOMBOL DASHBOARD
Future<void> aksiTambahData(BuildContext context) async {
  final e = await pilihEntitas(context,
      judul: 'Tambah Data', keterangan: 'Pilih jenis data yang ingin ditambah');
  if (e == null || !context.mounted) return;
  await openDataForm(context, e);
}

Future<void> aksiEkspor(BuildContext context) async {
  final e = await pilihEntitas(context,
      judul: 'Ekspor Data', keterangan: 'Pilih data yang ingin diekspor ke CSV');
  if (e == null || !context.mounted) return;
  final rows = DataStore.of(e.key);
  if (rows.isEmpty) {
    _snack(context, '${e.title} masih kosong, tidak ada yang diekspor.');
    return;
  }
  await Clipboard.setData(ClipboardData(text: csvDari(e, rows)));
  DataStore.catat('Mengekspor ${e.noun} (${rows.length} data)',
      jenis: 'Impor/ekspor');
  if (!context.mounted) return;
  _snack(context,
      '${rows.length} data ${e.noun} disalin sebagai CSV. Tempel ke Excel atau Notepad.');
}

Future<void> aksiTemplate(BuildContext context) async {
  final e = await pilihEntitas(context,
      judul: 'Unduh Template',
      keterangan: 'Pilih template CSV yang ingin dipakai');
  if (e == null || !context.mounted) return;
  await Clipboard.setData(ClipboardData(text: templateCsv(e)));
  if (!context.mounted) return;
  _snack(context,
      'Template ${e.title} disalin. Tempel ke Excel, atau ke Notepad lalu simpan sebagai .csv.');
}

void aksiImpor(BuildContext context) => Navigator.push(
    context, MaterialPageRoute(builder: (_) => const ImporCsvPage()));

// ============================================================ NOTIFIKASI
class _Notif {
  final IconData icon;
  final bool peringatan;
  final String teks;
  final String? waktu;
  final void Function(NavigatorState nav)? buka;
  const _Notif(this.icon, this.peringatan, this.teks, {this.waktu, this.buka});
}

class _Masalah {
  final String label;
  final List<Map<String, String>> Function() cari;
  final DataEntity? entity;
  const _Masalah(this.label, this.cari, this.entity);
}

List<_Notif> _ambilNotif() {
  final out = <_Notif>[];
  final masalah = [
    _Masalah('Siswa tanpa kelas', siswaTanpaKelas, kSiswa),
    _Masalah('NIS ganda', nisGanda, kSiswa),
    _Masalah('Akun belum aktif', akunBelumAktif, kAkun),
    _Masalah('Impor terakhir gagal', imporGagal, null),
  ];
  for (final m in masalah) {
    final n = m.cari().length;
    if (n == 0) continue;
    out.add(_Notif(
      Icons.warning_amber_rounded,
      true,
      '${m.label} ($n)',
      buka: (nav) {
        if (m.entity == null) {
          nav.push(MaterialPageRoute(builder: (_) => const ImporCsvPage()));
        } else {
          nav.push(MaterialPageRoute(
              builder: (_) => DataKelolaPage(
                  entity: m.entity!, source: m.cari, filterTitle: m.label)));
        }
      },
    ));
  }
  final verif = ringkasAbsenHariIni()['Perlu verifikasi'] ?? 0;
  if (verif > 0) {
    out.add(_Notif(Icons.photo_camera_outlined, true,
        'Foto absen menunggu verifikasi hari ini ($verif)',
        buka: (nav) => nav.push(MaterialPageRoute(
            builder: (_) =>
            const HasilAbsenPage(awalStatus: 'Perlu verifikasi')))));
  }
  for (final a in DataStore.log.take(3)) {
    out.add(_Notif(Icons.history, false, a.teks,
        waktu: formatWaktu(a.waktu),
        buka: (nav) => nav
            .push(MaterialPageRoute(builder: (_) => const AktivitasPage()))));
  }
  return out;
}

int jumlahNotifikasi() => _ambilNotif().where((n) => n.peringatan).length;

Future<void> tampilkanNotifikasi(BuildContext context) {
  final nav = Navigator.of(context);
  return showDialog(
    context: context,
    barrierColor: Colors.black26,
    builder: (dc) {
      final items = _ambilNotif();
      return Dialog(
        alignment: Alignment.topRight,
        insetPadding: const EdgeInsets.fromLTRB(16, 60, 24, 16),
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380, maxHeight: 520),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 8, 6),
                child: Row(children: [
                  const Expanded(
                    child: Text('Notifikasi',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: _text)),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 18, color: _muted),
                    onPressed: () => Navigator.pop(dc),
                  ),
                ]),
              ),
              const Divider(height: 1, color: _line),
              if (items.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(28),
                  child: Center(
                    child: Text('Tidak ada notifikasi baru.',
                        style: TextStyle(fontSize: 12, color: _muted)),
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: items.length,
                    separatorBuilder: (_, __) =>
                    const Divider(height: 1, color: _line),
                    itemBuilder: (_, i) {
                      final n = items[i];
                      return InkWell(
                        onTap: n.buka == null
                            ? null
                            : () {
                          Navigator.pop(dc);
                          n.buka!(nav);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          child: Row(children: [
                            Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                color: n.peringatan ? _warnBg : _blueSoft,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(n.icon,
                                  size: 15,
                                  color: n.peringatan ? _warnText : _blue),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(n.teks,
                                  style: const TextStyle(
                                      fontSize: 11, color: _text)),
                            ),
                            if (n.waktu != null)
                              Text(n.waktu!,
                                  style: const TextStyle(
                                      fontSize: 9, color: _muted)),
                          ]),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}

class NotifButton extends StatelessWidget {
  const NotifButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: DataStore.version,
      builder: (context, _, __) {
        final n = jumlahNotifikasi();
        return InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => tampilkanNotifikasi(context),
          child: Stack(clipBehavior: Clip.none, children: [
            Container(
              width: 32,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: _line),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.notifications_none, size: 16, color: _text),
            ),
            if (n > 0)
              Positioned(
                right: -4,
                top: -4,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  decoration: BoxDecoration(
                      color: Colors.red, borderRadius: BorderRadius.circular(8)),
                  child: Text('$n',
                      style: const TextStyle(
                          fontSize: 8,
                          color: Colors.white,
                          fontWeight: FontWeight.w700)),
                ),
              ),
          ]),
        );
      },
    );
  }
}

// ============================================================ IMPOR CSV
class ImporCsvPage extends StatefulWidget {
  const ImporCsvPage({super.key});

  @override
  State<ImporCsvPage> createState() => _ImporCsvPageState();
}

class _ImporCsvPageState extends State<ImporCsvPage> {
  DataEntity _e = kSiswa;
  final _ctl = TextEditingController();
  List<Map<String, String>> _valid = [];
  List<String> _err = [];
  bool _dicek = false;

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  void _reset() {
    _dicek = false;
    _valid = [];
    _err = [];
  }

  void _periksa() {
    final rows = parseCsv(_ctl.text);
    final valid = <Map<String, String>>[];
    final err = <String>[];

    if (rows.length < 2) {
      err.add(
          'Data kosong. Baris pertama harus berisi judul kolom, diikuti minimal satu baris data.');
    } else {
      final head = rows.first.map((h) => h.toLowerCase()).toList();
      final idx = <String, int>{};
      final hilang = <String>[];
      for (final f in _e.fields) {
        final i = head.indexOf(f.label.toLowerCase());
        if (i < 0) {
          hilang.add(f.label);
        } else {
          idx[f.label] = i;
        }
      }
      if (hilang.isNotEmpty) {
        err.add('Kolom tidak ditemukan: ${hilang.join(', ')}. '
            'Gunakan tombol "Isi dengan template" untuk melihat format yang benar.');
      } else {
        final u = _e.uniqueLabel;
        final dipakai = <String>{
          if (u != null) ...DataStore.of(_e.key).map((x) => (x[u] ?? '').toLowerCase()),
        };
        for (var r = 1; r < rows.length; r++) {
          final m = <String, String>{};
          for (final f in _e.fields) {
            final i = idx[f.label]!;
            m[f.label] = i < rows[r].length ? rows[r][i] : '';
          }
          var msg = validasiBaris(_e, m);
          if (msg == null && u != null) {
            final k = m[u]!.toLowerCase();
            if (dipakai.contains(k)) {
              msg = '$u ${m[u]} sudah terdaftar atau ganda di file';
            } else {
              dipakai.add(k);
            }
          }
          if (msg == null) {
            valid.add(m);
          } else {
            err.add('Baris ${r + 1}: $msg');
          }
        }
      }
    }
    setState(() {
      _valid = valid;
      _err = err;
      _dicek = true;
    });
  }

  void _impor() {
    final gagal = DataStore.of('import_gagal')..clear();
    for (final s in _err) {
      gagal.add(<String, String>{'Data': _e.title, 'Alasan': s});
    }
    DataStore.of(_e.key).addAll(_valid);
    final n = _valid.length;
    final g = _err.length;
    DataStore.catat(
      'Mengimpor $n ${_e.noun} dari CSV${g == 0 ? '' : ' ($g baris gagal)'}',
      jenis: 'Impor/ekspor',
      sesudah: '$n berhasil · $g gagal',
    );
    _snack(context, '$n data ${_e.noun} berhasil diimpor.');
    setState(() {
      _ctl.clear();
      _reset();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 860),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const _Judul('Impor Excel/CSV',
                    'Tempel isi file CSV, atau salin langsung sel dari Excel'),
                const SizedBox(height: 16),
                _Kartu(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    DropdownButtonFormField<DataEntity>(
                      // ignore: deprecated_member_use
                      value: _e,
                      style: const TextStyle(fontSize: 12, color: _text),
                      decoration: _deco('Jenis data'),
                      items: [
                        for (final x in kSemuaEntitas)
                          DropdownMenuItem(value: x, child: Text(x.title)),
                      ],
                      onChanged: (v) {
                        if (v != null) {
                          setState(() {
                            _e = v;
                            _reset();
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Kolom wajib: ${_e.fields.map((f) => f.label).join(', ')}',
                      style: const TextStyle(fontSize: 10, color: _muted),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _ctl,
                      minLines: 6,
                      maxLines: 10,
                      style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
                      onChanged: (_) => setState(_reset),
                      decoration: _deco('',
                          hint: 'Tempel isi CSV di sini (baris pertama = judul kolom)'),
                    ),
                    const SizedBox(height: 12),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      OutlinedButton.icon(
                        onPressed: () => setState(() {
                          _ctl.text = templateCsv(_e);
                          _reset();
                        }),
                        icon: const Icon(Icons.description_outlined, size: 14),
                        label: const Text('Isi dengan template',
                            style: TextStyle(fontSize: 11)),
                      ),
                      ElevatedButton.icon(
                        onPressed: _ctl.text.trim().isEmpty ? null : _periksa,
                        style: ElevatedButton.styleFrom(
                            backgroundColor: _blue, foregroundColor: Colors.white),
                        icon: const Icon(Icons.fact_check_outlined, size: 14),
                        label: const Text('Periksa data',
                            style: TextStyle(fontSize: 11)),
                      ),
                    ]),
                  ]),
                ),
                if (_dicek) ...[
                  const SizedBox(height: 12),
                  _Kartu(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Wrap(spacing: 8, runSpacing: 6, children: [
                        _pil('${_valid.length} baris valid', const Color(0xFFE4F6EA),
                            const Color(0xFF1E7B45)),
                        _pil('${_err.length} bermasalah', _warnBg, _warnText),
                      ]),
                      if (_err.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        for (final s in _err.take(30))
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Text('• $s',
                                style: const TextStyle(
                                    fontSize: 11, color: Color(0xFFB42318))),
                          ),
                        if (_err.length > 30)
                          Text('…dan ${_err.length - 30} masalah lainnya',
                              style: const TextStyle(fontSize: 11, color: _muted)),
                      ],
                      const SizedBox(height: 14),
                      Align(
                        alignment: Alignment.centerRight,
                        child: ElevatedButton(
                          onPressed: _valid.isEmpty ? null : _impor,
                          style: ElevatedButton.styleFrom(
                              backgroundColor: _blue, foregroundColor: Colors.white),
                          child: Text('Impor ${_valid.length} data',
                              style: const TextStyle(fontSize: 11)),
                        ),
                      ),
                    ]),
                  ),
                ],
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================ HASIL ABSEN
/// Data absensi disimpan di DataStore.of('absensi'), setiap baris berisi:
/// Tanggal (dd/mm/yyyy), Jam, NIS, Nama, Kelas, Status, Foto (URL, boleh kosong).
/// Nanti bagian ini bisa diganti dengan data dari Firestore.
Map<String, int> ringkasAbsenHariIni() {
  final h = _hariIni();
  final r = {for (final s in kStatusAbsen) s: 0};
  for (final m in DataStore.of('absensi')) {
    if (m['Tanggal'] == h && r.containsKey(m['Status'])) {
      r[m['Status']!] = r[m['Status']]! + 1;
    }
  }
  return r;
}

class HasilAbsenPage extends StatefulWidget {
  final String awalStatus;
  const HasilAbsenPage({super.key, this.awalStatus = 'Semua'});

  @override
  State<HasilAbsenPage> createState() => _HasilAbsenPageState();
}

class _HasilAbsenPageState extends State<HasilAbsenPage> {
  late String _status = widget.awalStatus;
  bool _hariIniSaja = true;
  String _q = '';

  List<Map<String, String>> get _data => DataStore.of('absensi');

  void _isiContoh() {
    final h = _hariIni();
    const nama = [
      ['1001', 'Budi Santoso', 'XI TKJ 1', '06:52', 'Hadir'],
      ['1002', 'Siti Aminah', 'XI TKJ 1', '07:03', 'Hadir'],
      ['1003', 'Kevin Pontoh', 'X TKJ 2', '07:21', 'Perlu verifikasi'],
      ['1004', 'Maria Lumentut', 'XII TKJ 1', '', 'Tidak hadir'],
      ['1005', 'Andre Tatuil', 'X TKJ 1', '07:10', 'Perlu verifikasi'],
    ];
    setState(() {
      for (final n in nama) {
        _data.add(<String, String>{
          'Tanggal': h,
          'Jam': n[3].isEmpty ? '-' : n[3],
          'NIS': n[0],
          'Nama': n[1],
          'Kelas': n[2],
          'Status': n[4],
          'Foto': '',
        });
      }
    });
  }

  Future<void> _lihatFoto(Map<String, String> m) async {
    DataStore.catat('Melihat foto absen ${m['Nama']}',
        jenis: 'Akses foto', sesudah: 'NIS ${m['NIS']} · ${m['Tanggal']} ${m['Jam']}');
    final url = m['Foto'] ?? '';
    await showDialog(
      context: context,
      builder: (dc) => AlertDialog(
        title: Text('Foto absen: ${m['Nama']}',
            style: const TextStyle(fontSize: 14)),
        content: SizedBox(
          width: 320,
          height: 320,
          child: url.startsWith('http')
              ? Image.network(url,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Center(child: Text('Foto gagal dimuat')))
              : Container(
            color: _bg,
            alignment: Alignment.center,
            child: const Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.image_not_supported_outlined, size: 40, color: _muted),
              SizedBox(height: 8),
              Text('Foto belum tersedia',
                  style: TextStyle(fontSize: 12, color: _muted)),
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dc), child: const Text('Tutup'))
        ],
      ),
    );
  }

  Future<void> _koreksi(Map<String, String> m) async {
    String baru = m['Status'] ?? 'Hadir';
    final alasan = TextEditingController();
    String? galat;
    final simpan = await showDialog<bool>(
      context: context,
      builder: (dc) => StatefulBuilder(
        builder: (dc, setD) => AlertDialog(
          title: Text('Koreksi absen: ${m['Nama']}',
              style: const TextStyle(fontSize: 14)),
          content: SizedBox(
            width: 320,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              DropdownButtonFormField<String>(
                // ignore: deprecated_member_use
                value: baru,
                style: const TextStyle(fontSize: 12, color: _text),
                decoration: _deco('Status baru'),
                items: [
                  for (final s in kStatusAbsen)
                    DropdownMenuItem(value: s, child: Text(s)),
                ],
                onChanged: (v) => setD(() => baru = v ?? baru),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: alasan,
                maxLines: 2,
                style: const TextStyle(fontSize: 12),
                decoration: _deco('Alasan koreksi').copyWith(errorText: galat),
              ),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(dc, false),
                child: const Text('Batal')),
            ElevatedButton(
              onPressed: () {
                if (alasan.text.trim().isEmpty) {
                  setD(() => galat = 'Alasan wajib diisi');
                  return;
                }
                Navigator.pop(dc, true);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    final alasanTeks = alasan.text.trim();
    alasan.dispose();
    if (simpan != true || baru == m['Status']) return;
    final lama = m['Status'] ?? '-';
    setState(() => m['Status'] = baru);
    DataStore.catat('Mengoreksi absen ${m['Nama']} (${m['Tanggal']})',
        jenis: 'Koreksi absen',
        sebelum: 'Status: $lama',
        sesudah: 'Status: $baru',
        alasan: alasanTeks);
  }

  @override
  Widget build(BuildContext context) {
    final h = _hariIni();
    final dasar = _data.where((m) => !_hariIniSaja || m['Tanggal'] == h).toList();
    final q = _q.toLowerCase();
    final rows = dasar
        .where((m) =>
    (_status == 'Semua' || m['Status'] == _status) &&
        (q.isEmpty || m.values.any((v) => v.toLowerCase().contains(q))))
        .toList();
    int hitung(String s) => dasar.where((m) => m['Status'] == s).length;

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _Judul('Hasil Absen',
                _hariIniSaja ? 'Absensi hari ini ($h)' : 'Semua tanggal'),
            const SizedBox(height: 16),
            Wrap(spacing: 8, runSpacing: 8, children: [
              ChoiceChip(
                label: Text('Semua (${dasar.length})',
                    style: const TextStyle(fontSize: 11)),
                selected: _status == 'Semua',
                onSelected: (_) => setState(() => _status = 'Semua'),
              ),
              for (final s in kStatusAbsen)
                ChoiceChip(
                  label: Text('$s (${hitung(s)})',
                      style: const TextStyle(fontSize: 11)),
                  selected: _status == s,
                  onSelected: (_) => setState(() => _status = s),
                ),
            ]),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
              SizedBox(
                width: 300,
                child: TextField(
                  style: const TextStyle(fontSize: 12),
                  onChanged: (v) => setState(() => _q = v),
                  decoration: _deco('', hint: 'Cari nama, NIS, atau kelas...')
                      .copyWith(
                      prefixIcon:
                      const Icon(Icons.search, size: 16, color: _muted)),
                ),
              ),
              ChoiceChip(
                label: const Text('Hari ini', style: TextStyle(fontSize: 11)),
                selected: _hariIniSaja,
                onSelected: (_) => setState(() => _hariIniSaja = true),
              ),
              ChoiceChip(
                label: const Text('Semua tanggal', style: TextStyle(fontSize: 11)),
                selected: !_hariIniSaja,
                onSelected: (_) => setState(() => _hariIniSaja = false),
              ),
            ]),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                  color: Colors.white, borderRadius: BorderRadius.circular(12)),
              child: rows.isEmpty
                  ? Padding(
                padding: const EdgeInsets.all(40),
                child: Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(
                      _data.isEmpty
                          ? 'Belum ada data absensi.'
                          : 'Tidak ada data yang cocok.',
                      style: const TextStyle(fontSize: 12, color: _muted),
                    ),
                    if (_data.isEmpty) ...[
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: _isiContoh,
                        child: const Text('Isi data contoh',
                            style: TextStyle(fontSize: 11)),
                      ),
                    ],
                  ]),
                ),
              )
                  : LayoutBuilder(
                builder: (context, c) => SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minWidth: c.maxWidth),
                    child: DataTable(
                      headingRowHeight: 44,
                      dataRowMinHeight: 46,
                      dataRowMaxHeight: 46,
                      dividerThickness: 0.6,
                      headingTextStyle: const TextStyle(
                          fontSize: 11, fontWeight: FontWeight.w700, color: _muted),
                      dataTextStyle: const TextStyle(fontSize: 11, color: _text),
                      columns: const [
                        DataColumn(label: Text('Tanggal')),
                        DataColumn(label: Text('Jam')),
                        DataColumn(label: Text('NIS')),
                        DataColumn(label: Text('Nama')),
                        DataColumn(label: Text('Kelas')),
                        DataColumn(label: Text('Status')),
                        DataColumn(label: Text('Foto')),
                        DataColumn(label: Text('Aksi')),
                      ],
                      rows: [
                        for (final m in rows)
                          DataRow(cells: [
                            DataCell(Text(m['Tanggal'] ?? '')),
                            DataCell(Text(m['Jam'] ?? '')),
                            DataCell(Text(m['NIS'] ?? '')),
                            DataCell(Text(m['Nama'] ?? '')),
                            DataCell(Text(m['Kelas'] ?? '')),
                            DataCell(_pilStatus(m['Status'] ?? '')),
                            DataCell(TextButton(
                              onPressed: () => _lihatFoto(m),
                              child: const Text('Lihat',
                                  style: TextStyle(fontSize: 11)),
                            )),
                            DataCell(TextButton(
                              onPressed: () => _koreksi(m),
                              child: const Text('Koreksi',
                                  style: TextStyle(fontSize: 11)),
                            )),
                          ]),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}