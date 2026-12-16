import '../widgets/interface.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_data.dart';
import '../economia_state.dart';
import '../lavoisier/nutricao.dart';
import 'substitution_screen.dart';
import 'catalogo_screen.dart';

class HomePatientScreen extends StatefulWidget {
  const HomePatientScreen({super.key, this.modo, this.sair});
  final String? modo;
  final VoidCallback? sair;

  @override
  State<HomePatientScreen> createState() => _HomePatientScreenState();
}

class _HomePatientScreenState extends State<HomePatientScreen> {
  final _formulario = GlobalKey<FormState>();
  final _busca = TextEditingController();
  final _quantidade = TextEditingController();
  final _catalogo = AppData.tabelaAlimentos.map(Alimento.daTabela).toList();
  bool _navegando = false;
  bool _saindo = false;

  @override
  void dispose() {
    _busca.dispose();
    _quantidade.dispose();
    super.dispose();
  }

  double? get _gramas => lerGramas(_quantidade.text);

  Future<void> _buscar() async {
    if (_navegando || !_formulario.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final gramas = _gramas!;
    final termo = _normalizar(_busca.text);
    final exato = _catalogo
        .where((a) => _normalizar(a.nome) == termo)
        .firstOrNull;
    final encontrados = exato != null
        ? [exato]
        : _catalogo
              .where((alimento) => _normalizar(alimento.nome).contains(termo))
              .toList();

    if (encontrados.isEmpty) {
      _avisar('Alimento não encontrado no catálogo.');
      return;
    }

    ScaffoldMessenger.of(context).clearSnackBars();
    _navegando = true;
    try {
      final alimento = encontrados.length == 1
          ? encontrados.single
          : await showModalBottomSheet<Alimento>(
              context: context,
              builder: (context) => SafeArea(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    const ListTile(title: Text('Qual alimento foi prescrito?')),
                    for (final item in encontrados)
                      ListTile(
                        title: Text(item.nome),
                        onTap: () => Navigator.pop(context, item),
                      ),
                  ],
                ),
              ),
            );

      if (!mounted || alimento == null) return;
      if (!alimento.temDadosCompletos) {
        _avisar('Faltam dados nutricionais ou de preço para este alimento.');
        return;
      }

      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => SubstituicaoScreen(
            alimentoOriginal: alimento,
            gramasOriginais: gramas,
            catalogo: _catalogo,
          ),
        ),
      );
    } finally {
      _navegando = false;
    }
  }

  static String _normalizar(String texto) {
    var resultado = texto.trim().toLowerCase().replaceAll(
      RegExp(r'[-\s]+'),
      ' ',
    );
    const grupos = {
      'a': 'áàâãä',
      'e': 'éèêë',
      'i': 'íìîï',
      'o': 'óòôõö',
      'u': 'úùûü',
      'c': 'ç',
    };
    for (final grupo in grupos.entries) {
      resultado = resultado.replaceAll(RegExp('[${grupo.value}]'), grupo.key);
    }
    return resultado.replaceAll('mussarela', 'mucarela');
  }

  Future<void> _abrirCatalogo() async {
    FocusScope.of(context).unfocus();
    final gramas = _gramas;
    if (gramas == null && _quantidade.text.trim().isNotEmpty) {
      _avisar(
        'Corrija a quantidade ou deixe o campo vazio para consultar 100 g.',
      );
      return;
    }
    final escolhido = await Navigator.push<Alimento>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            CatalogoScreen(alimentos: _catalogo, gramas: gramas ?? 100),
      ),
    );
    if (!mounted || escolhido == null) return;
    setState(() {
      _busca.text = escolhido.nome;
      if (gramas == null) _quantidade.text = '100';
    });
  }

  Future<void> _sair() async {
    if (_saindo) return;
    if (widget.sair != null) {
      widget.sair!();
      return;
    }
    setState(() => _saindo = true);
    try {
      await FirebaseAuth.instance.signOut();
    } on FirebaseAuthException {
      if (mounted) _avisar('Não foi possível sair da conta.');
    } finally {
      if (mounted) setState(() => _saindo = false);
    }
  }

  void _avisar(String texto) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<EconomiaState>();
    final termo = _normalizar(_busca.text);
    final sugestoes = _catalogo
        .where((a) => _normalizar(a.nome).contains(termo))
        .take(3);
    final selecionado = sugestoes
        .where((a) => _normalizar(a.nome) == termo)
        .firstOrNull;
    final economia = estado.carregando
        ? 'Carregando…'
        : estado.erro != null
        ? 'Economia indisponível'
        : reais(estado.economiaDeHoje);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.modo ?? 'Lavoisier'),
        leading: const Icon(Icons.eco_rounded),
        titleSpacing: 0,
        automaticallyImplyLeading: false,
      ),
      body: Form(
        key: _formulario,
        autovalidateMode: AutovalidateMode.onUserInteractionIfError,
        child: Pagina(
          resumo: Semantics(
            liveRegion: true,
            container: true,
            child: Destaque(
              'Economia de hoje',
              economia,
              Icons.savings_outlined,
              extra: estado.erro != null
                  ? TextButton(
                      style: TextButton.styleFrom(foregroundColor: lima),
                      onPressed: estado.carregar,
                      child: const Text('Tentar novamente'),
                    )
                  : null,
            ),
          ),
          conteudo: Painel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Titulo('O que você quer substituir?'),
                const SizedBox(height: 8),
                const Text(
                  'Use a porção do seu plano alimentar para comparar custos e nutrientes.',
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _busca,
                  onChanged: (_) => setState(() {}),
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Alimento prescrito',
                    hintText: 'Ex.: Patinho',
                    prefixIcon: Icon(Icons.search),
                  ),
                  validator: (valor) => (valor ?? '').trim().isEmpty
                      ? 'Digite um alimento.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _quantidade,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.search,
                  decoration: const InputDecoration(
                    labelText: 'Quantidade prescrita',
                    suffixText: 'g',
                    prefixIcon: Icon(Icons.scale),
                  ),
                  validator: (_) => quantidadeValida(_gramas)
                      ? null
                      : 'Informe de 0,1 a 10.000 g, com até uma casa decimal.',
                  onFieldSubmitted: (_) => _buscar(),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _abrirCatalogo,
                    icon: const Icon(Icons.menu_book_outlined),
                    label: Text('Explorar catálogo (${_catalogo.length})'),
                  ),
                ),
                if (selecionado != null && selecionado.preco != null)
                  Text(
                    'Preço de referência · ${reais(selecionado.custoEmCentavos(100))} por 100 g',
                    style: const TextStyle(
                      color: floresta,
                      fontWeight: FontWeight.w600,
                    ),
                  )
                else if (sugestoes.isEmpty)
                  const Text('Nenhuma sugestão. Tente parte do nome.')
                else ...[
                  const Text(
                    'Sugestões do catálogo',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final item in sugestoes)
                        ActionChip(
                          label: Text(item.nome, softWrap: true),
                          onPressed: () {
                            setState(() => _busca.text = item.nome);
                          },
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          acoes: Acao('Buscar substituições', _buscar, icone: Icons.search),
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        elevation: 0,
        currentIndex: 0,
        selectedItemColor: floresta,
        unselectedItemColor: const Color(0xff42574e),
        onTap: (indice) async {
          if (indice == 1) {
            ScaffoldMessenger.of(context).removeCurrentSnackBar();
            await Navigator.pushNamed(context, '/history');
          }
          if (indice == 2) await _sair();
        },
        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.home),
            label: 'Início',
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.history),
            label: 'Histórico',
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.logout),
            label: _saindo ? 'Saindo…' : 'Sair',
          ),
        ],
      ),
    );
  }
}
