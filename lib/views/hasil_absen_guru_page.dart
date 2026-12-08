import 'package:flutter/material.dart';

enum StatusAbsen { hadir, menunggu, terlambat, belumAbsen, izin }

class AbsenSiswa {
  final String nama;
  final String nis;
  final StatusAbsen status;
  final String? jam; // contoh: '06.31'

  const AbsenSiswa({
    required this.nama,
    required this.nis,
    required this.status,
    this.jam,
  });
}

class HasilAbsenGuruPage extends StatefulWidget {
  // Dipanggil saat tombol panah kembali ditekan (kembali ke Beranda)
  final VoidCallback? onBack;

  const HasilAbsenGuruPage({super.key, this.onBack});

  @override
  State<HasilAbsenGuruPage> createState() => _HasilAbsenGuruPageState();
}

class _HasilAbsenGuruPageState extends State<HasilAbsenGuruPage> {
  static const Color _biru = Color(0xFF1E6FFF);

  final _searchController = TextEditingController();
  String _kataKunci = '';
  StatusAbsen? _filter; // null = Semua
  DateTime _tanggal = DateTime.now();

  // DATA CONTOH. Nanti ganti dengan data dari Firestore.
  final List<AbsenSiswa> _semuaSiswa = const [
    AbsenSiswa(nama: 'Ayu Lestari', nis: '2401', status: StatusAbsen.hadir, jam: '06.31'),
    AbsenSiswa(nama: 'Budi Santoso', nis: '2402', status: StatusAbsen.menunggu, jam: '06.38'),
    AbsenSiswa(nama: 'Citra Dewi', nis: '2403', status: StatusAbsen.hadir, jam: '06.40'),
    AbsenSiswa(nama: 'Dimas Pratama', nis: '2404', status: StatusAbsen.menunggu, jam: '06.44'),
    AbsenSiswa(nama: 'Eka Wulandari', nis: '2405', status: StatusAbsen.terlambat, jam: '07.04'),
    AbsenSiswa(nama: 'Fajar Nugroho', nis: '2406', status: StatusAbsen.belumAbsen),
    AbsenSiswa(nama: 'Gita Permata', nis: '2407', status: StatusAbsen.izin),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ---------- Helper ----------
  static const _bulan = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
  ];

  String get _teksTanggal => '${_tanggal.day} ${_bulan[_tanggal.month - 1]}';

  int _hitung(StatusAbsen? s) => s == null
      ? _semuaSiswa.length
      : _semuaSiswa.where((e) => e.status == s).length;

  List<AbsenSiswa> get _daftarTampil {
    return _semuaSiswa.where((s) {
      final cocokFilter = _filter == null || s.status == _filter;
      final q = _kataKunci.toLowerCase();
      final cocokCari = q.isEmpty ||
          s.nama.toLowerCase().contains(q) ||
          s.nis.toLowerCase().contains(q);
      return cocokFilter && cocokCari;
    }).toList();
  }

  Future<void> _pilihTanggal() async {
    final hasil = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: DateTime(2024),
      lastDate: DateTime.now(),
    );
    if (hasil != null) {
      setState(() => _tanggal = hasil);
      // TODO: muat ulang data absen untuk tanggal ini
    }
  }

  // ---------- UI ----------
  @override
  Widget build(BuildContext context) {
    final daftar = _daftarTampil;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                  child: Row(
                    children: [
                      // ===== TOMBOL KEMBALI (panah kiri) KE BERANDA =====
                      if (widget.onBack != null) ...[
                        Material(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: widget.onBack,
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
                      ],
                      const Expanded(
                        child: Text(
                          'Hasil Absen',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 7),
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
                      const SizedBox(width: 8),
                      InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: _pilihTanggal,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.calendar_today_outlined,
                                  size: 15, color: Colors.black87),
                              const SizedBox(width: 6),
                              Text(
                                _teksTanggal,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Kolom pencarian
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (v) => setState(() => _kataKunci = v.trim()),
                    decoration: InputDecoration(
                      hintText: 'Cari nama atau NIS',
                      hintStyle:
                      TextStyle(fontSize: 14, color: Colors.grey.shade500),
                      prefixIcon: const Icon(Icons.search, color: Colors.black54),
                      suffixIcon: _kataKunci.isEmpty
                          ? null
                          : IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _kataKunci = '');
                        },
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(vertical: 14),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey.shade400),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: _biru, width: 1.5),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // Chip filter
                SizedBox(
                  height: 38,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      _chipFilter('Semua', null),
                      _chipFilter('Menunggu', StatusAbsen.menunggu),
                      _chipFilter('Hadir', StatusAbsen.hadir),
                      _chipFilter('Terlambat', StatusAbsen.terlambat),
                      _chipFilter('Izin', StatusAbsen.izin),
                      _chipFilter('Belum absen', StatusAbsen.belumAbsen),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // Daftar siswa
                Expanded(
                  child: daftar.isEmpty
                      ? Center(
                    child: Text(
                      'Tidak ada siswa yang cocok.',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  )
                      : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    itemCount: daftar.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, i) => _kartuSiswa(daftar[i]),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _chipFilter(String label, StatusAbsen? status) {
    final aktif = _filter == status;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => setState(() => _filter = status),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: aktif ? _biru : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: aktif ? _biru : Colors.grey.shade400),
          ),
          child: Text(
            '$label ${_hitung(status)}',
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

  Widget _kartuSiswa(AbsenSiswa s) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          // TODO: buka halaman detail / verifikasi foto siswa
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Detail ${s.nama} belum dibuat')),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              _avatar(s),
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
                      _subJudul(s),
                      style: const TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _badgeStatus(s.status),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  String _subJudul(AbsenSiswa s) {
    switch (s.status) {
      case StatusAbsen.belumAbsen:
        return 'NIS ${s.nis} · belum mengirim';
      case StatusAbsen.izin:
        return 'NIS ${s.nis} · surat izin terlampir';
      default:
        return 'NIS ${s.nis} · ${s.jam ?? '-'}';
    }
  }

  Widget _avatar(AbsenSiswa s) {
    const double ukuran = 52;

    if (s.status == StatusAbsen.belumAbsen) {
      final inisial = s.nama
          .split(' ')
          .where((e) => e.isNotEmpty)
          .take(2)
          .map((e) => e[0].toUpperCase())
          .join();
      return Container(
        width: ukuran,
        height: ukuran,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFFF0F1F3),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          inisial,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: Colors.black54,
          ),
        ),
      );
    }

    if (s.status == StatusAbsen.izin) {
      return Container(
        width: ukuran,
        height: ukuran,
        decoration: BoxDecoration(
          color: const Color(0xFFEBF3FF),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(Icons.description_outlined, color: _biru, size: 26),
      );
    }

    // Hadir / Menunggu / Terlambat: placeholder foto selfie
    // TODO: ganti dengan Image.network(urlFotoAbsen) dari Firebase Storage
    return SizedBox(
      width: ukuran,
      height: ukuran,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: ukuran,
            height: ukuran,
            decoration: BoxDecoration(
              color: const Color(0xFFC9D3E3),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.person, color: Colors.white, size: 34),
          ),
          if (s.status == StatusAbsen.menunggu)
            Positioned(
              top: -3,
              right: -3,
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: const Color(0xFFF5A623),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _badgeStatus(StatusAbsen status) {
    late final String teks;
    late final IconData ikon;
    late final Color warna;
    late final Color latar;

    switch (status) {
      case StatusAbsen.hadir:
        teks = 'Hadir';
        ikon = Icons.check;
        warna = const Color(0xFF1E8E3E);
        latar = const Color(0xFFE6F6EC);
        break;
      case StatusAbsen.menunggu:
        teks = 'Menunggu';
        ikon = Icons.hourglass_bottom;
        warna = const Color(0xFFB26A00);
        latar = const Color(0xFFFFF1DB);
        break;
      case StatusAbsen.terlambat:
        teks = 'Terlambat';
        ikon = Icons.schedule;
        warna = const Color(0xFFB26A00);
        latar = const Color(0xFFFFF1DB);
        break;
      case StatusAbsen.belumAbsen:
        teks = 'Belum absen';
        ikon = Icons.remove_circle_outline;
        warna = Colors.black54;
        latar = const Color(0xFFEDEEF0);
        break;
      case StatusAbsen.izin:
        teks = 'Izin';
        ikon = Icons.description_outlined;
        warna = _biru;
        latar = const Color(0xFFEBF3FF);
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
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