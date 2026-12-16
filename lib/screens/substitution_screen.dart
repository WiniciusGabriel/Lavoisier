import '../widgets/interface.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../economia_state.dart';
import '../lavoisier/nutricao.dart';
import 'mercados_screen.dart';

class SubstituicaoScreen extends StatefulWidget {
  SubstituicaoScreen({
    super.key,
    required this.alimentoOriginal,
    required this.gramasOriginais,
    required Iterable<Alimento> catalogo,
  }) : alternativas = sugerirTrocas(
         alimentoOriginal,
         gramasOriginais,
         catalogo,
       );

  final Alimento alimentoOriginal;
  final double gramasOriginais;
  final List<Alternativa> alternativas;

  @override
  State<SubstituicaoScreen> createState() => _SubstituicaoScreenState();
}

class _SubstituicaoScreenState extends State<SubstituicaoScreen> {
  int _indice = 0;
  Future<void> _trocar(BuildContext context, Alternativa alternativa) async {
    final estado = context.read<EconomiaState>();
    if (estado.gravando) return;

    try {
      await estado.registrar(
        widget.alimentoOriginal,
        widget.gramasOriginais,
        alternativa,
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Troca salva. Economia de ${reais(alternativa.economiaEmCentavos)}.',
          ),
        ),
      );
      if (ModalRoute.of(context)?.isCurrent == true) Navigator.pop(context);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Não foi possível confirmar. Confira o histórico antes de repetir.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final gravando = context.watch<EconomiaState>().gravando;

    final opcoes = widget.alternativas;
    final original = widget.alimentoOriginal;
    final gramas = widget.gramasOriginais;
    final escolha = opcoes.isEmpty ? null : opcoes[_indice];
    return Scaffold(
      appBar: AppBar(title: const Text('Substituições')),
      body: Pagina(
        resumo: Painel(
          destaque: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Porção prescrita',
                style: TextStyle(color: lima, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              _Porcao(original, gramas),
            ],
          ),
        ),
        conteudo: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Titulo('Alternativas mais baratas'),
            const SizedBox(height: 8),
            const Text(
              'Até 10% de diferença nas calorias e 15% em cada macronutriente. Preços estimados.',
            ),
            if (escolha == null)
              const Padding(
                padding: EdgeInsets.only(top: 16),
                child: Painel(
                  child: Text(
                    'Nenhuma opção mais barata atende às faixas nutricionais para esta porção.',
                  ),
                ),
              ),
            for (final (i, opcao) in opcoes.indexed)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Semantics(
                  button: true,
                  selected: _indice == i,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      backgroundColor: _indice == i
                          ? const Color(0xffe4f4e8)
                          : Colors.white,
                      side: BorderSide(
                        color: _indice == i
                            ? floresta
                            : const Color(0xff81968e),
                        width: _indice == i ? 2 : 1,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      padding: const EdgeInsets.all(16),
                    ),
                    onPressed: gravando
                        ? null
                        : () => setState(() => _indice = i),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(
                              _indice == i
                                  ? Icons.check_circle
                                  : Icons.radio_button_unchecked,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Economia de ${reais(opcao.economiaEmCentavos)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _Porcao(opcao.alimento, opcao.gramas),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
        acoes: escolha == null
            ? Acao(
                'Voltar à busca',
                () => Navigator.pop(context),
                icone: Icons.arrow_back,
              )
            : Semantics(
                liveRegion: true,
                hint:
                    'Registrar ${peso(escolha.gramas)} de ${escolha.alimento.nome}',
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${escolha.alimento.nome} · ${peso(escolha.gramas)}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.storefront_outlined),
                      label: const Text('Onde comprar?'),
                      onPressed: gravando
                          ? null
                          : () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => MercadosScreen(
                                  alimento: escolha.alimento,
                                  gramas: escolha.gramas,
                                ),
                              ),
                            ),
                    ),
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'Voltar à busca',
                          onPressed: gravando
                              ? null
                              : () => Navigator.pop(context),
                          icon: const Icon(Icons.arrow_back),
                        ),
                        Expanded(
                          child: Acao(
                            gravando ? 'Aguardando sincronização…' : 'Trocar',
                            () => _trocar(context, escolha),
                            icone: Icons.swap_horiz,
                            ocupado: gravando,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _Porcao extends StatelessWidget {
  const _Porcao(this.alimento, this.gramas);
  final Alimento alimento;
  final double gramas;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        '${peso(gramas)} de ${alimento.nome}',
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 6),
      Text(
        resumoNutricional(alimento, gramas),
        style: const TextStyle(height: 1.5),
      ),
      const SizedBox(height: 10),
      Text(
        'Custo estimado: ${reais(alimento.custoEmCentavos(gramas))}',
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
    ],
  );
}
