import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class UbahKataSandiPage extends StatefulWidget {
  const UbahKataSandiPage({super.key});

  @override
  State<UbahKataSandiPage> createState() => _UbahKataSandiPageState();
}

class _UbahKataSandiPageState extends State<UbahKataSandiPage> {
  static const Color _biru = Color(0xFF1E6FFF);
  static const Color _latar = Color(0xFFF4F6F9);

  final TextEditingController _sandiLamaController = TextEditingController();
  final TextEditingController _sandiBaruController = TextEditingController();
  final TextEditingController _konfirmasiController = TextEditingController();

  bool _obscureLama = true;
  bool _obscureBaru = true;
  bool _obscureKonfirmasi = true;
  bool _menyimpan = false;

  @override
  void dispose() {
    _sandiLamaController.dispose();
    _sandiBaruController.dispose();
    _konfirmasiController.dispose();
    super.dispose();
  }

  Future<void> _ubahSandi() async {
    final sandiLama = _sandiLamaController.text.trim();
    final sandiBaru = _sandiBaruController.text.trim();
    final konfirmasi = _konfirmasiController.text.trim();

    if (sandiLama.isEmpty || sandiBaru.isEmpty || konfirmasi.isEmpty) {
      _pesan('Semua kolom wajib diisi!');
      return;
    }

    if (sandiBaru.length < 6) {
      _pesan('Kata sandi baru minimal harus 6 karakter.');
      return;
    }

    if (sandiBaru != konfirmasi) {
      _pesan('Konfirmasi kata sandi baru tidak cocok.');
      return;
    }

    setState(() => _menyimpan = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null || user.email == null) {
        throw 'Sesi pengguna tidak ditemukan.';
      }

      // 1. Re-authenticate pengguna dengan kata sandi lama
      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: sandiLama,
      );
      await user.reauthenticateWithCredential(credential);

      // 2. Perbarui ke kata sandi baru
      await user.updatePassword(sandiBaru);

      if (!mounted) return;
      setState(() => _menyimpan = false);

      _pesan('Kata sandi berhasil diperbarui!');
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _menyimpan = false);

      String pesanError = 'Gagal memperbarui kata sandi.';
      if (e.toString().contains('wrong-password') || e.toString().contains('invalid-credential')) {
        pesanError = 'Kata sandi lama salah.';
      }
      _pesan(pesanError);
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
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 24),

              // Formulir Ubah Sandi
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.02),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInputLabel('Kata Sandi Lama'),
                    _buildPasswordField(
                      controller: _sandiLamaController,
                      hintText: 'Masukkan kata sandi lama',
                      obscure: _obscureLama,
                      onToggle: () => setState(() => _obscureLama = !_obscureLama),
                    ),
                    const SizedBox(height: 16),

                    _buildInputLabel('Kata Sandi Baru'),
                    _buildPasswordField(
                      controller: _sandiBaruController,
                      hintText: 'Minimal 6 karakter',
                      obscure: _obscureBaru,
                      onToggle: () => setState(() => _obscureBaru = !_obscureBaru),
                    ),
                    const SizedBox(height: 16),

                    _buildInputLabel('Konfirmasi Kata Sandi Baru'),
                    _buildPasswordField(
                      controller: _konfirmasiController,
                      hintText: 'Ulangi kata sandi baru',
                      obscure: _obscureKonfirmasi,
                      onToggle: () => setState(() => _obscureKonfirmasi = !_obscureKonfirmasi),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _buildInfoBox(),
              const SizedBox(height: 24),
              _buildTombolSimpan(),
            ],
          ),
        ),
      ),
    );
  }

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
              child: Icon(Icons.arrow_back_ios_new, size: 18, color: Colors.black87),
            ),
          ),
        ),
        const SizedBox(width: 12),
        const Text(
          'Ubah Kata Sandi',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
      ],
    );
  }

  Widget _buildInputLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Colors.black54,
        ),
      ),
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required String hintText,
    required bool obscure,
    required VoidCallback onToggle,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      style: const TextStyle(fontSize: 14, color: Colors.black87),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: const TextStyle(color: Colors.black26),
        filled: true,
        fillColor: const Color(0xFFF9FAFB),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _biru, width: 1.5),
        ),
        suffixIcon: IconButton(
          icon: Icon(
            obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            color: Colors.grey,
            size: 20,
          ),
          onPressed: onToggle,
        ),
      ),
    );
  }

  Widget _buildInfoBox() {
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
              'Pastikan kata sandi baru Anda mudah diingat namun tetap aman untuk melindungi akun absensi.',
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
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: _menyimpan ? null : _ubahSandi,
        style: ElevatedButton.styleFrom(
          backgroundColor: _biru,
          foregroundColor: Colors.white,
          disabledBackgroundColor: Colors.grey.shade300,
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
            strokeWidth: 2.5,
            color: Colors.white,
          ),
        )
            : const Text(
          'Simpan Kata Sandi',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}