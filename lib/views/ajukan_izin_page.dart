import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

class AjukanIzinSakitPage extends StatefulWidget {
  const AjukanIzinSakitPage({super.key});

  @override
  State<AjukanIzinSakitPage> createState() => _AjukanIzinSakitPageState();
}

class _AjukanIzinSakitPageState extends State<AjukanIzinSakitPage> {
  static const List<String> _namaBulan = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];

  static const int _maksFile = 3; // maksimal jumlah lampiran
  static const int _maksUkuranMB = 5; // maksimal ukuran per file

  String _jenisPengajuan = 'Sakit';
  DateTime _mulai = DateTime.now();
  DateTime _selesai = DateTime.now();

  // Lampiran asli (berisi nama, ukuran, bytes / path)
  final List<PlatformFile> _lampiran = [];

  final TextEditingController _alasanController = TextEditingController();

  @override
  void dispose() {
    _alasanController.dispose();
    super.dispose();
  }

  String _formatTanggal(DateTime d) =>
      '${d.day} ${_namaBulan[d.month - 1]} ${d.year}';

  String _formatUkuran(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  void _pesan(String teks) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));
  }

  Future<void> _pilihTanggal({required bool isMulai}) async {
    final hariIni = DateTime.now();
    final hasil = await showDatePicker(
      context: context,
      initialDate: isMulai ? _mulai : _selesai,
      firstDate: DateTime(hariIni.year, hariIni.month, hariIni.day)
          .subtract(const Duration(days: 30)),
      lastDate: DateTime(hariIni.year + 1, hariIni.month, hariIni.day),
    );
    if (hasil == null) return;
    setState(() {
      if (isMulai) {
        _mulai = hasil;
        if (_selesai.isBefore(_mulai)) _selesai = _mulai;
      } else {
        _selesai = hasil;
        if (_selesai.isBefore(_mulai)) _mulai = _selesai;
      }
    });
  }

  // Pilih file lampiran (jpg, jpeg, png, pdf)
  Future<void> _tambahLampiran() async {
    if (_lampiran.length >= _maksFile) {
      _pesan('Maksimal $_maksFile lampiran');
      return;
    }

    try {
      final daftarFile = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
      );
      if (daftarFile.isEmpty) return; // pengguna membatalkan

      int ditolak = 0;
      for (final file in daftarFile) {
        if (_lampiran.length >= _maksFile) break;
        if ((file.lengthSync() ?? 0) > _maksUkuranMB * 1024 * 1024) {
          ditolak++;
          continue;
        }
        _lampiran.add(file);
      }
      setState(() {});

      if (ditolak > 0) {
        _pesan('$ditolak file ditolak: ukuran maksimal $_maksUkuranMB MB');
      }
    } catch (e) {
      _pesan('Gagal memilih file: $e');
    }
  }

  void _hapusLampiran(int index) {
    setState(() => _lampiran.removeAt(index));
  }

  void _kirim() {
    if (_alasanController.text.trim().isEmpty) {
      _pesan('Alasan wajib diisi');
      return;
    }

    // TODO: simpan ke Firestore + upload lampiran ke Storage
    // jenis: _jenisPengajuan, mulai: _mulai, selesai: _selesai,
    // alasan: _alasanController.text.trim(), lampiran: _lampiran

    _pesan('Pengajuan $_jenisPengajuan berhasil dikirim');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF4F6F9),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new,
              color: Colors.black, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Ajukan Izin / Sakit',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Jenis pengajuan
              _label('Jenis pengajuan'),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    _toggleItem('Izin'),
                    _toggleItem('Sakit'),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // 2. Tanggal
              Row(
                children: [
                  Expanded(
                    child: _kolomTanggal(
                      'Mulai',
                      _mulai,
                          () => _pilihTanggal(isMulai: true),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _kolomTanggal(
                      'Selesai',
                      _selesai,
                          () => _pilihTanggal(isMulai: false),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // 3. Alasan
              _label('Alasan'),
              const SizedBox(height: 8),
              TextField(
                controller: _alasanController,
                maxLines: 4,
                maxLength: 200,
                decoration: InputDecoration(
                  hintText: 'Tulis alasan pengajuan...',
                  hintStyle: const TextStyle(color: Colors.black38),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.all(16),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide:
                    const BorderSide(color: Color(0xFF1E6FFF), width: 1.5),
                  ),
                ),
                style: const TextStyle(fontSize: 14, color: Colors.black87),
              ),
              const SizedBox(height: 10),

              // 4. Lampiran
              _label('Lampiran (opsional)'),
              const SizedBox(height: 4),
              Text(
                'JPG, PNG, atau PDF. Maks. $_maksFile file, @ $_maksUkuranMB MB.',
                style: const TextStyle(fontSize: 11, color: Colors.black45),
              ),
              const SizedBox(height: 8),
              for (int i = 0; i < _lampiran.length; i++) ...[
                _itemLampiran(i),
                const SizedBox(height: 8),
              ],
              if (_lampiran.length < _maksFile)
                TextButton.icon(
                  onPressed: _tambahLampiran,
                  icon: const Icon(Icons.add,
                      color: Color(0xFF1E6FFF), size: 18),
                  label: const Text(
                    'Tambah lampiran',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E6FFF),
                    ),
                  ),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    alignment: Alignment.centerLeft,
                  ),
                ),
              const SizedBox(height: 16),

              // 5. Info
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFEBF3FF),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline,
                        color: Color(0xFF1E6FFF), size: 18),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Pengajuan akan ditinjau guru. Kamu akan mendapat notifikasi saat ada keputusan.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF1E6FFF),
                          fontWeight: FontWeight.w500,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),

              // 6. Kirim
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _kirim,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E6FFF),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'Kirim Pengajuan',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _itemLampiran(int i) {
    final file = _lampiran[i];
    final isPdf = (file.extension ?? '').toLowerCase() == 'pdf';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        children: [
          Icon(
            isPdf ? Icons.picture_as_pdf_outlined : Icons.image_outlined,
            color: const Color(0xFF1E6FFF),
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  file.name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                Text(
                  _formatUkuran(file.lengthSync() ?? 0),
                  style: const TextStyle(fontSize: 11, color: Colors.black45),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Hapus lampiran',
            icon: const Icon(Icons.close, color: Colors.black54, size: 18),
            onPressed: () => _hapusLampiran(i),
            constraints: const BoxConstraints(),
            padding: const EdgeInsets.all(4),
          ),
        ],
      ),
    );
  }

  Widget _label(String teks) {
    return Text(
      teks,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: Colors.black54,
      ),
    );
  }

  Widget _toggleItem(String nilai) {
    final aktif = _jenisPengajuan == nilai;
    final warnaAktif =
    nilai == 'Sakit' ? const Color(0xFF1E6FFF) : Colors.white;
    final teksAktif = nilai == 'Sakit' ? Colors.white : Colors.black87;

    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _jenisPengajuan = nilai),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: aktif ? warnaAktif : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            boxShadow: aktif
                ? [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ]
                : [],
          ),
          alignment: Alignment.center,
          child: Text(
            nilai,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: aktif ? teksAktif : Colors.black54,
            ),
          ),
        ),
      ),
    );
  }

  Widget _kolomTanggal(String label, DateTime tanggal, VoidCallback onTap) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label),
        const SizedBox(height: 8),
        InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Row(
              children: [
                const Icon(Icons.calendar_today_outlined,
                    size: 18, color: Colors.grey),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _formatTanggal(tanggal),
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}