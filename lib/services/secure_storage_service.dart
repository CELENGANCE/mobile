import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  static const _storage = FlutterSecureStorage();
  static const _tokenKey = 'celengance_token';

  // Simpan token terenkripsi
  static Future<void> saveToken(String token) async {
    await _storage.write(key: _tokenKey, value: token);
  }

  // Baca token untuk Authorization Header
  static Future<String?> readToken() async {
    return await _storage.read(key: _tokenKey);
  }

  // Hapus token saat logout
  static Future<void> clearToken() async {
    await _storage.delete(key: _tokenKey);
  }
}