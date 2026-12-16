import 'dart:math' as math;

enum Nutriente {
  calorias('Calorias', '%s kcal', 0.10),
  proteina('Proteína', '%s g', 0.15),
  carboidratos('Carboidratos', '%s g', 0.15),
  gorduras('Gorduras', '%s g', 0.15);

  const Nutriente(this.rotulo, this.unidade, this.tolerancia);

  final String rotulo;
  final String unidade;
  final double tolerancia;
}

class Alimento {
  const Alimento._(this.nome, this.categoria, this.preco, this._nutrientes);

  final String nome;
  final String categoria;
  final double? preco;
  final Map<Nutriente, double?> _nutrientes;

  factory Alimento.daTabela(Map<String, dynamic> dados) {
    return Alimento._(
      dados['nome']?.toString().trim() ?? '',
      dados['categoria']?.toString().trim().toLowerCase() ?? '',
      _numero(dados['preco']),
      {
        for (final nutriente in Nutriente.values)
          nutriente: _numero(
            dados[nutriente == Nutriente.carboidratos
                ? 'carbo'
                : nutriente.name],
          ),
      },
    );
  }

  static double? _numero(Object? valor) {
    if (valor is! num || !valor.isFinite || valor < 0 || valor > 1000000) {
      return null;
    }
    return valor.toDouble();
  }

  bool get temDadosCompletos =>
      nome.isNotEmpty &&
      categoria.isNotEmpty &&
      preco != null &&
      _nutrientes.values.every((valor) => valor != null);

  double nutrienteNaPorcao(Nutriente nutriente, double gramas) =>
      _nutrientes[nutriente]! * (gramas / 100);

  int custoEmCentavos(double gramas) => (preco! * gramas).round();
}

class Alternativa {
  const Alternativa(this.alimento, this.gramas, this.economiaEmCentavos);

  final Alimento alimento;
  final double gramas;
  final int economiaEmCentavos;
}

double? lerGramas(String texto) {
  final entrada = texto.trim();
  if (!RegExp(r'^\d+(?:[.,]\d)?$').hasMatch(entrada)) {
    return null;
  }
  final valor = double.tryParse(entrada.replaceFirst(',', '.'));
  return quantidadeValida(valor) ? valor : null;
}

bool quantidadeValida(double? gramas) =>
    gramas != null &&
    gramas.isFinite &&
    gramas >= 0.1 &&
    gramas <= 10000 &&
    ((gramas * 10) - (gramas * 10).round()).abs() < 1e-8;

List<Alternativa> sugerirTrocas(
  Alimento original,
  double gramas,
  Iterable<Alimento> catalogo,
) {
  if (!original.temDadosCompletos || !quantidadeValida(gramas)) return [];

  final custoOriginal = original.custoEmCentavos(gramas);
  final alternativas = <Alternativa>[];
  for (final candidato in catalogo) {
    if (!candidato.temDadosCompletos ||
        candidato.categoria != original.categoria ||
        candidato.nome.toLowerCase() == original.nome.toLowerCase()) {
      continue;
    }

    final porcao = _porcaoEquivalente(original, gramas, candidato);
    if (porcao == null) continue;
    final economia = custoOriginal - candidato.custoEmCentavos(porcao);
    if (economia > 0) {
      alternativas.add(Alternativa(candidato, porcao, economia));
    }
  }

  return alternativas
    ..sort((a, b) => b.economiaEmCentavos.compareTo(a.economiaEmCentavos));
}

double? _porcaoEquivalente(
  Alimento original,
  double gramas,
  Alimento candidato,
) {
  var minimo = 0.1;
  var maximo = 10000.0;
  var somaDosProdutos = 0.0;
  var somaDosQuadrados = 0.0;

  for (final nutriente in Nutriente.values) {
    final meta = original.nutrienteNaPorcao(nutriente, gramas);
    final porGrama = candidato.nutrienteNaPorcao(nutriente, 1);
    if (meta == 0) {
      if (porGrama > 0) return null;
      continue;
    }
    if (porGrama == 0) return null;

    // Todas as faixas precisam aceitar a mesma porção.
    final proporcao = porGrama / meta;
    if (!proporcao.isFinite) return null;
    minimo = math.max(minimo, (1 - nutriente.tolerancia) / proporcao);
    maximo = math.min(maximo, (1 + nutriente.tolerancia) / proporcao);
    somaDosProdutos += proporcao;
    somaDosQuadrados += proporcao * proporcao;
  }
  if (minimo > maximo + 1e-8) return null;

  final primeiroDecimo = (minimo * 10 - 1e-8).ceil();
  final ultimoDecimo = (maximo * 10 + 1e-8).floor();
  if (primeiroDecimo > ultimoDecimo) return null;

  // Minimiza a soma dos quadrados dos desvios relativos entre os nutrientes.
  final ideal = somaDosQuadrados > 0
      ? somaDosProdutos / somaDosQuadrados
      : gramas;
  final decimos = (ideal.clamp(minimo, math.max(minimo, maximo)) * 10)
      .round()
      .clamp(primeiroDecimo, ultimoDecimo);
  return decimos / 10;
}

String reais(int centavos) =>
    'R\$ ${(centavos / 100).toStringAsFixed(2).replaceFirst('.', ',')}';

String peso(double gramas) =>
    '${gramas.toStringAsFixed(gramas == gramas.truncate() ? 0 : 1).replaceFirst('.', ',')} g';

String resumoNutricional(Alimento alimento, double gramas) => Nutriente.values
    .map((nutriente) {
      final valor = alimento.nutrienteNaPorcao(nutriente, gramas);
      final formatado = valor.toStringAsFixed(1).replaceFirst('.', ',');
      return '${nutriente.rotulo} ${nutriente.unidade.replaceFirst('%s', formatado)}';
    })
    .join(' · ');
