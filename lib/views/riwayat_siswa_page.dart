import 'package:flutter/material.dart';

import 'beranda_siswa_page.dart';

class RiwayatSiswaPage extends StatefulWidget {
  /// Opsional: dipakai kalau halaman ini berada di dalam bottom navigation.
  /// Contoh: RiwayatSiswaPage(onKembali: () => setState(() => _index = 0))
  final VoidCallback? onKembali;

  const RiwayatSiswaPage({super.key, this.onKembali});

  @override
  State<RiwayatSiswaPage> createState() => _RiwayatSiswaPageState();
}

class _RiwayatSiswaPageState extends State<RiwayatSiswaPage> {
  static const List<String> _namaBulan = [
    'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
    'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
  ];

  // Bulan yang sedang ditampilkan (awal: Oktober 2026)
  DateTime _selectedMonth = DateTime(2026, 10);

  // Bulan berjalan sebagai batas maksimal navigasi
  DateTime get _currentMonth {
    final now = DateTime.now();
    return DateTime(now.year, now.month);
  }

  bool get _canGoNext => _selectedMonth.isBefore(_currentMonth);

  // Sementara data hanya tersedia untuk Oktober 2026
  bool get _hasData =>
      _selectedMonth.year == 2026 && _selectedMonth.month == 10;

  String get _labelBulan =>
      '${_namaBulan[_selectedMonth.month - 1]} ${_selectedMonth.year}';

  void _bulanSebelumnya() {
    setState(() {
      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1);
    });
  }

  void _bulanBerikutnya() {
    if (!_canGoNext) return;
    setState(() {
      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1);
    });
  }

  // Kembali ke Beranda
  void _kembaliKeBeranda() {
    // 1. Dipanggil dari bottom navigation
    if (widget.onKembali != null) {
      widget.onKembali!();
      return;
    }
    // 2. Halaman dibuka lewat Navigator.push
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }
    // 3. Cadangan: buka Beranda langsung
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const BerandaSiswaPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9), // Latar belakang abu-abu lembut
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Tombol Kembali + Judul Halaman
              Row(
                children: [
                  Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: _kembaliKeBeranda,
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
                  const Text(
                    'Riwayat Kehadiran',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 2. Pemilih Bulan
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left, color: Colors.grey),
                      tooltip: 'Bulan sebelumnya',
                      onPressed: _bulanSebelumnya,
                      constraints: const BoxConstraints(),
                      padding: EdgeInsets.zero,
                    ),
                    Text(
                      _labelBulan,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.chevron_right,
                        color: _canGoNext ? Colors.grey : Colors.grey.shade300,
                      ),
                      tooltip: 'Bulan berikutnya',
                      onPressed: _canGoNext ? _bulanBerikutnya : null,
                      constraints: const BoxConstraints(),
                      padding: EdgeInsets.zero,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 3. Tombol Filter Status
              Center(
                child: ElevatedButton(
                  onPressed: () {},
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E6FFF),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                  ),
                  child: const Text(
                    'Semua Status',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 4. Kartu Ringkasan Statistik Kehadiran
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    // Indikator Lingkaran Persentase
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 70,
                          height: 70,
                          child: CircularProgressIndicator(
                            value: _hasData ? 0.95 : 0,
                            backgroundColor: const Color(0xFFE6F4EA),
                            color: const Color(0xFF0D9488), // Warna hijau teal
                            strokeWidth: 8,
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _hasData ? '95%' : '0%',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0D9488),
                              ),
                            ),
                            const Text(
                              'hadir',
                              style: TextStyle(fontSize: 10, color: Colors.grey),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(width: 20),
                    // Detail Statistik Text
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              _buildStatItem(Icons.check, 'Hadir',
                                  _hasData ? '18' : '0', Colors.green.shade700),
                              const SizedBox(width: 16),
                              _buildStatItem(Icons.access_time, 'Telat',
                                  _hasData ? '2' : '0', Colors.amber.shade800),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              _buildStatItem(Icons.description_outlined, 'Izin',
                                  _hasData ? '1' : '0', Colors.blue.shade700),
                              const SizedBox(width: 24),
                              _buildStatItem(Icons.close, 'Alpa', '0',
                                  Colors.red.shade700),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Keterangan / Instruksi
              const Text(
                'Ketuk baris untuk melihat bukti foto',
                style: TextStyle(fontSize: 12, color: Colors.black54),
              ),
              const SizedBox(height: 12),

              // 5. Daftar Riwayat Item
              if (_hasData) ..._buildRiwayatOktober() else _buildEmptyState(),
            ],
          ),
        ),
      ),
    );
  }

  // Daftar riwayat (data contoh Oktober 2026)
  List<Widget> _buildRiwayatOktober() {
    return [
      _buildHistoryItem(
        icon: Icons.person,
        isImageIcon: true,
        title: 'Jumat, 9 Okt',
        subtitle: '06.48',
        statusLabel: 'Hadir',
        statusBg: const Color(0xFFE6F4EA),
        statusText: Colors.green.shade800,
        statusIcon: Icons.check,
      ),
      const SizedBox(height: 10),
      _buildHistoryItem(
        icon: Icons.person,
        isImageIcon: true,
        title: 'Kamis, 8 Okt',
        subtitle: '07.21',
        statusLabel: 'Terlambat',
        statusBg: const Color(0xFFFEF3C7),
        statusText: Colors.amber.shade900,
        statusIcon: Icons.access_time,
      ),
      const SizedBox(height: 10),
      _buildHistoryItem(
        icon: Icons.insert_drive_file_outlined,
        isImageIcon: false,
        title: 'Rabu, 7 Okt',
        subtitle: 'Surat izin terlampir',
        statusLabel: 'Izin',
        statusBg: const Color(0xFFEBF3FF),
        statusText: Colors.blue.shade800,
        statusIcon: Icons.description_outlined,
      ),
      const SizedBox(height: 10),
      _buildHistoryItem(
        icon: Icons.person,
        isImageIcon: true,
        title: 'Selasa, 6 Okt',
        subtitle: '06.41',
        statusLabel: 'Hadir',
        statusBg: const Color(0xFFE6F4EA),
        statusText: Colors.green.shade800,
        statusIcon: Icons.check,
      ),
      const SizedBox(height: 10),
      _buildHistoryItem(
        icon: Icons.person,
        isImageIcon: true,
        title: 'Senin, 5 Okt',
        subtitle: '06.55',
        statusLabel: 'Hadir',
        statusBg: const Color(0xFFE6F4EA),
        statusText: Colors.green.shade800,
        statusIcon: Icons.check,
      ),
      const SizedBox(height: 16),
    ];
  }

  // Tampilan saat bulan tidak memiliki data
  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(Icons.event_busy, size: 40, color: Colors.grey.shade400),
          const SizedBox(height: 8),
          const Text(
            'Belum ada riwayat di bulan ini',
            style: TextStyle(fontSize: 13, color: Colors.black54),
          ),
        ],
      ),
    );
  }

  // Widget Pembantu untuk Statistik Ringkasan
  Widget _buildStatItem(
      IconData icon, String label, String count, Color color) {
    return Row(
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(
          '$label ',
          style: const TextStyle(fontSize: 12, color: Colors.black54),
        ),
        Text(
          count,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  // Widget Pembantu untuk Baris Riwayat Kehadiran
  Widget _buildHistoryItem({
    required IconData icon,
    required bool isImageIcon,
    required String title,
    required String subtitle,
    required String statusLabel,
    required Color statusBg,
    required Color statusText,
    required IconData statusIcon,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.01),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Icon atau Kotak Avatar di Kiri
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: isImageIcon
                  ? Colors.grey.shade200
                  : const Color(0xFFEBF3FF),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              color: isImageIcon
                  ? Colors.grey.shade600
                  : const Color(0xFF1E6FFF),
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          // Informasi Tanggal dan Waktu / Keterangan
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 12, color: Colors.black45),
              ),
            ],
          ),
          const Spacer(),
          // Badge Status (Hadir / Telat / Izin)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: statusBg,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Icon(statusIcon, size: 12, color: statusText),
                const SizedBox(width: 4),
                Text(
                  statusLabel,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: statusText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Icon Panah Kanan
          const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
        ],
      ),
    );
  }
}