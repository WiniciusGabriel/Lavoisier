/// Valida a URL pública de configuração antes que o cliente abra a conexão.
String validarUrlBanco(String? valor) {
  final url = valor == null ? null : Uri.tryParse(valor);
  const sufixos = ['.firebaseio.com', '.firebasedatabase.app'];

  if (url == null ||
      url.scheme != 'https' ||
      !sufixos.any((sufixo) => url.host.endsWith(sufixo)) ||
      url.userInfo.isNotEmpty ||
      url.hasPort ||
      url.hasQuery ||
      url.hasFragment ||
      (url.path.isNotEmpty && url.path != '/')) {
    throw const FormatException(
      'URL inválida para o Firebase Realtime Database.',
    );
  }

  return url.toString();
}