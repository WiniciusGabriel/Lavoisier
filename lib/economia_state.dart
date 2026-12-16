import 'dart:async';

import 'package:flutter/widgets.dart';

import 'lavoisier/historico.dart';
import 'lavoisier/nutricao.dart';
import 'lavoisier/troca.dart';

class EconomiaState extends ChangeNotifier with WidgetsBindingObserver {
  EconomiaState(this._fonte) {
    WidgetsBinding.instance.addObserver(this);
    _programarMudancaDeDia();
    carregar();
  }

  final Historico _fonte;
  StreamSubscription<List<Troca>>? _assinatura;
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

    _assinatura = _fonte.observar().listen(
      (trocas) {
        if (_encerrado) return;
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

  Future<void> registrar(
    Alimento original,
    double gramas,
    Alternativa troca, {
    Troca? anterior,
  }) {
    return _gravar(
      () => _fonte.salvar({
        'original': original.nome,
        'alternativa': troca.alimento.nome,
        'gramasOriginais': gramas,
        'gramasAlternativa': troca.gramas,
        'economiaEmCentavos': troca.economiaEmCentavos,
      }, anterior),
    );
  }

  Future<void> excluir(Troca troca) => _gravar(() => _fonte.excluir(troca.id));

  Future<void> _gravar(Future<void> Function() operacao) async {
    if (_gravando || _encerrado || _carregando || _erro != null) {
      throw StateError('Alteração indisponível.');
    }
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
    _fonte.fechar();
    WidgetsBinding.instance.removeObserver(this);
    _viradaDoDia?.cancel();
    _assinatura?.cancel();
    super.dispose();
  }
}
