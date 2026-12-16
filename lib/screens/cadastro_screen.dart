import 'package:flutter/material.dart';

import 'login_screen.dart';

class CadastroScreen extends StatelessWidget {
  const CadastroScreen({super.key});

  @override
  Widget build(BuildContext context) => const FormularioAcesso(cadastro: true);
}
