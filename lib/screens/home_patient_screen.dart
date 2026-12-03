import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_data.dart';
import '../economia_state.dart';
import '../lavoisier/nutricao.dart';
import 'substitution_screen.dart';

class HomePatientScreen extends StatefulWidget {
  const HomePatientScreen({super.key});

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

  double? get _gramas {
    final entrada = _quantidade.text.trim();
    if (!RegExp(r'^\d+(?:[.,]\d)?$').hasMatch(entrada)) return null;
    return double.tryParse(entrada.replaceFirst(',', '.'));
  }

  Future<void> _buscar() async {
    if (_navegando || !_formulario.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final gramas = _gramas!;
    final termo = _normalizar(_busca.text);
    final encontrados = _catalogo
        .where((alimento) => _normalizar(alimento.nome).contains(termo))
        .toList();

    if (encontrados.isEmpty) {
      _avisar('Alimento não encontrado no catálogo.');
      return;
    }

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
    var resultado = texto.trim().toLowerCase();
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
    return resultado;
  }

  Future<void> _sair() async {
    if (_saindo) return;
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
    final economia = estado.carregando
        ? 'Carregando…'
        : estado.erro != null
        ? 'Economia indisponível'
        : reais(estado.economiaDeHoje);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lavoisier - Nutrição e Economia'),
        automaticallyImplyLeading: false,
      ),
      body: Form(
        key: _formulario,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              color: Colors.green.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Text('Economia de hoje'),
                    Text(
                      economia,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    if (estado.erro != null)
                      TextButton(
                        onPressed: estado.carregar,
                        child: const Text('Tentar novamente'),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 28),
            Text(
              'O que está na sua dieta hoje?',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            const Text(
              'Informe o alimento e a quantidade prescrita para comparar as porções.',
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _busca,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Alimento prescrito',
                hintText: 'Ex.: Patinho',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.search),
              ),
              validator: (valor) =>
                  (valor ?? '').trim().isEmpty ? 'Digite um alimento.' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _quantidade,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                labelText: 'Quantidade prescrita',
                suffixText: 'g',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.scale),
              ),
              validator: (_) => quantidadeValida(_gramas)
                  ? null
                  : 'Informe de 0,1 a 10.000 g, com até uma casa decimal.',
              onFieldSubmitted: (_) => _buscar(),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _buscar,
              child: const Text('Buscar substituições'),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 0,
        onTap: (indice) async {
          if (indice == 1) await Navigator.pushNamed(context, '/history');
          if (indice == 2) await _sair();
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Início'),
          BottomNavigationBarItem(icon: Icon(Icons.history), label: 'Histórico'),
          BottomNavigationBarItem(icon: Icon(Icons.logout), label: 'Sair'),
        ],
      ),
    );
  }
}