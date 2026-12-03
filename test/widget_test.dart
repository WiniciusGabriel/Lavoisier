import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lavoisier/main.dart';

class _Paciente implements User {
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