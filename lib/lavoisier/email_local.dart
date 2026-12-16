import 'package:shared_preferences/shared_preferences.dart';

/// Guarda somente o endereço de uma sessão autenticada neste perfil.
class EmailLocal {
  static const _chave = 'lavoisier.ultimoEmail';

  static Future<String?> ler() async {
    try {
      return (await SharedPreferences.getInstance()).getString(_chave);
    } catch (_) {
      return null;
    }
  }

  static Future<bool> atualizar(String? email) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (email == null) return await prefs.remove(_chave);
      return await prefs.setString(_chave, email.trim());
    } catch (_) {
      // A preferência é opcional e nunca deve bloquear a autenticação.
      return false;
    }
  }
}
