import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app_data.dart';
import '../economia_state.dart';
import 'login_screen.dart';
import 'substitution_screen.dart';

class HomePatientScreen extends StatefulWidget {
  const HomePatientScreen({super.key});

  @override
  State<HomePatientScreen> createState() => _HomePatientScreenState();
}

class _HomePatientScreenState extends State<HomePatientScreen> {
  final TextEditingController _buscaController = TextEditingController();

  @override
  void dispose() {
    _buscaController.dispose();
    super.dispose();
  }

  Future<void> _onTabTapped(int index) async {
    if (index == 1) {
      await Navigator.pushNamed(context, '/history');
    } else if (index == 2) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('usuario_email');

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
      );
    }
  }

  void _buscarSubstituicao() {
    final busca = _buscaController.text.trim().toLowerCase();
    if (busca.isEmpty) return;

    final alimentosEncontrados = AppData.tabelaAlimentos.where(
      (item) => item['nome'].toString().toLowerCase().contains(busca),
    );

    if (alimentosEncontrados.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Alimento não encontrado na base de dados.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final alimentoOriginal = alimentosEncontrados.first;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SubstituicaoScreen(
          alimentoOriginal: alimentoOriginal,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final economiaDoDia = context.watch<EconomiaState>().economiaDoDia;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Lavoisier - Nutrição e Economia',
          style: TextStyle(color: Colors.black),
        ),
        backgroundColor: Colors.green,
        elevation: 0,
        automaticallyImplyLeading: false,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          Card(
            color: Colors.green.shade100,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  const Text(
                    'Economia Total Gerada Hoje',
                    style: TextStyle(fontSize: 14, color: Colors.black54),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'R\$ ${economiaDoDia.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 32),
          const Text(
            'O que está na sua dieta hoje?',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Digite um alimento da sua dieta para encontrar opções mais '
            'baratas da mesma categoria.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _buscaController,
            decoration: InputDecoration(
              labelText: 'Ex: Salmão, Patinho, Quinoa...',
              border: const OutlineInputBorder(),
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                icon: const Icon(Icons.send, color: Colors.green),
                onPressed: _buscarSubstituicao,
              ),
            ),
            onSubmitted: (_) => _buscarSubstituicao(),
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 0,
        onTap: _onTabTapped,
        selectedItemColor: Colors.green,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Início'),
          BottomNavigationBarItem(icon: Icon(Icons.history), label: 'Histórico'),
          BottomNavigationBarItem(icon: Icon(Icons.logout), label: 'Sair'),
        ],
      ),
    );
  }
}