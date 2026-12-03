import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../economia_state.dart';
import '../lavoisier/nutricao.dart';

class SubstituicaoScreen extends StatelessWidget {
  SubstituicaoScreen({
    super.key,
    required this.alimentoOriginal,
    required this.gramasOriginais,
    required Iterable<Alimento> catalogo,
  }) : alternativas = sugerirTrocas(alimentoOriginal, gramasOriginais, catalogo);

  final Alimento alimentoOriginal;
  final double gramasOriginais;
  final List<Alternativa> alternativas;

  Future<void> _trocar(BuildContext context, Alternativa alternativa) async {
    final estado = context.read<EconomiaState>();
    if (estado.gravando) return;

    try {
      await estado.registrar(alimentoOriginal, gramasOriginais, alternativa);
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
        const SnackBar(content: Text('Falha ao salvar a troca. Tente novamente.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final gravando = context.watch<EconomiaState>().gravando;

    return Scaffold(
      appBar: AppBar(title: const Text('Lavoisier - Substituições')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Porção prescrita', style: Theme.of(context).textTheme.titleMedium),
          Text('${peso(gramasOriginais)} de ${alimentoOriginal.nome}'),
          Text(resumoNutricional(alimentoOriginal, gramasOriginais)),
          Text(
            'Custo estimado: ${reais(alimentoOriginal.custoEmCentavos(gramasOriginais))}',
          ),
          const SizedBox(height: 20),
          Text(
            'Alternativas mais baratas',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          const Text(
            'Faixas de comparação: ±10% para calorias e ±15% para cada macronutriente.',
          ),
          if (gravando) ...[
            const SizedBox(height: 8),
            const LinearProgressIndicator(),
            const Text('Aguardando sincronização…'),
          ],
          if (alternativas.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'Nenhuma opção mais barata atende às faixas nutricionais para esta porção.',
              ),
            ),
          for (final alternativa in alternativas)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${peso(alternativa.gramas)} de ${alternativa.alimento.nome}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(resumoNutricional(alternativa.alimento, alternativa.gramas)),
                    Text(
                      'Custo estimado: ${reais(alternativa.alimento.custoEmCentavos(alternativa.gramas))}',
                    ),
                    Wrap(
                      spacing: 12,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text('Economia de ${reais(alternativa.economiaEmCentavos)}'),
                        FilledButton(
                          onPressed: gravando
                              ? null
                              : () => _trocar(context, alternativa),
                          child: const Text('Trocar'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}