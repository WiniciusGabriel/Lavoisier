import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart';
import 'package:lavoisier/lavoisier/historico.dart';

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
      client: Dio()
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (request, handler) {
              chamadas.add('${request.method} ${request.uri.path}');
              if (request.method == 'POST' || request.method == 'PUT') {
                expect(request.data, dados);
              }
              handler.resolve(
                Response<String>(
                  requestOptions: request,
                  data: jsonEncode(
                    request.method == 'DELETE' ? [] : [registro],
                  ),
                  statusCode: request.method == 'POST' ? 201 : 200,
                ),
              );
            },
          ),
        ),
    );
    final eventos = StreamIterator(fonte.observar());
    addTearDown(fonte.fechar);
    addTearDown(eventos.cancel);
    expect(await eventos.moveNext(), isTrue);
    final anterior = eventos.current.single;
    expect(anterior.alternativa, 'Lombo Suíno');
    for (final operacao in [
      () => fonte.salvar(dados, null),
      () => fonte.salvar(dados, anterior),
      () => fonte.excluir(anterior.id),
    ]) {
      final proximo = eventos.moveNext();
      await operacao();
      expect(await proximo, isTrue);
    }
    expect(eventos.current, isEmpty);
    expect(chamadas, [
      'GET /api/historico',
      'POST /api/historico',
      'PUT /api/historico/abc',
      'DELETE /api/historico/abc',
    ]);
  });
  test('rejeita erro HTTP e resposta incompatível', () async {
    final fonte = HistoricoExpress(
      client: Dio()
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (r, handler) {
              handler.resolve(
                Response<String>(
                  requestOptions: r,
                  data: '[{}]',
                  statusCode: r.method == 'POST' ? 500 : 200,
                ),
              );
            },
          ),
        ),
    );
    await expectLater(fonte.salvar(dados, null), throwsStateError);
    await expectLater(fonte.observar().first, throwsFormatException);
    fonte.fechar();
  });
}
