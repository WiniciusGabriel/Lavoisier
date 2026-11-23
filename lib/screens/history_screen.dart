import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  static const _baseUrl = 'https://lavoisier-94c3e-default-rtdb.firebaseio.com';

  final Dio _dio = Dio(
    BaseOptions(validateStatus: (status) => status != null),
  );

  List<Map<String, dynamic>> _historico = [];
  bool _carregando = true;
  bool _excluindo = false;
  bool _compartilhando = false;
  String _erro = '';

  Iterable<String> get _mensagensParaCompartilhar => _historico
      .map((item) => item['mensagem'])
      .whereType<String>()
      .map((mensagem) => mensagem.trim())
      .where((mensagem) => mensagem.isNotEmpty);

  bool get _podeCompartilhar =>
      !_carregando &&
      !_excluindo &&
      !_compartilhando &&
      _erro.isEmpty &&
      _mensagensParaCompartilhar.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _carregarHistorico();
  }

  @override
  void dispose() {
    _dio.close();
    super.dispose();
  }

  Future<void> _carregarHistorico() async {
    setState(() {
      _carregando = true;
      _erro = '';
    });

    try {
      final response = await _dio.get<Object?>('$_baseUrl/historico.json');
      if (!mounted) return;

      if (response.statusCode != 200) {
        setState(() {
          _erro = 'Erro ao buscar dados do servidor (${response.statusCode}).';
        });
        return;
      }

      final dados = response.data as Map<String, dynamic>?;
      final lista = <Map<String, dynamic>>[];

      if (dados != null) {
        for (final registro in dados.entries) {
          lista.add({
            ...Map<String, dynamic>.from(registro.value as Map),
            'id': registro.key,
          });
        }
      }

      setState(() => _historico = lista.reversed.toList());
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _erro = 'Falha ao carregar o histórico. Tente novamente.';
      });
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  Future<void> _eliminarItem(String id) async {
    if (_excluindo) return;
    setState(() => _excluindo = true);

    try {
      final response = await _dio.delete<Object?>(
        '$_baseUrl/historico/${Uri.encodeComponent(id)}.json',
      );
      if (!mounted) return;

      if (response.statusCode != 200) {
        _mostrarAviso(
          'Erro ao excluir item no servidor (${response.statusCode}).',
        );
        return;
      }

      setState(() => _historico.removeWhere((item) => item['id'] == id));
      _mostrarAviso('Substituição eliminada da nuvem!');
    } catch (_) {
      _mostrarAviso('Erro ao excluir item no servidor.');
    } finally {
      if (mounted) setState(() => _excluindo = false);
    }
  }

  Future<void> _compartilharResumo(BuildContext origem) async {
    if (!_podeCompartilhar) return;

    final caixa = origem.findRenderObject();
    final posicao = caixa is RenderBox && caixa.hasSize
        ? caixa.localToGlobal(Offset.zero) & caixa.size
        : null;

    final resumo = [
      'Lavoisier — Resumo das substituições',
      '',
      ..._mensagensParaCompartilhar.map((mensagem) => '• $mensagem'),
    ].join('\n');

    setState(() => _compartilhando = true);
    try {
      final resultado = await SharePlus.instance.share(
        ShareParams(text: resumo, sharePositionOrigin: posicao),
      );

      if (resultado.status == ShareResultStatus.unavailable) {
        _mostrarAviso(
          'O dispositivo não informou o resultado do compartilhamento.',
        );
      }
    } catch (_) {
      _mostrarAviso(
        'Não foi possível abrir o compartilhamento neste dispositivo.',
      );
    } finally {
      if (mounted) setState(() => _compartilhando = false);
    }
  }

  void _mostrarAviso(String mensagem) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensagem)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Histórico de Substituições',
          style: TextStyle(color: Colors.black),
        ),
        backgroundColor: Colors.green,
        actions: [
          Builder(
            builder: (origem) => IconButton(
              icon: const Icon(Icons.share),
              tooltip: 'Compartilhar resumo',
              onPressed: _podeCompartilhar
                  ? () => _compartilharResumo(origem)
                  : null,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Atualizar Histórico',
            onPressed: _carregando || _excluindo ? null : _carregarHistorico,
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_carregando) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: Colors.green),
            SizedBox(height: 16),
            Text('Sincronizando com o servidor...'),
          ],
        ),
      );
    }

    if (_erro.isNotEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 60),
              const SizedBox(height: 16),
              Text(_erro, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _carregarHistorico,
                child: const Text('Tentar Novamente'),
              ),
            ],
          ),
        ),
      );
    }

    if (_historico.isEmpty) {
      return const Center(
        child: Text(
          'Nenhuma substituição registrada na nuvem.',
          style: TextStyle(fontSize: 16, color: Colors.grey),
        ),
      );
    }

    return Column(
      children: [
        if (_excluindo) const LinearProgressIndicator(),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _historico.length,
            itemBuilder: (context, index) {
              final item = _historico[index];
              final id = item['id'] as String;

              return Card(
                elevation: 2,
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: const Icon(Icons.cloud_done, color: Colors.green),
                  title: Text(
                    item['mensagem']?.toString() ?? '',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    tooltip: 'Excluir registro do servidor',
                    onPressed: _excluindo ? null : () => _eliminarItem(id),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}