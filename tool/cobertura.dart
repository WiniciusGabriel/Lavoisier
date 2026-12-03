import 'dart:io';

void main() {
  final relatorio = File('coverage/lcov.info');
  if (!relatorio.existsSync()) {
    stderr.writeln('Execute flutter test --coverage antes de medir a cobertura.');
    exitCode = 1;
    return;
  }

  // O primeiro arquivo é gerado. O catálogo só contém dados constantes.
  const semLinhasExecutaveis = {
    'lib/firebase_options.dart',
    'lib/app_data.dart',
  };
  final arquivos = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .map((arquivo) => arquivo.path.replaceAll(r'\', '/'))
      .where(
        (arquivo) =>
            arquivo.endsWith('.dart') &&
            !semLinhasExecutaveis.contains(arquivo),
      )
      .toSet();

  final contagens = <String, Map<int, bool>>{};
  Map<int, bool>? linhas;
  for (final linha in relatorio.readAsLinesSync()) {
    if (linha.startsWith('SF:')) {
      final caminho = linha.substring(3).replaceAll(r'\', '/');
      linhas = arquivos.contains(caminho)
          ? contagens.putIfAbsent(caminho, () => {})
          : null;
    } else if (linha.startsWith('DA:') && linhas != null) {
      final campos = linha.substring(3).split(',');
      final numero = int.parse(campos[0]);
      linhas[numero] = int.parse(campos[1]) > 0 || linhas[numero] == true;
    }
  }

  final faltantes = arquivos
      .where((arquivo) => contagens[arquivo]?.isNotEmpty != true)
      .toList()
    ..sort();
  if (faltantes.isNotEmpty) {
    stderr.writeln('Arquivos sem informação no LCOV: ${faltantes.join(', ')}');
    exitCode = 1;
    return;
  }

  var total = 0;
  var exercitadas = 0;
  for (final arquivo in (arquivos.toList()..sort())) {
    final linhasDoArquivo = contagens[arquivo]!;
    final acertos = linhasDoArquivo.values.where((valor) => valor).length;
    total += linhasDoArquivo.length;
    exercitadas += acertos;
    stdout.writeln('$arquivo: $acertos/${linhasDoArquivo.length}');
  }

  final cobertura = total == 0 ? 0 : exercitadas * 100 / total;
  stdout.writeln(
    'Cobertura: ${cobertura.toStringAsFixed(2)}% ($exercitadas/$total linhas).',
  );
  if (cobertura < 70) exitCode = 1;
}