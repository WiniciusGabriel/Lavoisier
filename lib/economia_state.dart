import 'dart:async';

import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/widgets.dart';

import 'lavoisier/nutricao.dart';
import 'lavoisier/troca.dart';

class EconomiaState extends ChangeNotifier with WidgetsBindingObserver {
  EconomiaState(this._referencia) {
    WidgetsBinding.instance.addObserver(this);
    _programarMudancaDeDia();
    carregar();
  }

  final DatabaseReference _referencia;
  StreamSubscription<DatabaseEvent>? _assinatura;
  Timer? _viradaDoDia;
  bool _encerrado = false;
  bool _carregando = true;
  bool _gravando = false;
  String? _erro;
  List<Troca> _historico = const [];

  bool get carregando => _carregando;
  bool get gravando => _gravando;
  String? get erro => _erro;
  List<Troca> get historico => _historico;
  int get economiaDeHoje => economiaNoDia(_historico, DateTime.now());

  void carregar() {
    _assinatura?.cancel();
    _carregando = true;
    _erro = null;
    notifyListeners();

    _assinatura = _referencia.onValue.listen(
      (evento) {
        if (_encerrado) return;

        final trocas = <Troca>[];
        for (final item in evento.snapshot.children) {
          final id = item.key;
          if (id == null) continue;

          final troca = Troca.doBanco(id, item.value);
          if (troca != null) trocas.add(troca);
        }

        trocas.sort((a, b) {
          final data = b.criadaEm.compareTo(a.criadaEm);
          return data == 0 ? b.id.compareTo(a.id) : data;
        });

        _historico = List.unmodifiable(trocas);
        _carregando = false;
        _erro = null;
        notifyListeners();
      },
      onError: (Object _, StackTrace _) {
        if (_encerrado) return;
        _carregando = false;
        _erro = 'Não foi possível carregar o histórico.';
        notifyListeners();
      },
    );
  }

  Future<void> registrar(Alimento original, double gramas, Alternativa troca) {
    return _gravar(() => _referencia.push().set({
      'original': original.nome,
      'alternativa': troca.alimento.nome,
      'gramasOriginais': gramas,
      'gramasAlternativa': troca.gramas,
      'economiaEmCentavos': troca.economiaEmCentavos,
      'criadaEm': ServerValue.timestamp,
    }));
  }

  Future<void> excluir(Troca troca) =>
      _gravar(() => _referencia.child(troca.id).remove());

  Future<void> _gravar(Future<void> Function() operacao) async {
    if (_gravando || _encerrado) throw StateError('Alteração indisponível.');
    _gravando = true;
    notifyListeners();
    try {
      await operacao();
    } finally {
      _gravando = false;
      if (!_encerrado) notifyListeners();
    }
  }

  void _programarMudancaDeDia() {
    _viradaDoDia?.cancel();
    final agora = DateTime.now();
    final amanha = DateTime(agora.year, agora.month, agora.day + 1);
    _viradaDoDia = Timer(amanha.difference(agora), () {
      notifyListeners();
      _programarMudancaDeDia();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _programarMudancaDeDia();
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _encerrado = true;
    WidgetsBinding.instance.removeObserver(this);
    _viradaDoDia?.cancel();
    _assinatura?.cancel();
    super.dispose();
  }
}