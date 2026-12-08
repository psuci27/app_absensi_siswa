import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class _Siswa {
  final String id;
  final String nama;
  final String nis;
  final String kelas;
  final String email;

  const _Siswa({
    required this.id,
    required this.nama,
    required this.nis,
    required this.kelas,
    required this.email,
  });

  // Membaca beberapa kemungkinan nama field di dokumen users
  factory _Siswa.dari(String id, Map<String, dynamic> d) {
    String ambil(List<String> kunci) {
      for (final k in kunci) {
        final v = d[k];
        if (v != null && v.toString().trim().isNotEmpty) {
          return v.toString().trim();
        }
      }
      return '';
    }

    final nama = ambil(['nama', 'nama_siswa']);
    return _Siswa(
      id: id,
      nama: nama.isEmpty ? 'Tanpa nama' : nama,
      nis: ambil(['nis']),
      kelas: ambil(['kelas']),
      email: ambil(['email']),
    );
  }

  String get inisial => nama
      .split(' ')
      .where((e) => e.isNotEmpty)
      .take(2)
      .map((e) => e[0].toUpperCase())
      .join();
}

class DaftarSiswaPage extends StatefulWidget {
  const DaftarSiswaPage({super.key});

  @override
  State<DaftarSiswaPage> createState() => _DaftarSiswaPageState();
}

class _DaftarSiswaPageState extends State<DaftarSiswaPage> {
  static const Color _biru = Color(0xFF1E6FFF);
  static const Color _biruMuda = Color(0xFFEBF3FF);

  final _searchController = TextEditingController();
  String _kataKunci = '';
  String? _kelas; // null = semua kelas

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ---------- Detail siswa ----------
  void _bukaDetail(_Siswa s) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _avatar(s, 52),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      s.nama,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _barisInfo(Icons.badge_outlined, 'NIS', s.nis),
              const SizedBox(height: 12),
              _barisInfo(Icons.class_outlined, 'Kelas', s.kelas),
              const SizedBox(height: 12),
              _barisInfo(Icons.email_outlined, 'Email', s.email),
            ],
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
              Text(
                isi.isEmpty ? '-' : isi,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ),
      ],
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
                  .collection('users')
                  .where('role', isEqualTo: 'siswa')
                  .snapshots(),
              builder: (context, snapshot) {
                final semua = (snapshot.data?.docs ?? [])
                    .map((d) => _Siswa.dari(d.id, d.data()))
                    .toList()
                  ..sort((a, b) =>
                      a.nama.toLowerCase().compareTo(b.nama.toLowerCase()));

                final daftarKelas = semua
                    .map((s) => s.kelas)
                    .where((k) => k.isNotEmpty)
                    .toSet()
                    .toList()
                  ..sort();

                final q = _kataKunci.toLowerCase();
                final tampil = semua.where((s) {
                  final cocokKelas = _kelas == null || s.kelas == _kelas;
                  final cocokCari = q.isEmpty ||
                      s.nama.toLowerCase().contains(q) ||
                      s.nis.toLowerCase().contains(q) ||
                      s.email.toLowerCase().contains(q);
                  return cocokKelas && cocokCari;
                }).toList();

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _header(semua.length),
                    _kolomCari(),
                    // Chip kelas hanya muncul bila ada lebih dari satu kelas
                    if (daftarKelas.length > 1) ...[
                      const SizedBox(height: 12),
                      _chipKelas(daftarKelas),
                    ],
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

  Widget _header(int jumlah) {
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
              'Daftar Siswa',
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
              color: _biruMuda,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$jumlah siswa',
              style: const TextStyle(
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

  Widget _kolomCari() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: TextField(
        controller: _searchController,
        onChanged: (v) => setState(() => _kataKunci = v.trim()),
        decoration: InputDecoration(
          hintText: 'Cari nama atau NIS',
          hintStyle: TextStyle(fontSize: 14, color: Colors.grey.shade500),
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
    );
  }

  Widget _chipKelas(List<String> daftarKelas) {
    Widget chip(String label, String? nilai) {
      final aktif = _kelas == nilai;
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => setState(() => _kelas = nilai),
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

    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          chip('Semua', null),
          for (final k in daftarKelas) chip(k, k),
        ],
      ),
    );
  }

  Widget _isi(
      AsyncSnapshot<QuerySnapshot<Map<String, dynamic>>> snapshot,
      List<_Siswa> tampil,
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
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.people_outline, size: 48, color: Colors.grey.shade400),
            const SizedBox(height: 8),
            Text(
              _kataKunci.isEmpty && _kelas == null
                  ? 'Belum ada data siswa.'
                  : 'Tidak ada siswa yang cocok.',
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      itemCount: tampil.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, i) => _kartu(tampil[i], i + 1),
    );
  }

  Widget _kartu(_Siswa s, int nomor) {
    final subJudul = [
      if (s.nis.isNotEmpty) 'NIS ${s.nis}',
      if (s.kelas.isNotEmpty) s.kelas,
    ].join(' · ');

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _bukaDetail(s),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              SizedBox(
                width: 24,
                child: Text(
                  '$nomor',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12, color: Colors.black38),
                ),
              ),
              const SizedBox(width: 8),
              _avatar(s, 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.nama,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    if (subJudul.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subJudul,
                        style: const TextStyle(
                            fontSize: 12, color: Colors.black54),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _avatar(_Siswa s, double ukuran) {
    return Container(
      width: ukuran,
      height: ukuran,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: _biruMuda,
        shape: BoxShape.circle,
      ),
      child: Text(
        s.inisial,
        style: TextStyle(
          fontSize: ukuran * 0.32,
          fontWeight: FontWeight.bold,
          color: _biru,
        ),
      ),
    );
  }
}