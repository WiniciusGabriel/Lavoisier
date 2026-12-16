import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:url_launcher/url_launcher.dart';

import '../lavoisier/nutricao.dart';
import '../lavoisier/ofertas.dart';
import '../widgets/interface.dart';

class MercadosScreen extends StatefulWidget {
  const MercadosScreen({
    super.key,
    required this.alimento,
    required this.gramas,
  });
  final Alimento alimento;
  final double gramas;
  @override
  State<MercadosScreen> createState() => _MercadosState();
}

class _MercadosState extends State<MercadosScreen> {
  late final termo = termoDeCompra(widget.alimento.nome);
  final mapa = MapController();
  Mercado destaque = mercados.first;
  Consulta? resultado;
  bool buscando = false;
  bool erro = false;
  bool mapaFalhou = false;
  @override
  void initState() {
    super.initState();
    atualizar();
  }

  @override
  void dispose() {
    mapa.dispose();
    super.dispose();
  }

  Future<void> atualizar({bool forcar = false}) async {
    setState(() {
      buscando = true;
      erro = false;
    });
    try {
      final dados = await consultarOfertas(termo, atualizar: forcar);
      if (!mounted) return;
      setState(() {
        resultado = dados;
        if (dados.ofertas.isNotEmpty) {
          final melhor = dados.ofertas.firstWhere(
            (o) => o.porKg == dados.menorPreco && o.porKg != null,
            orElse: () => dados.ofertas.first,
          );
          destaque = mercados.firstWhere((m) => m.id == melhor.loja);
        }
      });
    } catch (_) {
      if (mounted) setState(() => erro = true);
    } finally {
      if (mounted) setState(() => buscando = false);
    }
  }

  Future<void> abrir(Uri uri) async {
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {}
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível abrir o link. Confira a conexão.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final dados = resultado;
    final status = buscando
        ? 'Consultando o PreçoMelhor…'
        : erro
        ? 'Consulta indisponível. Use a estimativa da porção ou tente novamente.'
        : '${dados!.ofertas.isEmpty ? "Nenhum preço encontrado" : "${dados.ofertas.length} registro(s) de preço"}${dados.falhas > 0 ? " • Consulta parcial" : ""}';
    return Scaffold(
      appBar: AppBar(title: const Text('Onde comprar?')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Painel(
                  destaque: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        widget.alimento.nome,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Estimativa para ${peso(widget.gramas)} • ${reais(widget.alimento.custoEmCentavos(widget.gramas))}',
                        style: const TextStyle(
                          color: lima,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Titulo('Campinas e região • Goiânia'),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: SizedBox(
                    height: 245,
                    child: FlutterMap(
                      mapController: mapa,
                      options: MapOptions(
                        initialCameraFit: CameraFit.coordinates(
                          coordinates: mercados.map((m) => m.ponto).toList(),
                          padding: const EdgeInsets.all(42),
                        ),
                        interactionOptions: const InteractionOptions(
                          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                        ),
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.example.lavoisier',
                          errorTileCallback: (_, _, _) {
                            if (!mapaFalhou && mounted) {
                              setState(() => mapaFalhou = true);
                            }
                          },
                        ),
                        MarkerLayer(
                          markers: [
                            for (final (i, m) in mercados.indexed)
                              Marker(
                                point: m.ponto,
                                width: 48,
                                height: 48,
                                child: IconButton(
                                  tooltip: m.nome,
                                  onPressed: () => setState(() => destaque = m),
                                  icon: CircleAvatar(
                                    radius: 16,
                                    backgroundColor: m == destaque
                                        ? floresta
                                        : Colors.white,
                                    foregroundColor: m == destaque
                                        ? lima
                                        : floresta,
                                    child: Text(
                                      '${i + 1}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        Align(
                          alignment: Alignment.bottomRight,
                          child: Material(
                            color: Colors.white,
                            child: InkWell(
                              onTap: () => abrir(
                                Uri.parse(
                                  'https://www.openstreetmap.org/copyright',
                                ),
                              ),
                              child: const Padding(
                                padding: EdgeInsets.all(5),
                                child: Text(
                                  '© OpenStreetMap contributors',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (mapaFalhou)
                  const Text('Mapa incompleto. Consulte os endereços abaixo.'),
                const SizedBox(height: 10),
                Text(
                  'Busca por “${termo == "frango" ? "peito de frango" : termo}” • PreçoMelhor',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Semantics(liveRegion: true, child: Text(status)),
                if (dados != null && !dados.salva && !buscando && !erro)
                  Text(
                    dados.origem,
                    style: const TextStyle(
                      color: floresta,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                if (dados?.salva == true)
                  const Text(
                    'Consulta salva no celular • Confira a data dos preços.',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: floresta,
                    ),
                  ),
                if (buscando) const LinearProgressIndicator(),
                const SizedBox(height: 6),
                const Text(
                  'Preços registrados de produtos relacionados. Marcas e preparo podem variar. Confirme na loja. A economia da troca continua estimada.',
                ),
                for (final m in [
                  destaque,
                  ...mercados.where((m) => m != destaque),
                ]) ...[
                  const SizedBox(height: 12),
                  Painel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          '${mercados.indexOf(m) + 1}  •  ${m.nome}',
                          style: const TextStyle(
                            fontSize: 18,
                            color: floresta,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(m.endereco),
                        if (dados != null &&
                            !dados.ofertas.any((o) => o.loja == m.id))
                          const Text('Sem preço disponível para esta busca.'),
                        for (final o
                            in dados?.ofertas.where((o) => o.loja == m.id) ??
                                <Oferta>[]) ...[
                          const Divider(height: 24),
                          if (o.porKg != null && o.porKg == dados?.menorPreco)
                            const Text(
                              'Menor preço/kg da busca',
                              style: TextStyle(
                                color: floresta,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          Text(o.nome),
                          Text(
                            '${reais(o.preco)}${o.porKg == null ? "" : "  •  ${reais(o.porKg!)}/kg"}',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text('PreçoMelhor • ${o.data}'),
                        ],
                        OutlinedButton.icon(
                          onPressed: () => abrir(
                            Uri.https('www.google.com', '/maps/dir/', {
                              'api': '1',
                              'destination':
                                  '${m.nome}, ${m.endereco.replaceAll("•", ",")}, Goiânia, GO',
                            }),
                          ),
                          icon: const Icon(Icons.directions_outlined),
                          label: const Text('Traçar rota no Google Maps'),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: FilledButton.icon(
            onPressed: buscando ? null : () => atualizar(forcar: true),
            icon: const Icon(Icons.refresh),
            label: Text(buscando ? 'Consultando…' : 'Consultar novamente'),
          ),
        ),
      ),
    );
  }
}
