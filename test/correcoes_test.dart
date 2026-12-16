import 'package:flutter_test/flutter_test.dart';
import 'package:lavoisier/app_data.dart';
import 'package:lavoisier/lavoisier/nutricao.dart';
import 'package:lavoisier/lavoisier/troca.dart';

Alimento alimento(String nome, double fator, double preco, {double? gordura}) {
  return Alimento.daTabela({
    'nome': nome,
    'categoria': 'proteina',
    'calorias': 200 * fator,
    'proteina': 30 * fator,
    'carbo': 0,
    'gorduras': gordura ?? 8 * fator,
    'preco': preco,
  });
}

void main() {
  test('ajusta a porção e compara os custos em centavos', () {
    final original = alimento('Original', 1, 10);
    final denso = alimento('A', 2, 12);
    final diluido = alimento('B', 0.5, 8);

    final sugestoes = sugerirTrocas(original, 150, [original, denso, diluido]);

    expect(sugestoes, hasLength(1));
    expect(sugestoes.single.alimento, same(denso));
    expect(sugestoes.single.gramas, 75);
    expect(sugestoes.single.economiaEmCentavos, 600);
  });

  test('rejeita preço baixo quando não existe porção compatível em gordura', () {
    final original = alimento('Original', 1, 10);
    final incompativel = alimento('Tem pouca gordura', 1, 1, gordura: 2);
    expect(sugerirTrocas(original, 100, [incompativel]), isEmpty);
  });

  test('catálogo real encontra nova porção para o patinho', () {
    final catalogo = AppData.tabelaAlimentos.map(Alimento.daTabela).toList();
    expect(catalogo.every((alimento) => alimento.temDadosCompletos), isTrue);
    final patinho = catalogo.firstWhere(
      (alimento) => alimento.nome.contains('Patinho'),
    );
    final alternativa = sugerirTrocas(patinho, 150, catalogo).single;

    expect(alternativa.alimento.nome, 'Lombo Suíno');
    expect(alternativa.gramas, 158.6);
    expect(alternativa.economiaEmCentavos, 278);
    final editada = sugerirTrocas(patinho, 200, catalogo).single;
    expect(editada.gramas, 211.4);
    expect(editada.economiaEmCentavos, 371);
    final salmao = catalogo.firstWhere((a) => a.nome == 'Salmão');
    expect(sugerirTrocas(salmao, 100, catalogo), isEmpty);
    for (final nutriente in Nutriente.values) {
      final alvo = patinho.nutrienteNaPorcao(nutriente, 150);
      final valor = alternativa.alimento.nutrienteNaPorcao(
        nutriente,
        alternativa.gramas,
      );
      expect(
        (alvo - valor).abs(),
        lessThanOrEqualTo(alvo * nutriente.tolerancia),
      );
    }
  });

  test('o total reflete o histórico do dia local e a exclusão de uma troca', () {
    final antes = DateTime(2026, 11, 30, 23, 59, 59);
    final hoje = DateTime(2026, 12, 1);
    final depois = DateTime(2026, 12, 2);

    Troca registro(String id, DateTime data, int economia) {
      return Troca.doBanco(id, {
        'original': 'Patinho',
        'alternativa': 'Lombo',
        'gramasOriginais': 100,
        'gramasAlternativa': 105.3,
        'economiaEmCentavos': economia,
        'criadaEm': data.millisecondsSinceEpoch,
      })!;
    }

    final cesta = [
      registro('a', antes, 200),
      registro('b', hoje, 300),
      registro('c', depois, 400),
    ];
    expect(economiaNoDia(cesta, hoje), 300);
    expect(economiaNoDia(cesta, depois), 400);
    cesta.removeWhere((troca) => troca.id == 'b');
    expect(economiaNoDia(cesta, hoje), 0);
  });

  test('valida a quantidade e aceita somente números finitos em décimos', () {
    for (final invalido in [
      null,
      0.0,
      double.nan,
      double.infinity,
      0.095,
      0.11,
      10000.1,
    ]) {
      expect(quantidadeValida(invalido), isFalse);
    }
    for (final valido in [0.1, 153.1, 10000.0]) {
      expect(quantidadeValida(valido), isTrue);
    }
  });

  test('ignora registro legado sem data e centavos', () {
    expect(Troca.doBanco('legado', {'mensagem': 'Troca antiga'}), isNull);
  });
}
