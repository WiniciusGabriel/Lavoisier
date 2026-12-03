import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) => const FormularioAcesso();
}

class FormularioAcesso extends StatefulWidget {
  const FormularioAcesso({super.key, this.cadastro = false});

  final bool cadastro;

  @override
  State<FormularioAcesso> createState() => _FormularioAcessoState();
}

class _FormularioAcessoState extends State<FormularioAcesso> {
  final _form = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _email = TextEditingController();
  final _senha = TextEditingController();
  bool _enviando = false;

  @override
  void dispose() {
    _nome.dispose();
    _email.dispose();
    _senha.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (_enviando || !_form.currentState!.validate()) return;

    final auth = FirebaseAuth.instance;
    final email = _email.text.trim();
    final senha = _senha.text;
    final nome = _nome.text.trim();
    setState(() => _enviando = true);

    try {
      if (widget.cadastro) {
        final credenciais = await auth.createUserWithEmailAndPassword(
          email: email,
          password: senha,
        );
        await credenciais.user?.updateDisplayName(nome);
      } else {
        await auth.signInWithEmailAndPassword(email: email, password: senha);
      }
    } on FirebaseAuthException catch (erro) {
      if (!mounted) return;
      final mensagem = switch (erro.code) {
        'invalid-email' => 'Confira o endereço de e-mail.',
        'email-already-in-use' => 'Já existe uma conta com esse e-mail.',
        'weak-password' => 'Escolha uma senha mais forte.',
        'invalid-credential' || 'wrong-password' || 'user-not-found' =>
          'E-mail ou senha inválidos.',
        'too-many-requests' => 'Muitas tentativas. Aguarde e tente novamente.',
        'network-request-failed' => 'Verifique sua conexão e tente novamente.',
        'operation-not-allowed' => 'O acesso por e-mail está indisponível.',
        'user-disabled' => 'Esta conta está desativada.',
        _ => 'Não foi possível concluir o acesso.',
      };
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(mensagem)),
      );
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cadastro = widget.cadastro;
    return Scaffold(
      appBar: AppBar(
        title: Text(cadastro ? 'Lavoisier - Cadastro' : 'Lavoisier - Acesso'),
      ),
      body: AutofillGroup(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                cadastro ? 'Crie sua conta' : 'Bem-vindo ao Lavoisier',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 24),
              if (cadastro) ...[
                TextFormField(
                  controller: _nome,
                  enabled: !_enviando,
                  autofillHints: const [AutofillHints.name],
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    labelText: 'Nome completo',
                    prefixIcon: Icon(Icons.person),
                  ),
                  validator: (valor) =>
                      (valor ?? '').trim().isEmpty ? 'Digite seu nome.' : null,
                ),
                const SizedBox(height: 16),
              ],
              TextFormField(
                controller: _email,
                enabled: !_enviando,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: 'E-mail do paciente',
                  prefixIcon: Icon(Icons.email),
                ),
                validator: (valor) =>
                    RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                        .hasMatch((valor ?? '').trim())
                    ? null
                    : 'Digite um e-mail válido.',
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _senha,
                enabled: !_enviando,
                obscureText: true,
                autofillHints: [
                  cadastro ? AutofillHints.newPassword : AutofillHints.password,
                ],
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: 'Senha',
                  prefixIcon: Icon(Icons.lock),
                ),
                validator: (valor) {
                  if (valor == null || valor.isEmpty) return 'Digite a senha.';
                  if (cadastro && valor.length < 6) {
                    return 'Use pelo menos 6 caracteres.';
                  }
                  return null;
                },
                onFieldSubmitted: (_) => _enviar(),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _enviando ? null : _enviar,
                child: Text(
                  _enviando
                      ? 'Aguarde…'
                      : (cadastro ? 'Confirmar cadastro' : 'Entrar'),
                ),
              ),
              if (!cadastro)
                TextButton(
                  onPressed: _enviando
                      ? null
                      : () => Navigator.pushNamed(context, '/cadastro'),
                  child: const Text('Ainda não tem conta? Cadastrar-se'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}