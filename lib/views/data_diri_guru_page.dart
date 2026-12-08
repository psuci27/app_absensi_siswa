import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class DataDiriGuruPage extends StatefulWidget {
  const DataDiriGuruPage({super.key});

  @override
  State<DataDiriGuruPage> createState() => _DataDiriGuruPageState();
}

class _DataDiriGuruPageState extends State<DataDiriGuruPage> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _nipController = TextEditingController();
  final _mapelController = TextEditingController();

  bool _memuat = true;
  bool _menyimpan = false;

  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? '';
  String get _email => FirebaseAuth.instance.currentUser?.email ?? '-';

  @override
  void initState() {
    super.initState();
    _muatData();
  }

  @override
  void dispose() {
    _namaController.dispose();
    _nipController.dispose();
    _mapelController.dispose();
    super.dispose();
  }

  Future<void> _muatData() async {
    try {
      if (_uid.isNotEmpty) {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(_uid)
            .get();
        final data = doc.data() ?? <String, dynamic>{};
        _namaController.text = (data['nama'] ?? '').toString();
        _nipController.text = (data['nip'] ?? '').toString();
        _mapelController.text = (data['mapel'] ?? '').toString();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat data: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    if (_uid.isEmpty) return;

    setState(() => _menyimpan = true);

    try {
      // merge: hanya tiga field ini yang diubah, field lain (misalnya role) tidak tersentuh
      await FirebaseFirestore.instance.collection('users').doc(_uid).set({
        'nama': _namaController.text.trim(),
        'nip': _nipController.text.trim(),
        'mapel': _mapelController.text.trim(),
      }, SetOptions(merge: true));

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Data diri berhasil disimpan'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _menyimpan = false);
    }
  }

  InputDecoration _dekorasi(String label, IconData icon, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        title: const Text('Data Diri'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      body: _memuat
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Email (tidak bisa diubah dari sini)
                  TextFormField(
                    initialValue: _email,
                    enabled: false,
                    decoration: _dekorasi('Email', Icons.email_outlined),
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _namaController,
                    textCapitalization: TextCapitalization.words,
                    decoration: _dekorasi(
                      'Nama Lengkap',
                      Icons.person_outline,
                      hint: 'Contoh: Budi Santoso, S.Pd',
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Nama tidak boleh kosong';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _nipController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: _dekorasi(
                      'NIP',
                      Icons.badge_outlined,
                      hint: 'Hanya angka',
                    ),
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _mapelController,
                    textCapitalization: TextCapitalization.words,
                    decoration: _dekorasi(
                      'Mata Pelajaran',
                      Icons.menu_book_outlined,
                      hint: 'Contoh: Informatika',
                    ),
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
                        'Simpan Perubahan',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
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