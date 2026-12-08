import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'admin_tools.dart' show HasilAbsenPage;
import 'logo_siap.dart';

const _bg = Color(0xFFF1F3F9);
const _line = Color(0xFFE3E7EF);
const _text = Color(0xFF1B2030);
const _muted = Color(0xFF6B7385);
const _blue = Color(0xFF1D5FD8);
const _blueSoft = Color(0xFFE6EFFC);

// ============================================================ KONFIGURASI
enum FieldType { text, dropdown, date, time }

class DataField {
  final String label;
  final FieldType type;
  final List<String> options;
  final String? hint;
  final bool digitsOnly; // hanya boleh angka
  final bool lettersOnly; // hanya boleh huruf dan spasi
  const DataField(this.label,
      {this.type = FieldType.text,
        this.options = const [],
        this.hint,
        this.digitsOnly = false,
        this.lettersOnly = false});
}

class DataEntity {
  final String key; // kunci penyimpanan
  final String title; // judul halaman
  final String noun; // dipakai di teks aktivitas
  final IconData icon;
  final List<DataField> fields;
  final String? uniqueLabel; // kolom yang tidak boleh ganda
  const DataEntity({
    required this.key,
    required this.title,
    required this.noun,
    required this.icon,
    required this.fields,
    this.uniqueLabel,
  });
}

const _status = ['Aktif', 'Nonaktif'];

/// Daftar pilihan kelas untuk form siswa.
/// Ubah/tambah sesuai kelas yang ada di sekolah.
/// Penulisannya harus sama dengan "Nama Kelas" di menu Data Kelas.
const kDaftarKelas = [
  'X TKJ 1',
  'X TKJ 2',
  'XI TKJ 1',
  'XI TKJ 2',
  'XII TKJ 1',
  'XII TKJ 2',
];

const kSiswa = DataEntity(
  key: 'siswa',
  title: 'Data Siswa',
  noun: 'data siswa',
  icon: Icons.person_outline,
  uniqueLabel: 'NIS',
  fields: [
    DataField('NIS', digitsOnly: true, hint: 'Hanya angka'),
    DataField('Nama Lengkap', lettersOnly: true, hint: 'Hanya huruf'),
    DataField('Kelas', type: FieldType.dropdown, options: kDaftarKelas),
    DataField('Jenis Kelamin',
        type: FieldType.dropdown, options: ['Laki-laki', 'Perempuan']),
    DataField('Status', type: FieldType.dropdown, options: _status),
  ],
);

const kGuru = DataEntity(
  key: 'guru',
  title: 'Data Guru & Staf',
  noun: 'data guru & staf',
  icon: Icons.school_outlined,
  uniqueLabel: 'NIP',
  fields: [
    DataField('NIP'),
    DataField('Nama Lengkap'),
    DataField('Jabatan', type: FieldType.dropdown, options: ['Guru', 'Staf']),
    DataField('Email'),
    DataField('Status', type: FieldType.dropdown, options: _status),
  ],
);

const kKelas = DataEntity(
  key: 'kelas',
  title: 'Data Kelas',
  noun: 'data kelas',
  icon: Icons.apartment_outlined,
  fields: [
    DataField('Nama Kelas', hint: 'Contoh: XI TKJ 1'),
    DataField('Tingkat',
        type: FieldType.dropdown, options: ['X', 'XI', 'XII']),
    DataField('Wali Kelas'),
    DataField('Tahun Ajaran', hint: 'Contoh: 2026/2027'),
  ],
);

const kTahunAjaran = DataEntity(
  key: 'tahun_ajaran',
  title: 'Tahun Ajaran / Semester',
  noun: 'tahun ajaran / semester',
  icon: Icons.calendar_today_outlined,
  fields: [
    DataField('Tahun Ajaran', hint: 'Contoh: 2026/2027'),
    DataField('Semester',
        type: FieldType.dropdown, options: ['Ganjil', 'Genap']),
    DataField('Tanggal Mulai', type: FieldType.date),
    DataField('Tanggal Selesai', type: FieldType.date),
    DataField('Status', type: FieldType.dropdown, options: _status),
  ],
);

const kJamAbsen = DataEntity(
  key: 'jam_absen',
  title: 'Jam & Jendela Absen',
  noun: 'jendela absen',
  icon: Icons.access_time,
  fields: [
    DataField('Nama Sesi',
        type: FieldType.dropdown, options: ['Absen Masuk', 'Absen Pulang']),
    DataField('Jam Mulai', type: FieldType.time),
    DataField('Batas Tepat Waktu', type: FieldType.time),
    DataField('Jam Selesai', type: FieldType.time),
    DataField('Berlaku Mulai', type: FieldType.date),
  ],
);

const kHariLibur = DataEntity(
  key: 'hari_libur',
  title: 'Hari Libur',
  noun: 'hari libur',
  icon: Icons.star_border,
  fields: [
    DataField('Tanggal', type: FieldType.date),
    DataField('Keterangan', hint: 'Contoh: Hari Kemerdekaan'),
  ],
);

const kAkun = DataEntity(
  key: 'akun',
  title: 'Akun & Hak Akses',
  noun: 'akun',
  icon: Icons.shield_outlined,
  uniqueLabel: 'Email',
  fields: [
    DataField('Nama Pengguna'),
    DataField('Email', hint: 'nama@sekolah.sch.id'),
    DataField('Hak Akses',
        type: FieldType.dropdown, options: ['Admin', 'Guru', 'Staf', 'Siswa']),
    DataField('Status', type: FieldType.dropdown, options: _status),
  ],
);

// ============================================================ PENYIMPANAN
// Sementara disimpan di memori. Ganti isi fungsi ini dengan Firestore
// kalau data sudah mau disimpan permanen.
class Aktivitas {
  final String teks;
  final String oleh;
  final DateTime waktu;
  final String jenis; // Data master, Akun, Koreksi absen, Impor/ekspor, Akses foto
  final String sebelum;
  final String sesudah;
  final String alasan;
  final String perangkat;
  const Aktivitas({
    required this.teks,
    required this.oleh,
    required this.waktu,
    required this.jenis,
    this.sebelum = '-',
    this.sesudah = '-',
    this.alasan = '-',
    this.perangkat = '-',
  });
}

const kJenisAktivitas = [
  'Data master',
  'Akun',
  'Koreksi absen',
  'Impor/ekspor',
  'Akses foto',
];

class DataStore {
  static final Map<String, List<Map<String, String>>> _d = {};
  static final List<Aktivitas> _log = [];

  /// Log bersifat tambah-saja: dari luar hanya bisa dibaca.
  static List<Aktivitas> get log => List.unmodifiable(_log);

  static final ValueNotifier<int> version = ValueNotifier<int>(0);

  /// Isi dengan nama admin yang sedang login (misalnya dari FirebaseAuth).
  static String adminName = '[Nama Admin]';

  static String get _perangkat => kIsWeb ? 'Web' : defaultTargetPlatform.name;

  static List<Map<String, String>> of(String key) =>
      _d.putIfAbsent(key, () => []);

  static void simpan(DataEntity e, Map<String, String> baru,
      {Map<String, String>? lama}) {
    final list = of(e.key);
    if (lama == null) {
      list.add(baru);
    } else {
      list[list.indexOf(lama)] = baru;
    }
    _catatData(e, lama == null ? 'tambah' : 'ubah', baru, lama);
  }

  static void hapus(DataEntity e, Map<String, String> item) {
    of(e.key).remove(item);
    _catatData(e, 'hapus', item, null);
  }

  /// Catat aktivitas umum (ekspor, koreksi absen, akses foto, dan lain-lain).
  static void catat(String teks,
      {String jenis = 'Data master',
        String sebelum = '-',
        String sesudah = '-',
        String alasan = '-'}) {
    _log.insert(
      0,
      Aktivitas(
        teks: teks,
        oleh: adminName,
        waktu: DateTime.now(),
        jenis: jenis,
        sebelum: sebelum,
        sesudah: sesudah,
        alasan: alasan,
        perangkat: _perangkat,
      ),
    );
    version.value++; // memberi tahu dashboard agar diperbarui
  }

  static String _ringkas(Map<String, String>? m, Iterable<String> kunci) {
    if (m == null) return '-';
    return kunci.map((k) => '$k: ${m[k] ?? '-'}').join(' · ');
  }

  static void _catatData(DataEntity e, String aksi, Map<String, String> item,
      Map<String, String>? lama) {
    var sebelum = '-';
    var sesudah = '-';
    if (aksi == 'tambah') {
      sesudah = _ringkas(item, item.keys);
    } else if (aksi == 'hapus') {
      sebelum = _ringkas(item, item.keys);
    } else {
      final beda = item.keys.where((k) => lama?[k] != item[k]).toList();
      final kunci = beda.isEmpty ? item.keys.toList() : beda;
      sebelum = _ringkas(lama, kunci);
      sesudah = _ringkas(item, kunci);
    }
    catat(_teks(e, aksi, item, lama),
        jenis: e.key == 'akun' ? 'Akun' : 'Data master',
        sebelum: sebelum,
        sesudah: sesudah);
  }

  static String _teks(DataEntity e, String aksi, Map<String, String> item,
      Map<String, String>? lama) {
    final kata = {'tambah': 'Menambah', 'ubah': 'Mengubah', 'hapus': 'Menghapus'}[aksi]!;
    if (e.key == 'akun' &&
        aksi == 'ubah' &&
        lama?['Status'] == 'Aktif' &&
        item['Status'] != 'Aktif') {
      return 'Menonaktifkan akun ${(item['Hak Akses'] ?? '').toLowerCase()}';
    }
    if (e.key == 'jam_absen' && aksi != 'hapus') {
      return '$kata jendela absen (berlaku mulai ${item['Berlaku Mulai']})';
    }
    return '$kata ${e.noun}${aksi == 'tambah' ? ' baru' : ''}';
  }
}

/// Membuka form Tambah (item == null) atau Ubah (item diisi).
/// Mengembalikan true jika data tersimpan.
Future<bool> openDataForm(BuildContext context, DataEntity e,
    {Map<String, String>? item}) async {
  final r = await Navigator.push<Map<String, String>>(
    context,
    MaterialPageRoute(builder: (_) => DataFormPage(entity: e, initial: item)),
  );
  if (r == null) return false;
  DataStore.simpan(e, r, lama: item);
  return true;
}

// ============================================================ KOMPONEN UMUM
InputDecoration _deco(String label, {String? hint, Widget? suffix, Widget? prefix}) {
  OutlineInputBorder b(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: c));
  return InputDecoration(
    labelText: label.isEmpty ? null : label,
    hintText: hint,
    suffixIcon: suffix,
    prefixIcon: prefix,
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

class _Button extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool primary;
  final VoidCallback onTap;
  const _Button(this.label, {this.icon, this.primary = false, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final fg = primary ? Colors.white : _text;
    return Material(
      color: primary ? _blue : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: primary ? _blue : _line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[Icon(icon, size: 14, color: fg), const SizedBox(width: 6)],
            Text(label,
                style: TextStyle(
                    fontSize: 11,
                    color: fg,
                    fontWeight: primary ? FontWeight.w600 : FontWeight.w500)),
          ]),
        ),
      ),
    );
  }
}

class _PageHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget? trailing;
  const _PageHeader({required this.title, required this.subtitle, this.trailing});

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
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _text)),
        Text(subtitle, style: const TextStyle(fontSize: 10, color: _muted)),
      ]),
    ),
    if (trailing != null) trailing!,
  ]);
}

// ============================================================ HALAMAN KELOLA
class DataKelolaPage extends StatefulWidget {
  final DataEntity entity;
  final List<Map<String, String>> Function()? source; // untuk tampilan terfilter
  final String? filterTitle;
  const DataKelolaPage(
      {super.key, required this.entity, this.source, this.filterTitle});

  @override
  State<DataKelolaPage> createState() => _DataKelolaPageState();
}

class _DataKelolaPageState extends State<DataKelolaPage> {
  String _q = '';
  bool _semua = false;
  DataEntity get e => widget.entity;

  Future<void> _form([Map<String, String>? item]) async {
    if (await openDataForm(context, e, item: item) && mounted) setState(() {});
  }

  Future<void> _hapus(Map<String, String> item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Hapus data?'),
        content: const Text('Data yang dihapus tidak dapat dikembalikan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (ok == true) setState(() => DataStore.hapus(e, item));
  }

  @override
  Widget build(BuildContext context) {
    final all = DataStore.of(e.key);
    final filtered = widget.source != null && !_semua;
    final base = filtered ? widget.source!() : all;
    final q = _q.toLowerCase();
    final rows = base
        .where((m) => q.isEmpty || m.values.any((v) => v.toLowerCase().contains(q)))
        .toList();

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _PageHeader(
              title: e.title,
              subtitle: filtered ? '${base.length} dari ${all.length} data' : '${all.length} data',
              trailing: _Button('Tambah Data',
                  icon: Icons.add, primary: true, onTap: () => _form()),
            ),
            const SizedBox(height: 16),
            if (filtered) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                    color: const Color(0xFFFDF3E1), borderRadius: BorderRadius.circular(8)),
                child: Row(children: [
                  const Icon(Icons.warning_amber_rounded, size: 16, color: Color(0xFF8A5A00)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('Menampilkan: ${widget.filterTitle ?? 'Perlu dirapikan'}',
                        style: const TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF8A5A00))),
                  ),
                  InkWell(
                    onTap: () => setState(() => _semua = true),
                    child: const Text('Tampilkan semua',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: _blue)),
                  ),
                ]),
              ),
              const SizedBox(height: 12),
            ],
            SizedBox(
              width: 320,
              child: TextField(
                style: const TextStyle(fontSize: 12),
                onChanged: (v) => setState(() => _q = v),
                decoration: _deco('',
                    hint: 'Cari ${e.title.toLowerCase()}...',
                    prefix: const Icon(Icons.search, size: 16, color: _muted)),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                  color: Colors.white, borderRadius: BorderRadius.circular(12)),
              child: rows.isEmpty
                  ? Padding(
                padding: const EdgeInsets.all(40),
                child: Center(
                  child: Text(
                    filtered && base.isEmpty
                        ? 'Semua data sudah rapi.'
                        : (all.isEmpty ? 'Belum ada data.' : 'Data tidak ditemukan.'),
                    style: const TextStyle(fontSize: 12, color: _muted),
                  ),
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
                      columns: [
                        for (final f in e.fields) DataColumn(label: Text(f.label)),
                        const DataColumn(label: Text('Aksi')),
                      ],
                      rows: [
                        for (final m in rows)
                          DataRow(cells: [
                            for (final f in e.fields)
                              DataCell(f.label == 'Status'
                                  ? _StatusChip(m[f.label] ?? '')
                                  : Text(m[f.label] ?? '')),
                            DataCell(Row(children: [
                              IconButton(
                                tooltip: 'Ubah',
                                icon: const Icon(Icons.edit_outlined, size: 16, color: _blue),
                                onPressed: () => _form(m),
                              ),
                              IconButton(
                                tooltip: 'Hapus',
                                icon: const Icon(Icons.delete_outline, size: 16, color: Colors.red),
                                onPressed: () => _hapus(m),
                              ),
                            ])),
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

class _StatusChip extends StatelessWidget {
  final String s;
  const _StatusChip(this.s);

  @override
  Widget build(BuildContext context) {
    final aktif = s == 'Aktif';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: aktif ? _blueSoft : const Color(0xFFEDEFF4),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(s,
          style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: aktif ? _blue : _muted)),
    );
  }
}

// ============================================================ HALAMAN TAMBAH / UBAH
class DataFormPage extends StatefulWidget {
  final DataEntity entity;
  final Map<String, String>? initial;
  const DataFormPage({super.key, required this.entity, this.initial});

  @override
  State<DataFormPage> createState() => _DataFormPageState();
}

class _DataFormPageState extends State<DataFormPage> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _c = {};
  final Map<String, String?> _dd = {};
  DataEntity get e => widget.entity;
  bool get _edit => widget.initial != null;

  @override
  void initState() {
    super.initState();
    for (final f in e.fields) {
      final v = widget.initial?[f.label];
      if (f.type == FieldType.dropdown) {
        // Jika nilai lama tidak ada di daftar pilihan, kosongkan agar tidak error
        _dd[f.label] =
        (v == null || v.isEmpty || !f.options.contains(v)) ? null : v;
      } else {
        _c[f.label] = TextEditingController(text: v ?? '');
      }
    }
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  String _two(int n) => n.toString().padLeft(2, '0');

  Future<void> _pickDate(DataField f) async {
    final p = _c[f.label]!.text.split('/');
    DateTime init = DateTime.now();
    if (p.length == 3) {
      init = DateTime(int.tryParse(p[2]) ?? init.year, int.tryParse(p[1]) ?? init.month,
          int.tryParse(p[0]) ?? init.day);
    }
    final d = await showDatePicker(
        context: context,
        initialDate: init,
        firstDate: DateTime(2000),
        lastDate: DateTime(2100));
    if (d != null) _c[f.label]!.text = '${_two(d.day)}/${_two(d.month)}/${d.year}';
  }

  Future<void> _pickTime(DataField f) async {
    final t = await showTimePicker(
        context: context, initialTime: const TimeOfDay(hour: 7, minute: 0));
    if (t != null) _c[f.label]!.text = '${_two(t.hour)}:${_two(t.minute)}';
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final out = <String, String>{};
    for (final f in e.fields) {
      out[f.label] = f.type == FieldType.dropdown
          ? (_dd[f.label] ?? '')
          : _c[f.label]!.text.trim();
    }
    final u = e.uniqueLabel;
    if (u != null) {
      final dup = DataStore.of(e.key).any((x) =>
      !identical(x, widget.initial) &&
          (x[u] ?? '').toLowerCase() == out[u]!.toLowerCase());
      if (dup) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$u sudah terdaftar.')));
        return;
      }
    }
    Navigator.pop(context, out);
  }

  Widget _field(DataField f) {
    String? req(String? v) {
      if (v == null || v.trim().isEmpty) return '${f.label} wajib diisi';
      if (f.digitsOnly && !RegExp(r'^[0-9]+$').hasMatch(v.trim())) {
        return '${f.label} hanya boleh berisi angka';
      }
      if (f.lettersOnly &&
          !RegExp(r'^[\p{L} ]+$', unicode: true).hasMatch(v.trim())) {
        return '${f.label} hanya boleh berisi huruf';
      }
      return null;
    }

    const style = TextStyle(fontSize: 12, color: _text);
    switch (f.type) {
      case FieldType.dropdown:
        return DropdownButtonFormField<String>(
          // ignore: deprecated_member_use
          value: _dd[f.label],
          style: style,
          hint: Text('Pilih ${f.label.toLowerCase()}',
              style: const TextStyle(fontSize: 12, color: _muted)),
          decoration: _deco(f.label),
          items: [for (final o in f.options) DropdownMenuItem(value: o, child: Text(o))],
          validator: req,
          onChanged: (v) => _dd[f.label] = v,
        );
      case FieldType.date:
        return TextFormField(
          controller: _c[f.label],
          readOnly: true,
          style: style,
          decoration: _deco(f.label,
              hint: 'dd/mm/yyyy',
              suffix: const Icon(Icons.calendar_today_outlined, size: 16, color: _muted)),
          validator: req,
          onTap: () => _pickDate(f),
        );
      case FieldType.time:
        return TextFormField(
          controller: _c[f.label],
          readOnly: true,
          style: style,
          decoration: _deco(f.label,
              hint: 'jj:mm',
              suffix: const Icon(Icons.access_time, size: 16, color: _muted)),
          validator: req,
          onTap: () => _pickTime(f),
        );
      case FieldType.text:
        return TextFormField(
          controller: _c[f.label],
          style: style,
          keyboardType: f.digitsOnly ? TextInputType.number : TextInputType.text,
          inputFormatters: [
            if (f.digitsOnly) FilteringTextInputFormatter.digitsOnly,
            if (f.lettersOnly)
              FilteringTextInputFormatter.allow(
                  RegExp(r'[\p{L} ]', unicode: true)),
          ],
          decoration: _deco(f.label, hint: f.hint),
          validator: req,
        );
    }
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
                _PageHeader(
                  title: '${_edit ? 'Ubah' : 'Tambah'} ${e.title}',
                  subtitle: 'Isi semua kolom lalu tekan Simpan',
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                      color: Colors.white, borderRadius: BorderRadius.circular(12)),
                  child: Form(
                    key: _formKey,
                    child: LayoutBuilder(builder: (context, c) {
                      final cols = c.maxWidth >= 600 ? 2 : 1;
                      final w = (c.maxWidth - 14 * (cols - 1)) / cols;
                      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Wrap(spacing: 14, runSpacing: 14, children: [
                          for (final f in e.fields) SizedBox(width: w, child: _field(f)),
                        ]),
                        const SizedBox(height: 20),
                        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                          _Button('Batal', onTap: () => Navigator.pop(context)),
                          const SizedBox(width: 8),
                          _Button('Simpan', primary: true, onTap: _save),
                        ]),
                      ]);
                    }),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}


// ============================================================ PERLU DIRAPIKAN
List<Map<String, String>> siswaTanpaKelas() {
  final kelas = DataStore.of('kelas')
      .map((k) => (k['Nama Kelas'] ?? '').trim().toLowerCase())
      .toSet();
  return DataStore.of('siswa')
      .where((s) => !kelas.contains((s['Kelas'] ?? '').trim().toLowerCase()))
      .toList();
}

List<Map<String, String>> nisGanda() {
  final hitung = <String, int>{};
  for (final s in DataStore.of('siswa')) {
    final n = (s['NIS'] ?? '').trim().toLowerCase();
    hitung[n] = (hitung[n] ?? 0) + 1;
  }
  return DataStore.of('siswa')
      .where((s) => (hitung[(s['NIS'] ?? '').trim().toLowerCase()] ?? 0) > 1)
      .toList();
}

List<Map<String, String>> akunBelumAktif() =>
    DataStore.of('akun').where((a) => a['Status'] != 'Aktif').toList();

/// Daftar ini terisi otomatis oleh fitur Impor Excel/CSV (admin_tools.dart)
/// kalau ada baris yang gagal diimpor.
List<Map<String, String>> imporGagal() => DataStore.of('import_gagal');

// ============================================================ AKTIVITAS
String formatWaktu(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'Baru saja';
  if (d.inMinutes < 60) return '${d.inMinutes} menit lalu';
  if (d.inHours < 24) return '${d.inHours} jam lalu';
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(t.day)}/${two(t.month)}/${t.year} ${two(t.hour)}:${two(t.minute)}';
}

String formatWaktuLengkap(DateTime t) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(t.day)}/${two(t.month)}/${t.year} ${two(t.hour)}:${two(t.minute)}';
}

const _cell = TextStyle(fontSize: 11, color: _text);
const _rowOpen = Color(0xFFEFF4FD);

List<Color> _warnaJenis(String j) {
  switch (j) {
    case 'Data master':
      return [_blueSoft, _blue];
    case 'Koreksi absen':
      return [const Color(0xFFFDF3E1), const Color(0xFF8A5A00)];
    case 'Impor/ekspor':
      return [const Color(0xFFE4F6EA), const Color(0xFF1E7B45)];
    default:
      return [const Color(0xFFEDEFF4), _muted];
  }
}

class AktivitasPage extends StatefulWidget {
  const AktivitasPage({super.key});

  @override
  State<AktivitasPage> createState() => _AktivitasPageState();
}

class _AktivitasPageState extends State<AktivitasPage> {
  static const _perHalaman = 10;
  String _q = '';
  String _jenis = 'Semua';
  String _admin = 'Semua';
  DateTimeRange? _rentang;
  int _hal = 0;
  Aktivitas? _terbuka;

  String _tgl(DateTime d) => formatWaktuLengkap(d).substring(0, 10);

  List<Aktivitas> _filter(List<Aktivitas> all) {
    final q = _q.toLowerCase();
    return all.where((a) {
      if (_jenis != 'Semua' && a.jenis != _jenis) return false;
      if (_admin != 'Semua' && a.oleh != _admin) return false;
      if (_rentang != null) {
        final t = DateTime(a.waktu.year, a.waktu.month, a.waktu.day);
        if (t.isBefore(_rentang!.start) || t.isAfter(_rentang!.end)) return false;
      }
      if (q.isEmpty) return true;
      return [a.teks, a.jenis, a.oleh, a.sebelum, a.sesudah]
          .any((s) => s.toLowerCase().contains(q));
    }).toList();
  }

  Future<void> _ekspor(List<Aktivitas> data) async {
    String esc(String s) => '"${s.replaceAll('"', '""')}"';
    final b = StringBuffer('Waktu,Admin,Jenis,Aktivitas,Sebelum,Sesudah,Alasan,Perangkat\n');
    for (final a in data) {
      b.writeln([
        formatWaktuLengkap(a.waktu), a.oleh, a.jenis, a.teks,
        a.sebelum, a.sesudah, a.alasan, a.perangkat,
      ].map(esc).join(','));
    }
    await Clipboard.setData(ClipboardData(text: b.toString()));
    DataStore.catat('Mengekspor log aktivitas (${data.length} entri)', jenis: 'Impor/ekspor');
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('${data.length} entri disalin sebagai CSV. Tempel ke Excel atau Notepad.')));
  }

  @override
  Widget build(BuildContext context) {
    final all = DataStore.log;
    final admins = <String>['Semua', ...all.map((a) => a.oleh).toSet()];
    final data = _filter(all);
    final maxHal = data.isEmpty ? 0 : (data.length - 1) ~/ _perHalaman;
    final hal = _hal > maxHal ? maxHal : _hal;
    final tampil = data.skip(hal * _perHalaman).take(_perHalaman).toList();

    return Scaffold(
      backgroundColor: _bg,
      body: Row(children: [
        const _SidebarAktivitas(),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _header(data),
              const SizedBox(height: 16),
              _filters(admins),
              const SizedBox(height: 12),
              _tabel(tampil, data.length, all.isEmpty, hal, maxHal),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _header(List<Aktivitas> data) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Tooltip(
        message: 'Kembali ke Dashboard',
        child: InkWell(
          onTap: () => Navigator.pop(context), // kembali ke halaman sebelumnya = Dashboard
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: _line),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.chevron_left, size: 20, color: _text),
          ),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            InkWell(
              onTap: () => Navigator.pop(context),
              child: const Text('Dashboard',
                  style: TextStyle(fontSize: 10, color: _blue)),
            ),
            const Text(' / Aktivitas', style: TextStyle(fontSize: 10, color: _muted)),
          ]),
          const SizedBox(height: 2),
          const Text('Semua Aktivitas',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: _text)),
          const Text('Log bersifat tambah-saja. Entri tidak bisa diubah atau dihapus.',
              style: TextStyle(fontSize: 10, color: _muted)),
        ]),
      ),
      _Button('Ekspor Log', onTap: () => _ekspor(data)),
    ],
  );

  Widget _pill(String label, {Widget? trailing}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: _line),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Text(label,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: _text)),
      if (trailing != null) ...[const SizedBox(width: 6), trailing],
    ]),
  );

  Widget _menu(String label, String nilai, List<String> opsi, void Function(String) pilih) =>
      PopupMenuButton<String>(
        onSelected: (v) => setState(() {
          pilih(v);
          _hal = 0;
        }),
        itemBuilder: (_) => [
          for (final o in opsi)
            PopupMenuItem(value: o, child: Text(o, style: const TextStyle(fontSize: 12))),
        ],
        child: _pill('$label: $nilai'),
      );

  Widget _filters(List<String> admins) {
    final cari = TextField(
      style: const TextStyle(fontSize: 12),
      onChanged: (v) => setState(() {
        _q = v;
        _hal = 0;
      }),
      decoration: _deco('',
          hint: 'Cari aktivitas atau objek',
          prefix: const Icon(Icons.search, size: 16, color: _muted)),
    );
    final tombol = <Widget>[
      _menu('Jenis', _jenis, ['Semua', ...kJenisAktivitas], (v) => _jenis = v),
      _menu('Admin', _admin, admins, (v) => _admin = v),
      InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () async {
          final r = await showDateRangePicker(
            context: context,
            firstDate: DateTime(2020),
            lastDate: DateTime(2100),
            initialDateRange: _rentang,
          );
          if (r != null) {
            setState(() {
              _rentang = r;
              _hal = 0;
            });
          }
        },
        child: _pill(
          _rentang == null
              ? 'Rentang: Semua'
              : 'Rentang: ${_tgl(_rentang!.start)} – ${_tgl(_rentang!.end)}',
          trailing: _rentang == null
              ? null
              : InkWell(
            onTap: () => setState(() {
              _rentang = null;
              _hal = 0;
            }),
            child: const Icon(Icons.close, size: 14, color: _muted),
          ),
        ),
      ),
    ];
    return LayoutBuilder(
      builder: (context, c) => c.maxWidth >= 900
          ? Row(children: [
        Expanded(child: cari),
        for (final t in tombol) ...[const SizedBox(width: 8), t],
      ])
          : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        cari,
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: tombol),
      ]),
    );
  }

  Widget _tabel(List<Aktivitas> tampil, int total, bool kosongSemua, int hal, int maxHal) {
    const head = TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: _muted);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
      child: Column(children: [
        LayoutBuilder(
          builder: (context, c) => SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: c.maxWidth < 820 ? 820 : c.maxWidth,
              child: Column(children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(14, 14, 14, 10),
                  child: Row(children: [
                    SizedBox(width: 130, child: Text('Waktu', style: head)),
                    SizedBox(width: 130, child: Text('Admin', style: head)),
                    SizedBox(width: 120, child: Text('Jenis', style: head)),
                    Expanded(child: Text('Aktivitas', style: head)),
                    SizedBox(
                        width: 80,
                        child: Align(
                            alignment: Alignment.centerRight, child: Text('Detail', style: head))),
                  ]),
                ),
                if (tampil.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(36),
                    child: Text(
                      kosongSemua ? 'Belum ada aktivitas.' : 'Tidak ada aktivitas yang cocok.',
                      style: const TextStyle(fontSize: 12, color: _muted),
                    ),
                  )
                else
                  for (final a in tampil) _baris(a),
              ]),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Expanded(
              child: Text('Menampilkan ${tampil.length} dari $total entri',
                  style: const TextStyle(fontSize: 10, color: _muted)),
            ),
            _navBtn(Icons.chevron_left, hal > 0 ? () => setState(() => _hal = hal - 1) : null),
            const SizedBox(width: 8),
            _navBtn(Icons.chevron_right,
                hal < maxHal ? () => setState(() => _hal = hal + 1) : null),
          ]),
        ),
      ]),
    );
  }

  Widget _navBtn(IconData icon, VoidCallback? onTap) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(8),
    child: Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        border: Border.all(color: _line),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, size: 16, color: onTap == null ? _line : _text),
    ),
  );

  Widget _baris(Aktivitas a) {
    final buka = identical(_terbuka, a);
    final w = _warnaJenis(a.jenis);
    return Container(
      decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: _line, width: 0.6))),
      child: Column(children: [
        Container(
          color: buka ? _rowOpen : Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(children: [
            SizedBox(width: 130, child: Text(formatWaktuLengkap(a.waktu), style: _cell)),
            SizedBox(width: 130, child: Text(a.oleh, style: _cell)),
            SizedBox(
              width: 120,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: w[0], borderRadius: BorderRadius.circular(20)),
                  child: Text(a.jenis,
                      style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: w[1])),
                ),
              ),
            ),
            Expanded(child: Text(a.teks, style: _cell)),
            SizedBox(
              width: 80,
              child: Align(
                alignment: Alignment.centerRight,
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => setState(() => _terbuka = buka ? null : a),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: _line),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(buka ? 'Tutup' : 'Lihat',
                        style: const TextStyle(
                            fontSize: 10, fontWeight: FontWeight.w500, color: _text)),
                  ),
                ),
              ),
            ),
          ]),
        ),
        if (buka)
          Container(
            color: _rowOpen,
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _kotak('Sebelum', a.sebelum),
              const SizedBox(width: 12),
              _kotak('Sesudah', a.sesudah),
              const SizedBox(width: 12),
              _kotak('Alasan dan perangkat',
                  'Alasan: ${a.alasan} · Perangkat: ${a.perangkat} · IP: -'),
            ]),
          ),
      ]),
    );
  }

  Widget _kotak(String judul, String isi) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration:
      BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(judul, style: const TextStyle(fontSize: 9, color: _muted)),
        const SizedBox(height: 3),
        Text(isi, style: _cell),
      ]),
    ),
  );
}

class _SidebarAktivitas extends StatelessWidget {
  const _SidebarAktivitas();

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
  Widget build(BuildContext context) {
    return Container(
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
            active: true, onTap: () => Navigator.pop(context)),
        _nav('Data Master', Icons.storage_outlined),
        _nav('Hasil Absen', Icons.photo_camera_outlined,
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const HasilAbsenPage()))),
        _nav('Rekap', Icons.bar_chart),
      ]),
    );
  }
}