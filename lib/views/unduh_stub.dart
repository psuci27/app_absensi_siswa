import 'dart:typed_data';

/// Dipakai di platform selain web (Android, Windows, dll).
void simpanFile(String nama, Uint8List bytes, String mime) {
  throw UnsupportedError('Unduhan langsung hanya tersedia di web.');
}