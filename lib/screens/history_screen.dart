import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../economia_state.dart';
import '../lavoisier/troca.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  bool _compartilhando = false;

  Future<void> _excluir(Troca troca) async {
    final estado = context.read<EconomiaState>();
    if (estado.gravando) return;

    final confirmado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir esta troca?'),
        content: const Text(
          'A troca deixa de aparecer no histórico e no total do dia em que foi registrada.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (!mounted || confirmado != true) return;
    try {
      await estado.excluir(troca);
    } catch (_) {
      if (mounted) _avisar('Não foi possível excluir a troca.');
    }
  }

  Future<void> _compartilhar(BuildContext origem, List<Troca> trocas) async {
    if (_compartilhando) return;

    final caixa = origem.findRenderObject();
    final posicao = caixa is RenderBox && caixa.hasSize
        ? caixa.localToGlobal(Offset.zero) & caixa.size
        : null;
    final resumo = [
      'Lavoisier — Resumo das substituições',
      '',
      for (final troca in trocas) '• ${troca.resumo}',
    ].join('\n');

    setState(() => _compartilhando = true);
    try {
      final resultado = await SharePlus.instance.share(
        ShareParams(text: resumo, sharePositionOrigin: posicao),
      );
      if (mounted && resultado.status == ShareResultStatus.unavailable) {
        _avisar('O dispositivo não informou o resultado do compartilhamento.');
      }
    } catch (_) {
      if (mounted) _avisar('Não foi possível abrir o compartilhamento.');
    } finally {
      if (mounted) setState(() => _compartilhando = false);
    }
  }

  void _avisar(String texto) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  String _formatarData(DateTime data) {
    final dia = data.day.toString().padLeft(2, '0');
    final mes = data.month.toString().padLeft(2, '0');
    return '$dia/$mes/${data.year}';
  }

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<EconomiaState>();
    final podeCompartilhar =
        !estado.carregando &&
        estado.erro == null &&
        !estado.gravando &&
        !_compartilhando &&
        estado.historico.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Histórico de Substituições'),
        actions: [
          Builder(
            builder: (origem) => IconButton(
              icon: const Icon(Icons.share),
              tooltip: 'Compartilhar resumo',
              onPressed: podeCompartilhar
                  ? () => _compartilhar(origem, estado.historico)
                  : null,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Atualizar histórico',
            onPressed: estado.carregando || estado.gravando ? null : estado.carregar,
          ),
        ],
      ),
      body: _conteudo(estado),
    );
  }

  Widget _conteudo(EconomiaState estado) {
    if (estado.carregando) {
      return const Center(child: CircularProgressIndicator());
    }
    if (estado.erro != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(estado.erro!),
            TextButton(
              onPressed: estado.carregar,
              child: const Text('Tentar novamente'),
            ),
          ],
        ),
      );
    }
    if (estado.historico.isEmpty && !estado.gravando) {
      return const Center(child: Text('Nenhuma substituição registrada.'));
    }

    return Column(
      children: [
        if (estado.gravando) ...[
          const LinearProgressIndicator(),
          const Text('Aguardando sincronização…'),
        ],
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: estado.historico.length,
            itemBuilder: (context, indice) {
              final troca = estado.historico[indice];
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.cloud_done),
                  title: Text(troca.resumo),
                  subtitle: Text(_formatarData(troca.criadaEm.toLocal())),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    tooltip: 'Excluir troca',
                    onPressed: estado.gravando ? null : () => _excluir(troca),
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