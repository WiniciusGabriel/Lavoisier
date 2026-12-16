import 'package:flutter_test/flutter_test.dart';
import 'package:lavoisier/lavoisier/ofertas.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('consulta pessoal filtra produtos e compara pesos explícitos', () {
    Map<String, dynamic>? produto(String nome) => converterProduto(
      {
        'product_name': nome,
        'min_price': 26.90,
        'last_updated': '2026-12-03 00:00:00',
      },
      819,
      'frango',
    );
    expect(produto('Sopa de frango 50g'), isNull);
    expect(produto('Peito de frango 400g')!['porKg'], 6725);
    expect(produto('Peito de frango 2x500g')!['porKg'], isNull);
    expect(produto('Peito de frango 1kg')!['data'], '2026-12-03');
  });
  test('reutiliza registros sem rede e separa ingredientes', () async {
    SharedPreferences.setMockInitialValues({});
    var chamadas = 0;
    Future<Map<String, dynamic>> indisponivel() async {
      chamadas++;
      throw StateError('offline');
    }

    final resultado = await comCache(
      'frango',
      () async => {
        'falhas': 0,
        'ofertas': [
          {
            'loja': 819,
            'nome': 'Frango',
            'centavos': 2490,
            'data': '2026-12-03',
          },
        ],
      },
    );
    expect(resultado.salva, false);
    expect((await comCache('frango', indisponivel)).salva, true);
    expect(chamadas, 0);
    final salvo = await comCache('frango', indisponivel, atualizar: true);
    expect(chamadas, 1);
    expect(salvo.ofertas.single.preco, 2490);
    await expectLater(comCache('arroz', indisponivel), throwsStateError);
  });
  test('busca o ingrediente sem alterar o alimento preparado', () {
    expect(termoDeCompra('Frango sem Pele Assado'), 'frango');
    expect(termoDeCompra('Filé de Merluza Assado'), 'merluza');
    expect(termoDeCompra('Feijão Preto Cozido'), 'feijao');
  });

  test('compara preço por kg e preserva data e falhas parciais', () {
    final consulta = Consulta({
      'falhas': 1,
      'ofertas': [
        for (final valor in [null, 6725, 2490])
          {
            'loja': 819,
            'nome': 'Produto',
            'centavos': 2690,
            'porKg': valor,
            'data': '2026-12-03',
          },
      ],
    });
    expect(consulta.menorPreco, 2490);
    expect(consulta.ofertas.first.data, '03/12/2026');
    expect(consulta.falhas, 1);
    consulta.ofertas.removeLast();
    expect(consulta.menorPreco, isNull);
  });
}
