import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lavoisier/lavoisier/historico.dart';
import 'package:lavoisier/lavoisier/ofertas.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dio/dio.dart';

void main() {
  test(
    'cliente Dart e servidor Express completam o fluxo pela rede local',
    () async {
      final pasta = await Directory.systemTemp.createTemp('lavoisier-express-');
      final arquivo = File('${pasta.path}/teste.json');
      final servidor = await Process.start('node', [
        '-e',
        """
      process.env.PRECOMELHOR_API_KEY='simulada';
      global.fetch=async url=>({ok:true,json:async()=>({
        store:{id:Number(url.pathname.split('/')[4])},
        items:[{product_name:'Peito de frango 1kg',min_price:22}]
      })});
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
      final fonte = HistoricoExpress(porta: int.parse(linha));
      addTearDown(fonte.fechar);
      // Este teste de integração fica em tool/ porque precisa do Node.
      // ignore: invalid_use_of_visible_for_testing_member
      SharedPreferences.setMockInitialValues({});
      final base = 'http://127.0.0.1:$linha';
      final primeira = await consultarOfertas('frango', servidor: base);
      expect(primeira.origem, 'Express → PreçoMelhor');
      expect(primeira.ofertas.length, 3);
      final segunda = await consultarOfertas('frango', servidor: base);
      expect(segunda.origem, 'Express • cache do servidor');
      await consultarOfertas('frango', servidor: base, atualizar: true);
      final dio = Dio();
      addTearDown(dio.close);
      final eventos = (await dio.get<List>('$base/api/painel')).data!;
      expect(eventos.map((e) => e['chamadas']), [3, 0, 3]);
      expect(jsonEncode(eventos), isNot(contains('simulada')));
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
