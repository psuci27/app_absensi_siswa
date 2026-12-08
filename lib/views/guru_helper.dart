import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

const List<String> _namaBulan = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

/// Mengubah '2026-11-22' menjadi '22 Nov 2026'
String formatTanggal(String? iso) {
  if (iso == null || iso.length < 10) return '-';
  final bagian = iso.substring(0, 10).split('-');
  if (bagian.length != 3) return iso;
  final bulan = int.tryParse(bagian[1]) ?? 0;
  if (bulan < 1 || bulan > 12) return iso;
  return '${int.tryParse(bagian[2]) ?? bagian[2]} ${_namaBulan[bulan - 1]} ${bagian[0]}';
}

/// Menampilkan nama siswa berdasarkan uid (diambil dari users/{uid}, field 'nama').
/// Kalau belum ada, tampil "Siswa SMKN 1 Talaud".
class NamaSiswa extends StatefulWidget {
  final String uid;
  final TextStyle? style;

  const NamaSiswa({super.key, required this.uid, this.style});

  @override
  State<NamaSiswa> createState() => _NamaSiswaState();
}

class _NamaSiswaState extends State<NamaSiswa> {
  late final Future<DocumentSnapshot<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _future = FirebaseFirestore.instance
        .collection('users')
        .doc(widget.uid.isEmpty ? 'tidak_ada' : widget.uid)
        .get();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future: _future,
      builder: (context, snapshot) {
        final nama = snapshot.data?.data()?['nama']?.toString();
        return Text(
          (nama == null || nama.isEmpty) ? 'Siswa SMKN 1 Talaud' : nama,
          style: widget.style,
          overflow: TextOverflow.ellipsis,
        );
      },
    );
  }
}

/// Lencana status berwarna (Hadir, Terlambat, Ditolak, Disetujui, Menunggu ...)
class StatusBadge extends StatelessWidget {
  final String label;

  const StatusBadge(this.label, {super.key});

  Color get _warna {
    switch (label) {
      case 'Hadir':
      case 'Disetujui':
        return Colors.green.shade700;
      case 'Terlambat':
        return Colors.amber.shade800;
      case 'Ditolak':
        return Colors.red.shade700;
      default:
        return Colors.purple.shade700;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _warna.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _warna.withOpacity(0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: _warna,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}