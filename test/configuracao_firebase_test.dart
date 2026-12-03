import 'package:flutter_test/flutter_test.dart';
import 'package:lavoisier/lavoisier/configuracao_firebase.dart';

void main() {
  test('aceita os domínios HTTPS do Realtime Database', () {
    for (final url in [
      'https://demo.firebaseio.com',
      'https://demo.europe-west1.firebasedatabase.app/',
    ]) {
      expect(validarUrlBanco(url), url);
    }
  });

  test('rejeita HTTP, hosts externos e parâmetros de autenticação', () {
    for (final url in [
      null,
      '',
      'http://demo.firebaseio.com',
      'https://demo.firebaseio.com.example.org',
      'https://user@demo.firebaseio.com',
      'https://demo.firebaseio.com:8443',
      'https://demo.firebaseio.com/historico',
      'https://demo.firebaseio.com?auth=ficticio',
      'https://demo.firebaseio.com/#fragmento',
    ]) {
      expect(() => validarUrlBanco(url), throwsFormatException, reason: url);
    }
  });
}