import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'economia_state.dart';
import 'firebase_options.dart';
import 'lavoisier/configuracao_firebase.dart';
import 'lavoisier/email_local.dart';
import 'lavoisier/historico.dart';
import 'lavoisier/ofertas.dart';
import 'screens/cadastro_screen.dart';
import 'screens/history_screen.dart';
import 'screens/home_patient_screen.dart';
import 'screens/login_screen.dart';
import 'widgets/interface.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kDebugMode) unawaited(prepararPrecos());

  try {
    final app = await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    const urlConfigurada = String.fromEnvironment('FIREBASE_DATABASE_URL');
    final urlBanco = validarUrlBanco(
      urlConfigurada.isEmpty ? app.options.databaseURL : urlConfigurada,
    );
    final database = FirebaseDatabase.instanceFor(
      app: app,
      databaseURL: urlBanco,
    );

    runApp(LavoisierApp(database: database));
  } on FormatException {
    runApp(_app(home: const _Aviso('Confira a configuração do Firebase.')));
  } on FirebaseException {
    runApp(_app(home: const _Aviso('Não foi possível iniciar o Firebase.')));
  }
}

class LavoisierApp extends StatefulWidget {
  const LavoisierApp({super.key, required this.database, this.sessao});

  final FirebaseDatabase database;
  final Stream<User?>? sessao;

  @override
  State<LavoisierApp> createState() => _LavoisierAppState();
}

class _LavoisierAppState extends State<LavoisierApp> {
  bool _avulso = false;
  static const _express = kDebugMode && bool.fromEnvironment('EXPRESS');
  late final _sessao =
      (widget.sessao ?? FirebaseAuth.instance.authStateChanges()).map((
        usuario,
      ) {
        final email = usuario?.email;
        if (email != null && email.trim().isNotEmpty) {
          unawaited(EmailLocal.atualizar(email));
        }
        return usuario;
      });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _sessao,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _app(home: const _Aviso('Não foi possível carregar a conta.'));
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return _app(
            home: const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            ),
          );
        }

        final usuario = snapshot.data;
        if (usuario == null && _avulso) {
          return ChangeNotifierProvider<EconomiaState>(
            key: const ValueKey(false),
            create: (_) =>
                EconomiaState(_express ? HistoricoExpress() : HistoricoLocal()),
            child: _app(
              home: HomePatientScreen(
                modo: _express ? 'Express · demonstração' : 'Neste dispositivo',
                sair: () => setState(() => _avulso = false),
              ),
              routes: {'/history': (_) => const HistoryScreen()},
            ),
          );
        }
        if (usuario == null) {
          return _app(
            key: const ValueKey('login'),
            home: LoginScreen(
              abrir: () => setState(() => _avulso = true),
              express: _express,
            ),
            routes: {'/cadastro': (_) => const CadastroScreen()},
          );
        }

        final historico = widget.database.ref(
          'pacientes/${usuario.uid}/historico',
        );

        return ChangeNotifierProvider(
          key: ValueKey(usuario.uid),
          create: (_) => EconomiaState(HistoricoFirebase(historico)),
          child: _app(
            home: const HomePatientScreen(),
            routes: {
              '/home': (_) => const HomePatientScreen(),
              '/history': (_) => const HistoryScreen(),
            },
          ),
        );
      },
    );
  }
}

MaterialApp _app({
  Key? key,
  required Widget home,
  Map<String, WidgetBuilder> routes = const {},
}) => MaterialApp(
  key: key,
  title: 'Lavoisier Nutrição',
  debugShowCheckedModeBanner: false,
  theme: temaLavoisier(),
  home: home,
  routes: routes,
);

class _Aviso extends StatelessWidget {
  const _Aviso(this.mensagem);

  final String mensagem;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(child: Text(mensagem, textAlign: TextAlign.center)),
  );
}
