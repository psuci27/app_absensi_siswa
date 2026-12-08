import 'package:flutter/material.dart';

class BantuanPage extends StatefulWidget {
  const BantuanPage({super.key});

  @override
  State<BantuanPage> createState() => _BantuanPageState();
}

class _FaqItem {
  final String pertanyaan;
  final String jawaban;
  const _FaqItem(this.pertanyaan, this.jawaban);
}

class _BantuanPageState extends State<BantuanPage> {
  static const Color _biru = Color(0xFF1E6FFF);
  static const Color _latar = Color(0xFFF4F6F9);

  static const List<_FaqItem> _semuaFaq = [
    _FaqItem(
      'Foto saya terus ditolak, apa yang harus dilakukan?',
      'Cari tempat yang lebih terang, tahan ponsel dengan stabil, dan pastikan wajah terlihat penuh tanpa masker atau topi.',
    ),
    _FaqItem(
      'Absen sudah ditutup, bagaimana caranya?',
      'Jendela absen hanya dibuka pada jam yang ditentukan. Jika terlewat, ajukan izin/sakit atau hubungi admin sekolah agar kehadiranmu dapat dikoreksi.',
    ),
    _FaqItem(
      'Siapa yang bisa melihat foto absen saya?',
      'Foto absenmu hanya dapat dilihat oleh guru dan admin sekolah untuk keperluan verifikasi kehadiran.',
    ),
    _FaqItem(
      'Bagaimana jika koneksi internet terputus?',
      'Pastikan koneksi internet stabil sebelum mengirim absen. Jika gagal terkirim, coba lagi setelah koneksi kembali normal selama jendela absen masih terbuka.',
    ),
  ];

  final TextEditingController _cariController = TextEditingController();
  String _kataKunci = '';

  // Pertanyaan yang sedang terbuka (awalnya yang pertama, sesuai desain)
  String? _terbuka = _semuaFaq.first.pertanyaan;

  @override
  void dispose() {
    _cariController.dispose();
    super.dispose();
  }

  List<_FaqItem> get _hasilFilter {
    final k = _kataKunci.trim().toLowerCase();
    if (k.isEmpty) return _semuaFaq;
    return _semuaFaq
        .where((f) =>
    f.pertanyaan.toLowerCase().contains(k) ||
        f.jawaban.toLowerCase().contains(k))
        .toList();
  }

  void _hubungiAdmin() {
    // TODO: buka WhatsApp / email admin (mis. dengan paket url_launcher)
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Menghubungi admin sekolah...')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasil = _hasilFilter;

    return Scaffold(
      backgroundColor: _latar,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 16),
              _buildPencarian(),
              const SizedBox(height: 16),
              _buildLangkah(),
              const SizedBox(height: 20),
              const Text(
                'Pertanyaan Umum',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 10),
              _buildDaftarFaq(hasil),
              const SizedBox(height: 16),
              _buildButuhBantuan(),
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
          'Bantuan',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
      ],
    );
  }

  // ---------- Kolom pencarian ----------
  Widget _buildPencarian() {
    return TextField(
      controller: _cariController,
      onChanged: (v) => setState(() => _kataKunci = v),
      style: const TextStyle(fontSize: 14),
      decoration: InputDecoration(
        hintText: 'Cari pertanyaan...',
        hintStyle: const TextStyle(color: Colors.black45),
        prefixIcon: const Icon(Icons.search, color: Colors.black54),
        suffixIcon: _kataKunci.isEmpty
            ? null
            : IconButton(
          icon: const Icon(Icons.close, size: 18, color: Colors.black54),
          onPressed: () {
            _cariController.clear();
            setState(() => _kataKunci = '');
          },
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.grey.shade400),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _biru, width: 1.5),
        ),
      ),
    );
  }

  // ---------- Kartu 3 langkah ----------
  Widget _buildLangkah() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F0FE),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Cara absen dalam 3 langkah',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: _biru,
            ),
          ),
          const SizedBox(height: 14),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _LangkahItem(
                  nomor: 1,
                  teks: 'Buka kamera lewat Absen Sekarang',
                ),
              ),
              Expanded(
                child: _LangkahItem(
                  nomor: 2,
                  teks: 'Posisikan wajah di dalam bingkai',
                ),
              ),
              Expanded(
                child: _LangkahItem(
                  nomor: 3,
                  teks: 'Periksa foto lalu kirim absen',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------- Daftar FAQ ----------
  Widget _buildDaftarFaq(List<_FaqItem> daftar) {
    if (daftar.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 32),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Column(
          children: [
            Icon(Icons.search_off, size: 36, color: Colors.black26),
            SizedBox(height: 8),
            Text(
              'Pertanyaan tidak ditemukan',
              style: TextStyle(fontSize: 13, color: Colors.black54),
            ),
          ],
        ),
      );
    }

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
          for (int i = 0; i < daftar.length; i++) ...[
            _buildFaqTile(daftar[i]),
            if (i != daftar.length - 1)
              Divider(height: 1, color: Colors.grey.shade200),
          ],
        ],
      ),
    );
  }

  Widget _buildFaqTile(_FaqItem faq) {
    final buka = _terbuka == faq.pertanyaan;

    return InkWell(
      onTap: () => setState(() => _terbuka = buka ? null : faq.pertanyaan),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    faq.pertanyaan,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                      height: 1.35,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  buka
                      ? Icons.keyboard_arrow_up
                      : Icons.keyboard_arrow_down,
                  color: Colors.black54,
                ),
              ],
            ),
            AnimatedCrossFade(
              duration: const Duration(milliseconds: 180),
              crossFadeState:
              buka ? CrossFadeState.showSecond : CrossFadeState.showFirst,
              firstChild: const SizedBox(width: double.infinity),
              secondChild: Padding(
                padding: const EdgeInsets.only(top: 10, right: 24),
                child: Text(
                  faq.jawaban,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Colors.black54,
                    height: 1.45,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- Masih butuh bantuan ----------
  Widget _buildButuhBantuan() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Masih butuh bantuan?',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _hubungiAdmin,
              icon: const Icon(Icons.chat_bubble_outline, size: 18),
              label: const Text(
                'Hubungi Admin Sekolah',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _biru,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Satu langkah (lingkaran bernomor + teks)
class _LangkahItem extends StatelessWidget {
  final int nomor;
  final String teks;

  const _LangkahItem({required this.nomor, required this.teks});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: const BoxDecoration(
            color: Color(0xFF1E6FFF),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            '$nomor',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            teks,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11.5,
              color: Colors.black87,
              height: 1.3,
            ),
          ),
        ),
      ],
    );
  }
}