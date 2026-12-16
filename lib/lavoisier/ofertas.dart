import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:latlong2/latlong.dart';

class Mercado {
  const Mercado(this.id, this.nome, this.endereco, this.ponto);
  final int id;
  final String nome, endereco;
  final LatLng ponto;
}

const mercados = [
  Mercado(
    20989,
    'Rede Store Campinas',
    'Av. 24 de Outubro, 1250 • Campinas',
    LatLng(-16.6682, -49.2884),
  ),
  Mercado(
    19663,
    'Fama Redestore',
    'Av. Bernardo Sayão, 1721 • Mal. Rondon',
    LatLng(-16.6639, -49.2789),
  ),
  Mercado(
    819,
    'Hiper Moreira',
    'Av. Perimetral, 2982 • Coimbra',
    LatLng(-16.6870482, -49.2822003),
  ),
];

String normalizarCompra(String nome) {
  var texto = nome.toLowerCase();
  const original = 'áàâãéêíóôõúçü';
  const simples = 'aaaaeeioooucu';
  for (var i = 0; i < original.length; i++) {
    texto = texto.replaceAll(original[i], simples[i]);
  }
  return texto;
}

String termoDeCompra(String nome) {
  final palavras = normalizarCompra(nome).split(RegExp('[^a-z]+'));
  if (palavras.contains('frango') &&
      !['coracao', 'coxa'].contains(palavras.first)) {
    return 'frango';
  }
  return palavras.firstWhere(
    (p) => p.length >= 3 && !['file', 'miolo'].contains(p),
    orElse: () => palavras.first,
  );
}

class Oferta {
  Oferta(Map<String, dynamic> item)
    : loja = item['loja'] as int,
      nome = item['nome'] as String,
      preco = item['centavos'] as int,
      porKg = item['porKg'] as int?,
      data =
          (item['data'] as String?)?.split('-').reversed.join('/') ??
          'Data indisponível';
  final int loja, preco;
  final int? porKg;
  final String nome, data;
}

class Consulta {
  Consulta(Map<String, dynamic> json, {this.salva = false})
    : falhas = json['falhas'] as int,
      origem = json['origem'] as String? ?? 'PreçoMelhor',
      ofertas = [
        for (final item in json['ofertas'] as List)
          Oferta(item as Map<String, dynamic>),
      ];
  final List<Oferta> ofertas;
  final bool salva;
  final String origem;
  final int falhas;

  int? get menorPreco {
    final grupo = ofertas.where((o) => o.porKg != null);
    if (grupo.length < 2) return null;
    return grupo.map((o) => o.porKg!).reduce((a, b) => a < b ? a : b);
  }
}

Future<Consulta> comCache(
  String termo,
  Future<Map<String, dynamic>> Function() buscar, {
  bool atualizar = false,
}) async {
  final prefs = await SharedPreferences.getInstance();
  final id = 'precos.goiania.v1.$termo';
  Consulta? anterior;
  try {
    final texto = prefs.getString(id);
    if (texto != null) {
      final json = jsonDecode(texto) as Map<String, dynamic>;
      anterior = Consulta(json, salva: true);
      final idade = DateTime.now().difference(DateTime.parse(json['consulta']));
      if (!atualizar &&
          !idade.isNegative &&
          idade < const Duration(hours: 12) &&
          anterior.falhas == 0) {
        return anterior;
      }
    }
  } catch (_) {
    anterior = null;
  }
  try {
    final dados = await buscar();
    final nova = Consulta(dados);
    if (nova.ofertas.isEmpty && nova.falhas > 0 && anterior != null) {
      return anterior;
    }
    if (nova.ofertas.isNotEmpty || nova.falhas == 0) {
      await prefs.setString(
        id,
        jsonEncode({
          ...dados,
          'consulta': DateTime.now().toUtc().toIso8601String(),
        }),
      );
    }
    return nova;
  } catch (_) {
    if (anterior != null) return anterior;
    rethrow;
  }
}

Future<Consulta> consultarOfertas(
  String termo, {
  bool atualizar = false,
  String servidor = const String.fromEnvironment(
    'OFERTAS_URL',
    defaultValue: 'http://127.0.0.1:3000',
  ),
}) async {
  final dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 3),
      receiveTimeout: const Duration(seconds: 15),
    ),
  );
  try {
    bool express = false;
    try {
      final resposta = await dio
          .get<Map<String, dynamic>>(
            '$servidor/api/status',
            options: Options(followRedirects: false),
          )
          .timeout(const Duration(milliseconds: 1000));
      express = resposta.data?['servico'] == 'lavoisier-express';
    } catch (_) {
      // Sem encaminhamento USB, preserva a consulta pessoal e o cache.
    }
    return await comCache(termo, () async {
      if (!express &&
          kDebugMode &&
          !kIsWeb &&
          defaultTargetPlatform == TargetPlatform.android) {
        final chave = await canalPrecos.invokeMethod<String>('chave');
        if (chave != null) {
          return {
            ...await consultarDireto(dio, termo, chave),
            'origem': 'Celular → PreçoMelhor',
          };
        }
      }
      final resposta = await dio.get<Map<String, dynamic>>(
        '$servidor/api/ofertas',
        queryParameters: {'q': termo, if (atualizar) 'atualizar': '1'},
        options: Options(followRedirects: false),
      );
      return {
        ...resposta.data!,
        'origem': resposta.data?['origem'] ?? 'Express',
      };
    }, atualizar: express || atualizar);
  } finally {
    dio.close();
  }
}

const canalPrecos = MethodChannel('lavoisier/precos');

// Um pedido explícito via run-as prepara a demonstração uma única vez.
Future<void> prepararPrecos() async {
  if (kIsWeb ||
      !kDebugMode ||
      defaultTargetPlatform != TargetPlatform.android) {
    return;
  }
  try {
    final modo = await canalPrecos.invokeMethod<String>('preparar');
    if (modo != 'teste' && modo != 'salvo' && modo != 'express') return;
    var status = 'falha';
    try {
      final dados = modo != 'salvo'
          ? await consultarOfertas('frango', atualizar: true)
          : await comCache(
              'frango',
              () async => throw StateError('offline'),
              atualizar: true,
            );
      status =
          '$modo: ${dados.ofertas.length} produtos, ${dados.falhas} falhas, salvo=${dados.salva}';
      if (modo == 'express') status += ' • ${dados.origem}';
    } catch (_) {}
    await canalPrecos.invokeMethod<void>('resultado', status);
  } catch (_) {}
}

Map<String, dynamic>? converterProduto(Map item, int loja, String termo) {
  final nome = item['product_name'];
  final preco = num.tryParse(item['min_price'].toString());
  if (nome is! String ||
      preco == null ||
      !preco.isFinite ||
      preco < 0.01 ||
      preco > 100000) {
    return null;
  }
  final texto = normalizarCompra(nome);
  if (!texto.split(RegExp('[^a-z0-9]+')).contains(termo) ||
      RegExp(
        r'\b(sopa|pastel|pizza|sabor|racao|muda|caldo|tempero|salgadinho|biscoito|torta|nuggets|lasanha|hamburguer|empanado|molho|linguica|recheio|suco|gelatina|bolo|sorvete|shampoo|sabonete)\b',
      ).hasMatch(texto)) {
    return null;
  }
  final massas = RegExp(r'(\d+(?:[.,]\d+)?)\s*(kg|g)\b').allMatches(texto);
  double kg = 0;
  if (massas.length == 1 &&
      !RegExp(r'\d\s*x|x\s*\d|\d\.\d{3}|cada|unidades').hasMatch(texto)) {
    final massa = massas.first;
    kg =
        double.parse(massa[1]!.replaceAll(',', '.')) /
        (massa[2] == 'kg' ? 1 : 1000);
  } else if (massas.isEmpty &&
      (item['unit_type'] == 'KG' || RegExp(r'\bkg$').hasMatch(texto))) {
    kg = 1;
  }
  return {
    'nome': nome,
    'loja': loja,
    'centavos': (preco * 100).round(),
    'porKg': kg > 0 ? (preco * 100 / kg).round() : null,
    'data': RegExp(r'^\d{4}-\d{2}-\d{2}')
        .firstMatch(item['last_updated'].toString())?[0],
  };
}

Future<Map<String, dynamic>> consultarDireto(
  Dio dio,
  String termo,
  String chave,
) async {
  int falhas = 0;
  final grupos = await Future.wait(
    mercados.map((m) async {
      try {
        final resp = await dio.get<Map<String, dynamic>>(
          'https://www.precomelhor.com.br/api/v1/retailers/${m.id}/products',
          queryParameters: {
            'q': termo == 'frango' ? 'peito de frango' : termo,
            'limit': 3,
          },
          options: Options(
            followRedirects: false,
            headers: {'X-API-Key': chave},
          ),
        );
        final json = resp.data!;
        if (json['store']['id'] != m.id) throw const FormatException();
        return (json['items'] as List)
            .take(3)
            .map((i) => converterProduto(i as Map, m.id, termo))
            .nonNulls
            .toList();
      } catch (_) {
        falhas++;
        return <Map<String, dynamic>>[];
      }
    }),
  );
  if (falhas == mercados.length) throw StateError('Consulta indisponível');
  return {'falhas': falhas, 'ofertas': grupos.expand((g) => g).toList()};
}
