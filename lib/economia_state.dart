import 'package:flutter/foundation.dart';

class EconomiaState extends ChangeNotifier {
  int _economiaEmCentavos = 0;

  double get economiaDoDia => _economiaEmCentavos / 100;

  void registrarEconomia(double valor) {
    _economiaEmCentavos += (valor * 100).round();
    notifyListeners();
  }
}