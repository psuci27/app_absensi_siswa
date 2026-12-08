import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class UbahKataSandiGuruPage extends StatefulWidget {
  const UbahKataSandiGuruPage({super.key});

  @override
  State<UbahKataSandiGuruPage> createState() => _UbahKataSandiGuruPageState();
}

class _UbahKataSandiGuruPageState extends State<UbahKataSandiGuruPage> {
  final _formKey = GlobalKey<FormState>();
  final _lamaController = TextEditingController();
  final _baruController = TextEditingController();
  final _konfirmasiController = TextEditingController();

  bool _lihatLama = false;
  bool _lihatBaru = false;
  bool _lihatKonfirmasi = false;
  bool _menyimpan = false;

  @override
  void dispose() {
    _lamaController.dispose();
    _baruController.dispose();
    _konfirmasiController.dispose();
    super.dispose();
  }

  String _pesanError(FirebaseAuthException e) {
    switch (e.code) {
      case 'wrong-password':
      case 'invalid-credential':
      case 'invalid-login-credentials':
        return 'Kata sandi saat ini salah';
      case 'weak-password':
        return 'Kata sandi baru terlalu lemah';
      case 'requires-recent-login':
        return 'Sesi sudah terlalu lama. Silakan keluar, masuk lagi, lalu coba kembali';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Coba lagi beberapa saat lagi';
      default:
        return e.message ?? 'Terjadi kesalahan, coba lagi';
    }
  }

  void _pesan(String teks, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(teks),
        backgroundColor: error ? Colors.red : Colors.green,
      ),
    );
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;

    final user = FirebaseAuth.instance.currentUser;
    final email = user?.email;
    if (user == null || email == null) {
      _pesan('Sesi tidak valid, silakan login ulang', error: true);
      return;
    }

    setState(() => _menyimpan = true);

    try {
      // 1. Pastikan kata sandi lama benar
      final kredensial = EmailAuthProvider.credential(
        email: email,
        password: _lamaController.text.trim(),
      );
      await user.reauthenticateWithCredential(kredensial);

      // 2. Ganti dengan kata sandi baru
      await user.updatePassword(_baruController.text.trim());

      if (!mounted) return;
      _pesan('Kata sandi berhasil diubah');
      Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      if (mounted) _pesan(_pesanError(e), error: true);
    } catch (e) {
      if (mounted) _pesan('Gagal mengubah kata sandi: $e', error: true);
    } finally {
      if (mounted) setState(() => _menyimpan = false);
    }
  }

  InputDecoration _dekorasi({
    required String label,
    required bool terlihat,
    required VoidCallback onToggle,
  }) {
    return InputDecoration(
      labelText: label,
      prefixIcon: const Icon(Icons.lock_outline),
      suffixIcon: IconButton(
        icon: Icon(
          terlihat ? Icons.visibility_outlined : Icons.visibility_off_outlined,
        ),
        onPressed: onToggle,
      ),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        title: const Text('Ubah Kata Sandi'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Catatan
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.info_outline,
                            size: 18, color: Colors.blue.shade700),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Masukkan kata sandi saat ini, lalu kata sandi baru '
                                'minimal 6 karakter.',
                            style: TextStyle(
                                fontSize: 12, color: Colors.blue.shade700),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  TextFormField(
                    controller: _lamaController,
                    obscureText: !_lihatLama,
                    decoration: _dekorasi(
                      label: 'Kata sandi saat ini',
                      terlihat: _lihatLama,
                      onToggle: () => setState(() => _lihatLama = !_lihatLama),
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Kata sandi saat ini wajib diisi';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _baruController,
                    obscureText: !_lihatBaru,
                    decoration: _dekorasi(
                      label: 'Kata sandi baru',
                      terlihat: _lihatBaru,
                      onToggle: () => setState(() => _lihatBaru = !_lihatBaru),
                    ),
                    validator: (v) {
                      final baru = (v ?? '').trim();
                      if (baru.isEmpty) return 'Kata sandi baru wajib diisi';
                      if (baru.length < 6) return 'Minimal 6 karakter';
                      if (baru == _lamaController.text.trim()) {
                        return 'Tidak boleh sama dengan kata sandi saat ini';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _konfirmasiController,
                    obscureText: !_lihatKonfirmasi,
                    decoration: _dekorasi(
                      label: 'Ulangi kata sandi baru',
                      terlihat: _lihatKonfirmasi,
                      onToggle: () =>
                          setState(() => _lihatKonfirmasi = !_lihatKonfirmasi),
                    ),
                    validator: (v) {
                      if ((v ?? '').trim() != _baruController.text.trim()) {
                        return 'Konfirmasi tidak sama dengan kata sandi baru';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 28),

                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _menyimpan ? null : _simpan,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue.shade600,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: _menyimpan
                          ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                          : const Text(
                        'Simpan Kata Sandi',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}