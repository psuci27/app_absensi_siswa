import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class DataDiriPage extends StatefulWidget {
  const DataDiriPage({super.key});

  @override
  State<DataDiriPage> createState() => _DataDiriPageState();
}

class _DataDiriPageState extends State<DataDiriPage> {
  static const Color _biru = Color(0xFF1E6FFF);
  static const Color _latar = Color(0xFFF4F6F9);

  // Data bawaan jika dokumen Firestore belum ada
  String _nama = 'Kak Kia';
  String _nis = '24208099';
  String _kelas = 'X-1';
  String _sekolah = 'SMK NEGERI 1 TALAUD';
  String _email = '';

  final TextEditingController _hpController = TextEditingController();
  String _hpAwal = '';

  bool _memuat = true;
  bool _menyimpan = false;

  User? get _user => FirebaseAuth.instance.currentUser;

  bool get _adaPerubahan => _hpController.text.trim() != _hpAwal;

  String get _inisial {
    final bagian = _nama.trim().split(RegExp(r'\s+'));
    if (bagian.isEmpty || bagian.first.isEmpty) return '?';
    if (bagian.length == 1) return bagian.first[0].toUpperCase();
    return (bagian.first[0] + bagian.last[0]).toUpperCase();
  }

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _hpController.dispose();
    super.dispose();
  }

  Future<void> _muat() async {
    _email = _user?.email ?? '-';

    try {
      final uid = _user?.uid;
      if (uid != null) {
        final doc =
        await FirebaseFirestore.instance.collection('users').doc(uid).get();
        final data = doc.data();
        if (data != null) {
          _nama = (data['nama'] ?? _nama).toString();
          _nis = (data['nis'] ?? _nis).toString();
          _kelas = (data['kelas'] ?? _kelas).toString();
          _sekolah = (data['sekolah'] ?? _sekolah).toString();
          _hpAwal = (data['no_hp'] ?? '').toString();
        }
      }
    } catch (_) {
      // Gagal baca: tetap pakai data bawaan
    }

    if (!mounted) return;
    _hpController.text = _hpAwal;
    setState(() => _memuat = false);
  }

  Future<void> _simpan() async {
    final hp = _hpController.text.trim();

    if (hp.isNotEmpty && !RegExp(r'^(\+62|62|0)8[0-9]{7,12}$').hasMatch(hp)) {
      _pesan('Nomor HP tidak valid. Contoh: 081234567890');
      return;
    }

    final uid = _user?.uid;
    if (uid == null) {
      _pesan('Sesi login tidak ditemukan');
      return;
    }

    setState(() => _menyimpan = true);
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .set({'no_hp': hp}, SetOptions(merge: true));

      if (!mounted) return;
      _hpAwal = hp;
      setState(() => _menyimpan = false);
      _pesan('Data diri berhasil disimpan');
    } catch (e) {
      if (!mounted) return;
      setState(() => _menyimpan = false);
      _pesan('Gagal menyimpan: $e');
    }
  }

  void _pesan(String teks) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _latar,
      body: SafeArea(
        child: _memuat
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 20),
              _buildAvatar(),
              const SizedBox(height: 24),
              _judulSeksi('DATA SEKOLAH'),
              _kartu([
                _barisBaca(Icons.person_outline, 'Nama lengkap', _nama),
                _barisBaca(Icons.badge_outlined, 'NIS', _nis),
                _barisBaca(Icons.class_outlined, 'Kelas', _kelas),
                _barisBaca(
                    Icons.school_outlined, 'Sekolah', _sekolah),
              ]),
              const SizedBox(height: 20),
              _judulSeksi('KONTAK'),
              _kartu([
                _barisBaca(Icons.mail_outline, 'Email', _email),
                _barisHp(),
              ]),
              const SizedBox(height: 14),
              _buildInfo(),
              const SizedBox(height: 24),
              _buildTombolSimpan(),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- Header ----------
  Widget _buildHeader() {
    return Row(
      children: [
        Material(
          color: Colors.white,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => Navigator.of(context).maybePop(),
            child: const Padding(
              padding: EdgeInsets.all(12),
              child: Icon(Icons.arrow_back_ios_new,
                  size: 18, color: Colors.black87),
            ),
          ),
        ),
        const SizedBox(width: 12),
        const Text(
          'Data Diri',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
      ],
    );
  }

  // ---------- Avatar ----------
  Widget _buildAvatar() {
    return Center(
      child: Column(
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: const BoxDecoration(
              color: _biru,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              _inisial,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 30,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _nama,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'NIS $_nis · Kelas $_kelas',
            style: const TextStyle(fontSize: 13, color: Colors.black54),
          ),
        ],
      ),
    );
  }

  Widget _judulSeksi(String teks) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        teks,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Colors.black54,
          letterSpacing: 0.3,
        ),
      ),
    );
  }

  Widget _kartu(List<Widget> isi) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          for (int i = 0; i < isi.length; i++) ...[
            isi[i],
            if (i != isi.length - 1)
              Divider(height: 1, indent: 66, color: Colors.grey.shade200),
          ],
        ],
      ),
    );
  }

  Widget _ikonKotak(IconData icon) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: const Color(0xFFEBF3FF),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: _biru, size: 20),
    );
  }

  // Baris data yang hanya bisa dibaca
  Widget _barisBaca(IconData icon, String label, String nilai) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          _ikonKotak(icon),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style:
                    const TextStyle(fontSize: 12, color: Colors.black45)),
                const SizedBox(height: 2),
                Text(
                  nilai.isEmpty ? '-' : nilai,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.lock_outline, size: 16, color: Colors.black26),
        ],
      ),
    );
  }

  // Baris nomor HP yang bisa diedit
  Widget _barisHp() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          _ikonKotak(Icons.phone_outlined),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Nomor HP',
                    style: TextStyle(fontSize: 12, color: Colors.black45)),
                TextField(
                  controller: _hpController,
                  keyboardType: TextInputType.phone,
                  maxLength: 15,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                  decoration: const InputDecoration(
                    isDense: true,
                    counterText: '',
                    hintText: 'Belum diisi',
                    hintStyle: TextStyle(color: Colors.black26),
                    contentPadding: EdgeInsets.only(top: 4),
                    border: InputBorder.none,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.edit_outlined, size: 16, color: _biru),
        ],
      ),
    );
  }

  Widget _buildInfo() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFEBF3FF),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: _biru, size: 18),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Data bergambar gembok dikelola oleh sekolah. Jika ada yang salah, hubungi admin sekolah lewat menu Bantuan.',
              style: TextStyle(
                fontSize: 12,
                color: _biru,
                fontWeight: FontWeight.w500,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTombolSimpan() {
    final aktif = _adaPerubahan && !_menyimpan;
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: aktif ? _simpan : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: _biru,
          foregroundColor: Colors.white,
          disabledBackgroundColor: Colors.grey.shade300,
          disabledForegroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: _menyimpan
            ? const SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
              strokeWidth: 2.5, color: Colors.white),
        )
            : const Text(
          'Simpan Perubahan',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}