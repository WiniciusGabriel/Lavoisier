import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:lavoisier/lavoisier/historico.dart';

void main() {
  test(
    'cliente Dart e servidor Express completam o fluxo pela rede local',
    () async {
      final pasta = await Directory.systemTemp.createTemp('lavoisier-express-');
      final arquivo = File('${pasta.path}/teste.json');
      final servidor = await Process.start('node', [
        '-e',
        """
      const app=require('./backend/server').criarServidor(process.argv[1]);
      const server=app.listen(0,'127.0.0.1',()=>console.log(server.address().port));
    """,
        arquivo.path,
      ]);
      addTearDown(() async {
        servidor.kill();
        await servidor.exitCode;
        if (await arquivo.exists()) await arquivo.delete();
        await pasta.delete();
      });
      servidor.stderr.transform(utf8.decoder).listen(stderr.write);
      final linha = await servidor.stdout
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .first
          .timeout(const Duration(seconds: 10));
      final fonte = HistoricoExpress(http.Client(), porta: int.parse(linha));
      addTearDown(fonte.fechar);
      expect(await fonte.observar().first, isEmpty);
      const dados = {
        'original': 'Patinho',
        'alternativa': 'Lombo Suíno',
        'gramasOriginais': 150,
        'gramasAlternativa': 158.6,
        'economiaEmCentavos': 278,
      };
      await fonte.salvar(dados, null);
      final antes = (await fonte.observar().first).single;
      expect(antes.alternativa, 'Lombo Suíno');
      await fonte.salvar({...dados, 'gramasOriginais': 200}, antes);
      final depois = (await fonte.observar().first).single;
      expect(depois.id, antes.id);
      expect(depois.criadaEm, antes.criadaEm);
      expect(depois.gramasOriginais, 200);
      await fonte.excluir(depois.id);
      expect(await fonte.observar().first, isEmpty);
      await expectLater(fonte.excluir(depois.id), throwsStateError);
    },
  );
}
