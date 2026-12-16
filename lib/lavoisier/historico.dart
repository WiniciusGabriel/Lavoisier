import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:firebase_database/firebase_database.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'troca.dart';

typedef Dados = Map<String, Object?>;

abstract class Historico {
  Stream<List<Troca>> observar();
  Future<void> salvar(Dados dados, Troca? anterior);
  Future<void> excluir(String id);
  void fechar() {}
}

class HistoricoFirebase extends Historico {
  HistoricoFirebase(this.ref);
  final DatabaseReference ref;

  @override
  Stream<List<Troca>> observar() => ref.onValue.map(
    (evento) => [
      for (final item in evento.snapshot.children)
        if (item.key != null) ?Troca.doBanco(item.key!, item.value),
    ],
  );

  @override
  Future<void> salvar(Dados dados, Troca? anterior) {
    final destino = anterior == null ? ref.push() : ref.child(anterior.id);
    return destino.set({
      ...dados,
      'criadaEm':
          anterior?.criadaEm.millisecondsSinceEpoch ?? ServerValue.timestamp,
    });
  }

  @override
  Future<void> excluir(String id) => ref.child(id).remove();
}

// Os modos sem sessão só publicam a alteração depois da confirmação da fonte.
abstract class HistoricoAvulso extends Historico {
  final _eventos = StreamController<List<Troca>>.broadcast();
  Future<List<Dados>> listar();
  Future<List<Dados>> alterar(String metodo, String? id, Dados? dados);

  List<Troca> _interpretar(List<Dados> itens) => itens.map((item) {
    final id = item['id'];
    if (id is! String || id.isEmpty) {
      throw const FormatException('Falta o identificador.');
    }
    return Troca.doBanco(id, item) ??
        (throw const FormatException('Registro inválido.'));
  }).toList();

  @override
  Stream<List<Troca>> observar() async* {
    yield _interpretar(await listar());
    yield* _eventos.stream;
  }

  Future<void> _aplicar(String metodo, String? id, Dados? dados) async {
    final itens = _interpretar(await alterar(metodo, id, dados));
    if (!_eventos.isClosed) _eventos.add(itens);
  }

  @override
  Future<void> salvar(Dados dados, Troca? anterior) =>
      _aplicar(anterior == null ? 'POST' : 'PUT', anterior?.id, dados);
  @override
  Future<void> excluir(String id) => _aplicar('DELETE', id, null);
  @override
  void fechar() => _eventos.close();
}

List<Dados> _ler(String json) => (jsonDecode(json) as List).cast<Dados>();

class HistoricoLocal extends HistoricoAvulso {
  static const _chave = 'lavoisier.historico.local.v1';
  @override
  Future<List<Dados>> listar() async {
    final prefs = await SharedPreferences.getInstance();
    return _ler(prefs.getString(_chave) ?? '[]');
  }

  @override
  Future<List<Dados>> alterar(String metodo, String? id, Dados? dados) async {
    final itens = await listar();
    if (id == null) {
      final agora = DateTime.now().millisecondsSinceEpoch;
      itens.add({
        ...dados!,
        'id': '$agora-${Random.secure().nextInt(1 << 30)}',
        'criadaEm': agora,
      });
    } else {
      final i = itens.indexWhere((item) => item['id'] == id);
      if (i < 0) throw StateError('Troca ausente.');
      if (dados == null) {
        itens.removeAt(i);
      } else {
        itens[i] = {...itens[i], ...dados};
      }
    }
    final prefs = await SharedPreferences.getInstance();
    try {
      if (!await prefs.setString(_chave, jsonEncode(itens))) {
        throw StateError('Falha de persistência.');
      }
    } catch (_) {
      // SharedPreferences mantém um cache otimista mesmo quando a escrita falha.
      await prefs.reload();
      rethrow;
    }
    return itens;
  }
}

class HistoricoExpress extends HistoricoAvulso {
  HistoricoExpress({Dio? client, int porta = 3000})
    : client =
          client ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 10),
            ),
          ),
      _base = Uri.http('127.0.0.1:$porta', '/api/historico');
  final Dio client;
  final Uri _base;

  @override
  Future<List<Dados>> listar() => alterar('GET', null, null);

  @override
  Future<List<Dados>> alterar(String metodo, String? id, Dados? dados) async {
    final uri = id == null
        ? _base
        : _base.replace(pathSegments: [..._base.pathSegments, id]);
    final resposta = await client.requestUri<String>(
      uri,
      data: dados,
      options: Options(
        method: metodo,
        followRedirects: false,
        responseType: ResponseType.plain,
        validateStatus: (_) => true,
      ),
    );
    if (resposta.statusCode != (metodo == 'POST' ? 201 : 200)) {
      throw StateError('HTTP ${resposta.statusCode}');
    }
    return _ler(resposta.data ?? '');
  }

  @override
  void fechar() {
    client.close();
    super.fechar();
  }
}
