import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart'; // File yang baru saja di-generate oleh flutterfire configure
import 'views/login_page.dart'; // Sesuaikan dengan halaman utama Anda

void main() async {
  // Wajib ada agar binding Flutter siap sebelum Firebase diinisialisasi
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: const LoginPage(), // Halaman awal aplikasi Anda
      routes: {
        '/login': (context) => const LoginPage(), // Dipakai tombol Keluar
      },
    );
  }
}