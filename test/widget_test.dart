import 'package:shared_preferences/shared_preferences.dart';

import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lavoisier/main.dart';

class _Paciente implements User {
  @override
  String get email => 'paciente@example.com';

  @override
  String get uid => 'paciente-teste';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Banco implements FirebaseDatabase {
  final referencia = _Historico();
  String? caminho;

  @override
  DatabaseReference ref([String? path]) {
    caminho = path;
    return referencia;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Historico implements DatabaseReference {
  final _eventos = StreamController<DatabaseEvent>.broadcast();
  Map<String, Object?>? registro;

  @override
  Stream<DatabaseEvent> get onValue => _eventos.stream;

  @override
  DatabaseReference push() => this;

  @override
  DatabaseReference child(String path) => this;

  @override
  Future<void> set(Object? value) async {
    registro = Map<String, Object?>.from(value! as Map);
    registro!['criadaEm'] = DateTime.now().millisecondsSinceEpoch;
    publicar();
  }

  @override
  Future<void> remove() async {
    registro = null;
    publicar();
  }

  void publicar() => _eventos.add(_Evento(registro));
  void falhar() => _eventos.addError(StateError('falha simulada'));
  Future<void> fechar() => _eventos.close();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Evento implements DatabaseEvent {
  _Evento(this.registro);

  final Map<String, Object?>? registro;

  @override
  DataSnapshot get snapshot => _Snapshot(null, registro);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Snapshot implements DataSnapshot {
  _Snapshot(this.key, this.value);

  @override
  final String? key;

  @override
  final Map<String, Object?>? value;

  @override
  Iterable<DataSnapshot> get children =>
      value == null ? [] : [_Snapshot('troca-1', value)];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('explora o catálogo por categoria e seleciona o alimento', (
    tester,
  ) async {
    final banco = _Banco();
    await tester.pumpWidget(
      LavoisierApp(database: banco, sessao: Stream<User?>.value(_Paciente())),
    );
    await tester.pumpAndSettle();
    banco.referencia.publicar();
    await tester.pumpAndSettle();
    Future<void> tocar(Finder alvo) async {
      await tester.ensureVisible(alvo);
      await tester.pumpAndSettle();
      await tester.tap(alvo);
      await tester.pumpAndSettle();
    }

    await tocar(find.textContaining('Explorar catálogo'));
    await tocar(find.text('Frutas'));
    await tocar(find.text('Só com trocas mais baratas'));
    await tocar(find.text('Só com trocas mais baratas'));
    await tocar(find.text('Abacaxi'));
    final campos = tester.widgetList<EditableText>(find.byType(EditableText));
    expect(campos.first.controller.text, 'Abacaxi');
    expect(campos.last.controller.text, '100');
    await tocar(find.text('Buscar substituições'));
    expect(find.textContaining('Mamão Formosa'), findsWidgets);
    await tester.pumpWidget(const SizedBox());
    await banco.referencia.fechar();
  });

  testWidgets(
    'sugere o e-mail da sessão somente ao focar e permite esquecê-lo',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final banco = _Banco();
      final sessao = StreamController<User?>.broadcast();
      addTearDown(banco.referencia.fechar);
      addTearDown(sessao.close);
      await tester.pumpWidget(
        LavoisierApp(database: banco, sessao: sessao.stream),
      );
      sessao.add(_Paciente());
      await tester.pumpAndSettle();
      sessao.add(null);
      await tester.pumpAndSettle();
      final campo = find.byType(TextFormField).first;
      final email = _Paciente().email;
      expect(find.text(email), findsNothing);
      await tester.tap(campo);
      await tester.pumpAndSettle();
      expect(find.text(email), findsOneWidget);
      await tester.enterText(campo, 'outro');
      await tester.pumpAndSettle();
      expect(find.text(email), findsNothing);
      await tester.enterText(campo, 'PAC');
      await tester.pumpAndSettle();
      await tester.tap(find.text(email));
      await tester.pumpAndSettle();
      final campos = tester.widgetList<EditableText>(find.byType(EditableText));
      expect(campos.first.controller.text, email);
      expect(campos.last.focusNode.hasFocus, isTrue);
      expect(campos.last.controller.text, isEmpty);
      await tester.tap(campo);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Esquecer e-mail neste dispositivo'));
      await tester.pumpAndSettle();
      await tester.enterText(campo, '');
      await tester.pumpAndSettle();
      expect(find.text(email), findsNothing);
      expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
      await tester.pumpWidget(const SizedBox());
    },
  );

  for (final tamanho in const [
    Size(390, 844),
    Size(740, 320),
    Size(320, 568),
  ]) {
    testWidgets('contraste, rótulos e alvos de toque em $tamanho', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = tamanho;
      addTearDown(tester.view.reset);
      if (tamanho.width == 320) {
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      }
      SharedPreferences.setMockInitialValues({});
      final banco = _Banco();
      addTearDown(banco.referencia.fechar);
      await tester.pumpWidget(
        LavoisierApp(database: banco, sessao: Stream<User?>.value(null)),
      );
      await tester.pumpAndSettle();
      Future<void> tocar(Finder alvo) async {
        await tester.pumpAndSettle();
        await tester.ensureVisible(alvo);
        await tester.pumpAndSettle();
        await tester.tap(alvo);
        await tester.pumpAndSettle();
      }

      Future<void> conferir(String tela) async {
        for (final regra in [
          androidTapTargetGuideline,
          labeledTapTargetGuideline,
          textContrastGuideline,
        ]) {
          await expectLater(tester, meetsGuideline(regra), reason: tela);
        }
      }

      await conferir('Acesso');
      await tocar(find.text('Ainda não tem conta? Cadastrar-se'));
      await conferir('Cadastro');
      await tocar(find.text('Voltar ao login'));
      expect(find.text('Usar neste dispositivo'), findsNothing);
      await tocar(find.byTooltip('Modo local'));
      await tocar(find.text('Continuar'));
      await conferir('Início');
      await tester.enterText(find.byType(TextFormField).first, 'Patinho');
      await tester.enterText(find.byType(TextFormField).last, '150');
      await tocar(find.text('Buscar substituições'));
      await conferir('Comparação');
      await tocar(find.text('Trocar'));
      await tocar(find.text('Histórico'));
      await conferir('Histórico');
      await tocar(find.byTooltip('Editar porção'));
      await conferir('Edição');
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('modo local recupera, edita e exclui sem acessar a conta', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final banco = _Banco();
    Future<void> tocar(String nome) async {
      final alvo = find.text(nome);
      await tester.ensureVisible(alvo);
      await tester.pumpAndSettle();
      await tester.tap(alvo);
      await tester.pumpAndSettle();
    }

    Future<void> abrir() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        LavoisierApp(database: banco, sessao: Stream<User?>.value(null)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Modo local'));
      await tester.pumpAndSettle();
      await tocar('Continuar');
    }

    await abrir();
    await tester.enterText(find.byType(TextFormField).first, 'Patinho');
    await tester.enterText(find.byType(TextFormField).last, '150');
    await tocar('Buscar substituições');
    await tocar('Trocar');
    await abrir();
    await tocar('Histórico');
    expect(find.textContaining('De 150 g'), findsOneWidget);
    await tester.tap(find.byTooltip('Editar porção'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '0');
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Salvar alteração'),
          )
          .onPressed,
      isNull,
    );
    await tester.enterText(find.byType(TextFormField), '200');
    await tester.pumpAndSettle();
    await tocar('Salvar alteração');
    await abrir();
    await tocar('Histórico');
    expect(find.textContaining('De 200 g'), findsOneWidget);
    expect(find.textContaining('De 150 g'), findsNothing);
    await tester.tap(find.byTooltip('Excluir troca'));
    await tester.pumpAndSettle();
    await tocar('Excluir');
    await abrir();
    await tocar('Histórico');
    expect(find.text('Nenhuma substituição registrada.'), findsOneWidget);
    expect(banco.caminho, isNull);
    await tester.pumpWidget(const SizedBox());
    await banco.referencia.fechar();
  });

  for (final largura in [320.0, 1024.0]) {
    testWidgets('fluxo acessível com largura $largura', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(largura, 740);
      addTearDown(tester.view.reset);
      if (largura == 320) {
        tester.platformDispatcher.textScaleFactorTestValue = 1.6;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      }
      final banco = _Banco();
      final sessao = StreamController<User?>.broadcast();
      await tester.pumpWidget(
        LavoisierApp(database: banco, sessao: sessao.stream),
      );
      sessao.add(null);
      await tester.pumpAndSettle();
      Future<void> tocar(Finder alvo) async {
        await tester.ensureVisible(alvo);
        await tester.pumpAndSettle();
        await tester.tap(alvo);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      await tocar(find.byTooltip('Mostrar senha'));
      expect(find.byTooltip('Ocultar senha'), findsOneWidget);
      sessao.add(_Paciente());
      await tester.pumpAndSettle();
      banco.referencia.publicar();
      await tester.pumpAndSettle();
      expect(find.text('R\$ 0,00'), findsOneWidget);
      await tocar(find.widgetWithText(ActionChip, 'Patinho (Carne Magra)'));
      await tester.enterText(find.byType(TextFormField).last, '150');
      await tocar(find.text('Buscar substituições'));
      expect(find.bySemanticsLabel(RegExp('Economia de')), findsWidgets);
      await tocar(find.text('Trocar'));
      await tocar(find.text('Histórico'));
      expect(find.byTooltip('Excluir troca'), findsOneWidget);
      await tocar(find.byTooltip('Voltar ao início'));
      expect(find.text('Buscar substituições'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await sessao.close();
      await banco.referencia.fechar();
    });
  }

  testWidgets('abre login e valida formulário de cadastro', (tester) async {
    final banco = _Banco();
    await tester.pumpWidget(
      LavoisierApp(database: banco, sessao: Stream<User?>.value(null)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bem-vindo ao Lavoisier'), findsOneWidget);
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
    expect(find.text('Digite um e-mail válido.'), findsOneWidget);
    expect(find.text('Digite a senha.'), findsOneWidget);

    await tester.tap(find.textContaining('Cadastrar-se'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, '123');
    await tester.tap(find.text('Confirmar cadastro'));
    await tester.pumpAndSettle();
    expect(find.text('Digite seu nome.'), findsOneWidget);
    expect(find.text('Use pelo menos 6 caracteres.'), findsOneWidget);

    await banco.referencia.fechar();
  });

  testWidgets('busca uma porção, grava a troca e exclui do histórico', (
    tester,
  ) async {
    final banco = _Banco();
    await tester.pumpWidget(
      LavoisierApp(database: banco, sessao: Stream<User?>.value(_Paciente())),
    );
    await tester.pump();
    expect(banco.caminho, 'pacientes/paciente-teste/historico');

    banco.referencia.publicar();
    await tester.pumpAndSettle();
    expect(find.text('R\$ 0,00'), findsOneWidget);

    await tester.tap(find.text('Buscar substituições'));
    await tester.pumpAndSettle();
    expect(find.text('Digite um alimento.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'Inexistente');
    await tester.enterText(find.byType(TextFormField).last, '150');
    await tester.tap(find.text('Buscar substituições'));
    await tester.pump();
    expect(find.text('Alimento não encontrado no catálogo.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'Patinho');
    await tester.tap(find.text('Buscar substituições'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Lombo Suíno'), findsOneWidget);
    await tester.ensureVisible(find.textContaining('Lombo Suíno'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Lombo Suíno'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Trocar'));
    await tester.pumpAndSettle();
    expect(banco.referencia.registro?['original'], contains('Patinho'));
    expect(find.text('R\$ 0,00'), findsNothing);

    await tester.tap(find.text('Histórico'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Lombo Suíno'), findsOneWidget);
    await tester.tap(find.byTooltip('Excluir troca'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(banco.referencia.registro, isNotNull);

    await tester.tap(find.byTooltip('Excluir troca'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Excluir'));
    await tester.pumpAndSettle();
    expect(find.text('Nenhuma substituição registrada.'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('R\$ 0,00'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await banco.referencia.fechar();
  });

  testWidgets('mostra erro do histórico e permite nova consulta', (
    tester,
  ) async {
    final banco = _Banco();
    await tester.pumpWidget(
      LavoisierApp(database: banco, sessao: Stream<User?>.value(_Paciente())),
    );
    await tester.pump();
    banco.referencia.falhar();
    await tester.pumpAndSettle();
    expect(find.text('Economia indisponível'), findsOneWidget);

    await tester.tap(find.text('Histórico'));
    await tester.pumpAndSettle();
    expect(find.text('Não foi possível carregar o histórico.'), findsOneWidget);
    await tester.tap(find.text('Tentar novamente').last);
    banco.referencia.publicar();
    await tester.pumpAndSettle();
    expect(find.text('Nenhuma substituição registrada.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await banco.referencia.fechar();
  });
}
