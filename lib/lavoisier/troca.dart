import 'nutricao.dart';

class Troca {
  const Troca({
    required this.id,
    required this.original,
    required this.alternativa,
    required this.gramasOriginais,
    required this.gramasAlternativa,
    required this.economiaEmCentavos,
    required this.criadaEm,
  });

  final String id;
  final String original;
  final String alternativa;
  final double gramasOriginais;
  final double gramasAlternativa;
  final int economiaEmCentavos;
  final DateTime criadaEm;

  static Troca? doBanco(String id, Object? valor) {
    if (valor is! Map) return null;
    final original = valor['original'];
    final alternativa = valor['alternativa'];
    final gramasOriginais = valor['gramasOriginais'];
    final gramasAlternativa = valor['gramasAlternativa'];
    final economia = valor['economiaEmCentavos'];
    final timestamp = valor['criadaEm'];

    if (original is! String ||
        alternativa is! String ||
        gramasOriginais is! num ||
        gramasAlternativa is! num ||
        economia is! int ||
        economia <= 0 ||
        timestamp is! int ||
        timestamp < 0 ||
        timestamp > 8640000000000000 ||
        !quantidadeValida(gramasOriginais.toDouble()) ||
        !quantidadeValida(gramasAlternativa.toDouble())) {
      return null;
    }

    return Troca(
      id: id,
      original: original,
      alternativa: alternativa,
      gramasOriginais: gramasOriginais.toDouble(),
      gramasAlternativa: gramasAlternativa.toDouble(),
      economiaEmCentavos: economia,
      criadaEm: DateTime.fromMillisecondsSinceEpoch(timestamp),
    );
  }

  String get resumo =>
      '${peso(gramasOriginais)} de $original → '
      '${peso(gramasAlternativa)} de $alternativa '
      '(economia de ${reais(economiaEmCentavos)})';
}

int economiaNoDia(Iterable<Troca> trocas, DateTime agora) {
  final dia = agora.toLocal();
  final inicio = DateTime(dia.year, dia.month, dia.day);
  final fim = DateTime(dia.year, dia.month, dia.day + 1);
  return trocas
      .where(
        (troca) =>
            !troca.criadaEm.isBefore(inicio) && troca.criadaEm.isBefore(fim),
      )
      .fold(0, (soma, troca) => soma + troca.economiaEmCentavos);
}