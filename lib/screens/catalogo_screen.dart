import 'package:flutter/material.dart';

import '../lavoisier/nutricao.dart';
import '../widgets/interface.dart';

class CatalogoScreen extends StatefulWidget {
  const CatalogoScreen({
    super.key,
    required this.alimentos,
    required this.gramas,
  });
  final List<Alimento> alimentos;
  final double gramas;

  @override
  State<CatalogoScreen> createState() => _CatalogoScreenState();
}

class _CatalogoScreenState extends State<CatalogoScreen> {
  static const grupos = {
    '': 'Todos',
    'proteina': 'Proteínas',
    'carbo': 'Cereais e raízes',
    'pao': 'Pães',
    'leguminosa': 'Leguminosas',
    'fruta': 'Frutas',
    'hortalica': 'Hortaliças',
    'laticinio': 'Laticínios',
    'oleaginosa': 'Castanhas e sementes',
  };

  String grupo = '';
  bool comTroca = true;
  late final lista = [...widget.alimentos]
    ..sort((a, b) => a.nome.compareTo(b.nome));
  late final opcoes = {
    for (final a in lista) a: sugerirTrocas(a, widget.gramas, lista).length,
  };

  @override
  Widget build(BuildContext context) {
    final visiveis = lista
        .where(
          (a) =>
              (grupo.isEmpty || a.categoria == grupo) &&
              (!comTroca || opcoes[a]! > 0),
        )
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Catálogo')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Escolha um alimento para preencher a busca. Referência de ${peso(widget.gramas)}.',
                        ),
                        const SizedBox(height: 10),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (final g in grupos.entries)
                                Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: ChoiceChip(
                                    label: Text(g.value),
                                    selected: grupo == g.key,
                                    onSelected: (_) =>
                                        setState(() => grupo = g.key),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Só com trocas mais baratas'),
                          value: comTroca,
                          onChanged: (v) => setState(() => comTroca = v),
                        ),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            '${visiveis.length} de ${lista.length} alimentos',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: floresta,
                            ),
                          ),
                        ),
                        if (visiveis.isEmpty)
                          const Padding(
                            padding: EdgeInsets.only(top: 12),
                            child: Text(
                              'Desative o filtro ou escolha outra categoria.',
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                SliverList.builder(
                  itemCount: visiveis.length,
                  itemBuilder: (context, i) {
                    final alimento = visiveis[i];
                    final total = opcoes[alimento]!;
                    return ListTile(
                      title: Text(alimento.nome),
                      subtitle: Text(
                        '${reais(alimento.custoEmCentavos(widget.gramas))} · ${total == 0
                            ? "Sem troca"
                            : total == 1
                            ? "1 troca"
                            : "$total trocas"}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.pop(context, alimento),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
