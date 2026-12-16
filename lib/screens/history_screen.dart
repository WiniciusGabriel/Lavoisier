import '../widgets/interface.dart';
import '../app_data.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../economia_state.dart';
import '../lavoisier/troca.dart';
import '../lavoisier/nutricao.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  bool _compartilhando = false;

  Future<void> _editar(Troca troca) async {
    final estado = context.read<EconomiaState>();
    final catalogo = AppData.tabelaAlimentos.map(Alimento.daTabela).toList();
    final original = catalogo
        .where((a) => a.nome == troca.original)
        .firstOrNull;
    if (original == null) {
      _avisar('Este alimento não está mais no catálogo.');
      return;
    }
    final resultado = await showDialog<(double, Alternativa)>(
      context: context,
      builder: (_) => _EditarPorcao(troca, original, catalogo),
    );
    if (resultado == null || !mounted) return;
    try {
      await estado.registrar(
        original,
        resultado.$1,
        resultado.$2,
        anterior: troca,
      );
      if (mounted) _avisar('Porção e economia atualizadas.');
    } catch (_) {
      if (mounted) _avisar('Não foi possível atualizar. Confira o histórico.');
    }
  }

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
      if (mounted) _avisar('Troca excluída.');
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
      appBar: AppBar(title: const Text('Histórico')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: _conteudo(estado),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Align(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Voltar ao início',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back),
                  ),
                  Expanded(
                    child: Builder(
                      builder: (origem) => Acao(
                        _compartilhando ? 'Abrindo…' : 'Compartilhar resumo',
                        podeCompartilhar
                            ? () => _compartilhar(origem, estado.historico)
                            : null,
                        icone: Icons.share_outlined,
                        ocupado: _compartilhando,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Atualizar histórico',
                    onPressed: estado.carregando || estado.gravando
                        ? null
                        : estado.carregar,
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _conteudo(EconomiaState estado) {
    if (estado.carregando) {
      return const Center(
        child: CircularProgressIndicator(
          semanticsLabel: 'Carregando histórico',
        ),
      );
    }
    if (estado.erro != null) {
      return Center(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(20),
          children: [
            Semantics(
              liveRegion: true,
              child: Text(estado.erro!, textAlign: TextAlign.center),
            ),
            TextButton(
              onPressed: estado.carregar,
              child: const Text('Tentar novamente'),
            ),
          ],
        ),
      );
    }
    if (estado.historico.isEmpty && !estado.gravando) {
      return Center(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(20),
          children: [
            const Icon(Icons.history_rounded, size: 52, color: floresta),
            const SizedBox(height: 12),
            const Text(
              'Nenhuma substituição registrada.',
              textAlign: TextAlign.center,
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Buscar a primeira troca'),
            ),
          ],
        ),
      );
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
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Painel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _formatarData(troca.criadaEm.toLocal()),
                        style: const TextStyle(
                          color: floresta,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'De ${peso(troca.gramasOriginais)} de ${troca.original}',
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Para ${peso(troca.gramasAlternativa)} de ${troca.alternativa}',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Divider(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Economia de ${reais(troca.economiaEmCentavos)}',
                              style: const TextStyle(
                                color: floresta,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Semantics(
                            hint: '${troca.original} por ${troca.alternativa}',
                            child: IconButton(
                              tooltip: 'Editar porção',
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: estado.gravando
                                  ? null
                                  : () => _editar(troca),
                            ),
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: Semantics(
                              hint:
                                  '${troca.original} por ${troca.alternativa}',
                              child: IconButton(
                                icon: const Icon(Icons.delete_outline),
                                tooltip: 'Excluir troca',
                                onPressed: estado.gravando
                                    ? null
                                    : () => _excluir(troca),
                              ),
                            ),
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
    );
  }
}

class _EditarPorcao extends StatefulWidget {
  const _EditarPorcao(this.troca, this.original, this.catalogo);
  final Troca troca;
  final Alimento original;
  final List<Alimento> catalogo;
  @override
  State<_EditarPorcao> createState() => _EditarPorcaoState();
}

class _EditarPorcaoState extends State<_EditarPorcao> {
  late String entrada = widget.troca.gramasOriginais.toString().replaceFirst(
    '.',
    ',',
  );
  @override
  Widget build(BuildContext context) {
    final gramas = lerGramas(entrada);
    final opcao = gramas == null
        ? null
        : sugerirTrocas(widget.original, gramas, widget.catalogo)
              .where((a) => a.alimento.nome == widget.troca.alternativa)
              .firstOrNull;
    return AlertDialog(
      scrollable: true,
      title: const Text('Editar porção'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.original.nome),
          const SizedBox(height: 16),
          TextFormField(
            initialValue: entrada,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Porção original em gramas',
              errorText: gramas == null
                  ? 'Use de 0,1 a 10.000 g com até uma casa decimal.'
                  : null,
            ),
            onChanged: (valor) => setState(() => entrada = valor),
          ),
          const SizedBox(height: 12),
          if (gramas != null)
            Semantics(
              liveRegion: true,
              child: Text(
                opcao == null
                    ? 'A troca não atende aos critérios para essa porção.'
                    : '${peso(opcao.gramas)} de ${opcao.alimento.nome} · Economia de ${reais(opcao.economiaEmCentavos)}',
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: opcao == null || gramas == null
              ? null
              : () => Navigator.pop(context, (gramas, opcao)),
          child: const Text('Salvar alteração'),
        ),
      ],
    );
  }
}
