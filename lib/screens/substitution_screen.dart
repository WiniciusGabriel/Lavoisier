import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_data.dart';
import '../economia_state.dart';

class SubstituicaoScreen extends StatefulWidget {
  final Map<String, dynamic> alimentoOriginal;

  const SubstituicaoScreen({super.key, required this.alimentoOriginal});

  @override
  State<SubstituicaoScreen> createState() => _SubstituicaoScreenState();
}

class _SubstituicaoScreenState extends State<SubstituicaoScreen> {
  final Dio _dio = Dio();
  List<Map<String, dynamic>> alternativasInteligentes = [];
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    _processarSubstituicoes();
  }

  @override
  void dispose() {
    _dio.close();
    super.dispose();
  }

  void _processarSubstituicoes() {
    final categoriaOriginal = widget.alimentoOriginal['categoria'];
    final precoOriginal = widget.alimentoOriginal['preco'] as num;

    alternativasInteligentes = AppData.tabelaAlimentos.where((item) {
      return item['categoria'] == categoriaOriginal &&
          (item['preco'] as num) < precoOriginal;
    }).toList();

    alternativasInteligentes.sort(
      (a, b) => (a['preco'] as num).compareTo(b['preco'] as num),
    );
  }

  Future<void> _trocar(Map<String, dynamic> item, double economia) async {
    if (_salvando) return;

    final estado = context.read<EconomiaState>();
    setState(() => _salvando = true);

    final mensagemTroca =
        'Trocaste 100g de ${widget.alimentoOriginal['nome']} '
        'por ${item['nome']} (Poupaste R\$${economia.toStringAsFixed(2)})';

    const urlBackend =
        'https://lavoisier-94c3e-default-rtdb.firebaseio.com/historico.json';

    try {
      final response = await _dio.post<dynamic>(
        urlBackend,
        data: {'mensagem': mensagemTroca},
        options: Options(contentType: Headers.jsonContentType),
      );

      if (response.statusCode != 200 && response.statusCode != 201) {
        _mostrarErro('Falha no servidor. Tente novamente.');
        return;
      }

      estado.registrarEconomia(economia);
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Substituição salva! Você economizou '
            'R\$ ${economia.toStringAsFixed(2)}.',
          ),
          backgroundColor: Colors.green,
        ),
      );

      if (ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context);
      }
    } on DioException catch (erro) {
      final status = erro.response?.statusCode;
      if (status != null) {
        _mostrarErro('Falha no servidor (HTTP $status). Tente novamente.');
      } else {
        _mostrarErro('Erro de conexão. Verifique sua internet.');
      }
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  void _mostrarErro(String mensagem) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensagem), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    final original = widget.alimentoOriginal;
    final precoOriginal = original['preco'] as num;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Lavoisier - Substituições',
          style: TextStyle(color: Colors.black),
        ),
        backgroundColor: Colors.green,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: Colors.red.shade100,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Alimento Original (100g):',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.red,
                  ),
                ),
                Text(
                  original['nome'].toString(),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${original['calorias']} kcal | ${original['proteina']}g Prot '
                  '| R\$ ${precoOriginal.toStringAsFixed(2)}',
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Opções mais baratas:',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: alternativasInteligentes.isEmpty
                ? const Center(
                    child: Text('Nenhuma alternativa mais barata encontrada.'),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: alternativasInteligentes.length,
                    itemBuilder: (context, index) {
                      final item = alternativasInteligentes[index];
                      final preco = item['preco'] as num;
                      final economia = (precoOriginal - preco).toDouble();

                      return Card(
                        elevation: 3,
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(
                          side: const BorderSide(
                            color: Colors.green,
                            width: 1.5,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item['nome'].toString(),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${item['calorias']} kcal | '
                                '${item['proteina']}g Prot | '
                                'Custo: R\$ ${preco.toStringAsFixed(2)}',
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Poupa R\$ ${economia.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.green,
                                      fontSize: 16,
                                    ),
                                  ),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.green,
                                      foregroundColor: Colors.white,
                                    ),
                                    onPressed: _salvando
                                        ? null
                                        : () => _trocar(item, economia),
                                    child: const Text('Trocar'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}