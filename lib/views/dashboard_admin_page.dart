import 'package:flutter/material.dart';
import 'data_master_page.dart';
import 'admin_tools.dart';
import 'ekspor_template.dart';
import 'rekap_page.dart';
import 'logo_siap.dart';

const _bg = Color(0xFFF1F3F9);
const _line = Color(0xFFE3E7EF);
const _text = Color(0xFF1B2030);
const _muted = Color(0xFF6B7385);
const _blue = Color(0xFF1D5FD8);
const _blueSoft = Color(0xFFE6EFFC);
const _warnBg = Color(0xFFFDF3E1);
const _warnText = Color(0xFF8A5A00);
const _danger = Color(0xFFD93025);
const _dangerSoft = Color(0xFFFCE8E6);

void _keEksporTemplate(BuildContext context) => Navigator.push(
  context,
  MaterialPageRoute(builder: (_) => const EksporTemplatePage()),
);

// ---------------------------------------------------------------- Keluar
Future<void> _konfirmasiKeluar(BuildContext context) async {
  final yakin = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Keluar', style: TextStyle(fontSize: 16)),
      content: const Text('Apakah kamu yakin ingin keluar dari akun ini?',
          style: TextStyle(fontSize: 12)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: _danger),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Keluar'),
        ),
      ],
    ),
  );

  if (yakin != true) return;

  // TODO: hapus sesi/token di sini sesuai sistem autentikasi kamu, misalnya:
  // await FirebaseAuth.instance.signOut();
  // await Supabase.instance.client.auth.signOut();
  // await storage.delete(key: 'token');

  if (!context.mounted) return;
  // Kembali ke halaman login dan hapus seluruh riwayat navigasi.
  // Sesuaikan '/login' dengan nama route aplikasimu, atau ganti dengan:
  // Navigator.of(context).pushAndRemoveUntil(
  //   MaterialPageRoute(builder: (_) => const LoginPage()), (route) => false);
  Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
}

class DashboardAdminPage extends StatelessWidget {
  const DashboardAdminPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: Row(
        children: [
          const _Sidebar(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: LayoutBuilder(
                builder: (context, c) {
                  final w = c.maxWidth;
                  final wide = w >= 900;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _TopBar(),
                      const SizedBox(height: 16),
                      _grid(w, w >= 700 ? 4 : 2, 12, const [
                        _StatCard('Total Siswa Aktif', Icons.person_outline),
                        _StatCard('Guru & Staf', Icons.school_outlined),
                        _StatCard('Kelas', Icons.apartment_outlined),
                        _StatCard('Akun Belum Aktif', Icons.shield_outlined),
                      ]),
                      const SizedBox(height: 16),
                      wide
                          ? Row(children: [
                        const Expanded(child: _TodayCard()),
                        const SizedBox(width: 12),
                        _actionButtons(context),
                      ])
                          : Column(children: [
                        const _TodayCard(),
                        const SizedBox(height: 12),
                        _actionButtons(context),
                      ]),
                      const SizedBox(height: 16),
                      const Text('Data Master',
                          style: TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w600, color: _text)),
                      const SizedBox(height: 8),
                      _grid(w, w >= 900 ? 6 : (w >= 600 ? 3 : 2), 12, const [
                        _MasterCard(kSiswa),
                        _MasterCard(kGuru),
                        _MasterCard(kKelas),
                        _MasterCard(kTahunAjaran),
                        _MasterCard(kJamAbsen),
                        _MasterCard(kHariLibur),
                      ]),
                      const SizedBox(height: 12),
                      const _AkunCard(),
                      const SizedBox(height: 16),
                      wide
                          ? const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: _PerluDirapikan()),
                          SizedBox(width: 12),
                          Expanded(child: _AktivitasTerakhir()),
                        ],
                      )
                          : const Column(children: [
                        _PerluDirapikan(),
                        SizedBox(height: 12),
                        _AktivitasTerakhir(),
                      ]),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Widget _grid(double width, int cols, double gap, List<Widget> items) {
    final itemW = (width - gap * (cols - 1)) / cols;
    return Wrap(
      spacing: gap,
      runSpacing: gap,
      children: items.map((e) => SizedBox(width: itemW, child: e)).toList(),
    );
  }

  static Widget _actionButtons(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _Btn('Tambah Data',
            icon: Icons.add,
            style: _BtnStyle.primary,
            onTap: () => aksiTambahData(context)),
        _Btn('Impor Excel/CSV',
            icon: Icons.upload_outlined,
            style: _BtnStyle.outline,
            onTap: () => aksiImpor(context)),
        _Btn('Ekspor Data',
            icon: Icons.download_outlined, onTap: () => _keEksporTemplate(context)),
        _Btn('Unduh Template',
            icon: Icons.description_outlined,
            onTap: () => _keEksporTemplate(context)),
      ],
    );
  }
}

// ---------------------------------------------------------------- Sidebar
class _Sidebar extends StatelessWidget {
  const _Sidebar();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 150,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: _line)),
      ),
      padding: const EdgeInsets.fromLTRB(10, 16, 10, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const LogoSiap(),
          const SizedBox(height: 18),
          // Menu utama (bisa di-scroll jika layar pendek)
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _NavItem('Dashboard', Icons.dashboard_outlined, active: true),
                  _NavItem('Data Master', Icons.storage_outlined,
                      onTap: () => _keEksporTemplate(context)),
                  _NavItem('Hasil Absen', Icons.photo_camera_outlined,
                      onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const HasilAbsenPage()))),
                  _NavItem('Rekap', Icons.bar_chart,
                      onTap: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const RekapPage()))),
                ],
              ),
            ),
          ),
          const Divider(color: _line, height: 16),
          // Tombol keluar di bagian bawah sidebar
          _NavItem('Keluar', Icons.logout,
              danger: true, onTap: () => _konfirmasiKeluar(context)),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;
  final bool danger;
  final VoidCallback? onTap;
  const _NavItem(this.label, this.icon,
      {this.active = false, this.danger = false, this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = danger ? _danger : (active ? _blue : _muted);
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      hoverColor: danger ? _dangerSoft : null,
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: active ? _blueSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Text(label,
              style: TextStyle(
                  fontSize: 11,
                  color: color,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w400)),
        ]),
      ),
    );
  }
}

// ---------------------------------------------------------------- Top bar
class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Dashboard Admin',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _text)),
              Text('[Hari, tanggal]', style: TextStyle(fontSize: 10, color: _muted)),
            ],
          ),
        ),
        const NotifButton(),
        const SizedBox(width: 8),
        // Profil "Ka Kia" kini membuka menu berisi opsi Keluar
        PopupMenuButton<String>(
          tooltip: 'Menu akun',
          offset: const Offset(0, 40),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          onSelected: (value) {
            if (value == 'keluar') _konfirmasiKeluar(context);
          },
          itemBuilder: (context) => const [
            PopupMenuItem<String>(
              value: 'keluar',
              child: Row(
                children: [
                  Icon(Icons.logout, size: 16, color: _danger),
                  SizedBox(width: 8),
                  Text('Keluar',
                      style: TextStyle(fontSize: 11, color: _danger)),
                ],
              ),
            ),
          ],
          child: _box(
            const Row(mainAxisSize: MainAxisSize.min, children: [
              CircleAvatar(
                radius: 11,
                backgroundColor: _blueSoft,
                child: Text('A',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: _blue)),
              ),
              SizedBox(width: 8),
              Text('Ka Kia', style: TextStyle(fontSize: 11, color: _text)),
              SizedBox(width: 4),
              Icon(Icons.keyboard_arrow_down, size: 14, color: _muted),
            ]),
            pad: 8,
          ),
        ),
      ],
    );
  }

  Widget _box(Widget child, {double? w, double pad = 0}) => Container(
    width: w,
    height: 34,
    padding: EdgeInsets.symmetric(horizontal: pad),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: _line),
      borderRadius: BorderRadius.circular(10),
    ),
    child: child,
  );
}

// ---------------------------------------------------------------- Shared
class _Card extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const _Card({required this.child, this.padding = const EdgeInsets.all(12)});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration:
    BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
    child: child,
  );
}

class _IconCircle extends StatelessWidget {
  final IconData icon;
  final double size;
  const _IconCircle(this.icon, {this.size = 28});

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: const BoxDecoration(color: _blueSoft, shape: BoxShape.circle),
    child: Icon(icon, size: 15, color: _blue),
  );
}

enum _BtnStyle { normal, primary, outline, soft }

class _Btn extends StatelessWidget {
  final String label;
  final IconData? icon;
  final _BtnStyle style;
  final VoidCallback onTap;
  final bool expand;
  const _Btn(this.label,
      {this.icon, this.style = _BtnStyle.normal, required this.onTap, this.expand = false});

  @override
  Widget build(BuildContext context) {
    Color bg = Colors.white, fg = _text, border = _line;
    FontWeight fw = FontWeight.w500;
    switch (style) {
      case _BtnStyle.primary:
        bg = _blue;
        fg = Colors.white;
        border = _blue;
        fw = FontWeight.w600;
        break;
      case _BtnStyle.outline:
        bg = const Color(0xFFF4F8FF);
        fg = _blue;
        border = _blue;
        break;
      case _BtnStyle.soft:
        bg = _blueSoft;
        fg = _blue;
        border = _blueSoft;
        fw = FontWeight.w600;
        break;
      case _BtnStyle.normal:
        break;
    }
    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[Icon(icon, size: 14, color: fg), const SizedBox(width: 6)],
              Text(label, style: TextStyle(fontSize: 10, color: fg, fontWeight: fw)),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- Stat & today
class _StatCard extends StatelessWidget {
  final String label;
  final IconData icon;
  const _StatCard(this.label, this.icon);

  @override
  Widget build(BuildContext context) => _Card(
    padding: const EdgeInsets.all(14),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('[n]',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: _text)),
            Text(label, style: const TextStyle(fontSize: 9, color: _muted)),
          ],
        ),
        _IconCircle(icon, size: 26),
      ],
    ),
  );
}

class _TodayCard extends StatelessWidget {
  const _TodayCard();

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: DataStore.version,
    builder: (context, version, child) {
      final r = ringkasAbsenHariIni();
      return _Card(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Absensi hari ini',
                      style: TextStyle(fontSize: 9, color: _muted)),
                  const SizedBox(height: 3),
                  Text(
                    'Hadir ${r['Hadir']} · Tidak hadir ${r['Tidak hadir']} · '
                        'Perlu verifikasi ${r['Perlu verifikasi']}',
                    style: const TextStyle(fontSize: 11, color: _text),
                  ),
                ],
              ),
            ),
            InkWell(
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const HasilAbsenPage())),
              child: const Text('Lihat Hasil Absen',
                  style: TextStyle(
                      fontSize: 10, fontWeight: FontWeight.w600, color: _blue)),
            ),
          ],
        ),
      );
    },
  );
}

// ---------------------------------------------------------------- Data master
class _MasterCard extends StatelessWidget {
  final DataEntity entity;
  const _MasterCard(this.entity);

  @override
  Widget build(BuildContext context) => _Card(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _IconCircle(entity.icon, size: 30),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(entity.title,
                      style: const TextStyle(
                          fontSize: 11, fontWeight: FontWeight.w700, color: _text)),
                  const Text('[n] data · Diperbarui [tanggal]',
                      style: TextStyle(fontSize: 8, color: _muted)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: _Btn('Kelola',
                style: _BtnStyle.soft,
                expand: true,
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => DataKelolaPage(entity: entity)))),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _Btn('+ Tambah',
                expand: true, onTap: () => openDataForm(context, entity)),
          ),
        ]),
      ],
    ),
  );
}

class _AkunCard extends StatelessWidget {
  const _AkunCard();

  @override
  Widget build(BuildContext context) => _Card(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.shield_outlined, size: 16, color: _text),
            SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Akun & Hak Akses',
                    style: TextStyle(
                        fontSize: 11, fontWeight: FontWeight.w700, color: _text)),
                Text('[n] data · Diperbarui [tanggal]',
                    style: TextStyle(fontSize: 8, color: _muted)),
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: _Btn('Kelola',
                style: _BtnStyle.soft,
                expand: true,
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const DataKelolaPage(entity: kAkun)))),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _Btn('+ Tambah',
                expand: true, onTap: () => openDataForm(context, kAkun)),
          ),
        ]),
      ],
    ),
  );
}

// ---------------------------------------------------------------- Bottom
class _Masalah {
  final String label;
  final List<Map<String, String>> Function() cari;
  final DataEntity? entity;
  const _Masalah(this.label, this.cari, this.entity);
}

class _PerluDirapikan extends StatelessWidget {
  const _PerluDirapikan();

  @override
  Widget build(BuildContext context) {
    const masalah = [
      _Masalah('Siswa tanpa kelas', siswaTanpaKelas, kSiswa),
      _Masalah('NIS ganda', nisGanda, kSiswa),
      _Masalah('Akun belum aktif', akunBelumAktif, kAkun),
      _Masalah('Impor terakhir gagal', imporGagal, null),
    ];
    return ValueListenableBuilder<int>(
      valueListenable: DataStore.version,
      builder: (context, version, child) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: _warnBg, borderRadius: BorderRadius.circular(12)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(children: [
              Icon(Icons.warning_amber_rounded, size: 16, color: _warnText),
              SizedBox(width: 6),
              Text('Perlu Dirapikan',
                  style: TextStyle(
                      fontSize: 11, fontWeight: FontWeight.w700, color: _warnText)),
            ]),
            const SizedBox(height: 10),
            for (final m in masalah) _baris(context, m),
          ],
        ),
      ),
    );
  }

  Widget _baris(BuildContext context, _Masalah m) {
    final n = m.cari().length;
    final bisa = n > 0;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
          decoration: BoxDecoration(
              color: const Color(0xFFFBE9C7), borderRadius: BorderRadius.circular(4)),
          child: Text('$n', style: const TextStyle(fontSize: 8, color: _warnText)),
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(m.label, style: const TextStyle(fontSize: 10, color: _text))),
        InkWell(
          onTap: bisa
              ? () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => m.entity == null
                  ? const ImporCsvPage()
                  : DataKelolaPage(
                  entity: m.entity!, source: m.cari, filterTitle: m.label),
            ),
          )
              : null,
          child: Text('Perbaiki',
              style: TextStyle(
                  fontSize: 10, fontWeight: FontWeight.w600, color: bisa ? _blue : _muted)),
        ),
      ]),
    );
  }
}

class _AktivitasTerakhir extends StatelessWidget {
  const _AktivitasTerakhir();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: DataStore.version,
      builder: (context, version, child) {
        final logs = DataStore.log.take(5).toList();
        return _Card(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Aktivitas Terakhir',
                      style: TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w600, color: _text)),
                  InkWell(
                    onTap: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const AktivitasPage())),
                    child: const Text('Lihat semua',
                        style: TextStyle(
                            fontSize: 10, fontWeight: FontWeight.w600, color: _blue)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (logs.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Text('Belum ada aktivitas.',
                      style: TextStyle(fontSize: 10, color: _muted)),
                ),
              for (final a in logs)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(a.teks, style: const TextStyle(fontSize: 10, color: _text)),
                            Text('oleh ${a.oleh}',
                                style: const TextStyle(fontSize: 8, color: _muted)),
                          ],
                        ),
                      ),
                      Text(formatWaktu(a.waktu),
                          style: const TextStyle(fontSize: 8, color: _muted)),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}