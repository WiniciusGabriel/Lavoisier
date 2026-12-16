import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lavoisier/lavoisier/historico.dart';
import 'package:lavoisier/lavoisier/troca.dart';

const dados = <String, Object?>{
  'original': 'Patinho',
  'alternativa': 'Lombo Suíno',
  'gramasOriginais': 150,
  'gramasAlternativa': 158.6,
  'economiaEmCentavos': 278,
};
const registro = {...dados, 'id': 'abc', 'criadaEm': 1000};

void main() {
  test('o cliente usa o ID individual, o JSON estruturado e os retornos do servidor', () async {
    final chamadas = <String>[];
    final fonte = HistoricoExpress(
      MockClient((request) async {
        chamadas.add('${request.method} ${request.url.path}');
        if (request.method == 'POST' || request.method == 'PUT') {
          expect(jsonDecode(request.body), dados);
        }
        return http.Response.bytes(
          utf8.encode(jsonEncode(request.method == 'DELETE' ? [] : [registro])),
          request.method == 'POST' ? 201 : 200,
        );
      }),
    );
    final eventos = <List<Troca>>[];
    final assinatura = fonte.observar().listen(eventos.add);
    await Future<void>.delayed(Duration.zero);
    final anterior = eventos.single.single;
    expect(anterior.alternativa, 'Lombo Suíno');
    await fonte.salvar(dados, null);
    await fonte.salvar(dados, anterior);
    await fonte.excluir(anterior.id);
    await Future<void>.delayed(Duration.zero);
    expect(eventos.length, 4);
    expect(eventos.last, isEmpty);
    expect(chamadas, [
      'GET /api/historico',
      'POST /api/historico',
      'PUT /api/historico/abc',
      'DELETE /api/historico/abc',
    ]);
    await assinatura.cancel();
    fonte.fechar();
  });
  test('rejeita erro HTTP e resposta incompatível', () async {
    final fonte = HistoricoExpress(
      MockClient(
        (r) async => r.method == 'POST'
            ? http.Response('[]', 500)
            : http.Response('[{}]', 200),
      ),
    );
    await expectLater(fonte.salvar(dados, null), throwsStateError);
    await expectLater(fonte.observar().first, throwsFormatException);
    fonte.fechar();
  });
}
