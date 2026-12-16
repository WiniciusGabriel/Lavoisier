import '../widgets/interface.dart';
import '../lavoisier/email_local.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key, required this.abrir, required this.express});
  final VoidCallback abrir;
  final bool express;

  @override
  Widget build(BuildContext context) =>
      FormularioAcesso(abrir: abrir, express: express);
}

class FormularioAcesso extends StatefulWidget {
  const FormularioAcesso({
    super.key,
    this.cadastro = false,
    this.abrir,
    this.express = false,
  });

  final bool cadastro;
  final VoidCallback? abrir;
  final bool express;

  @override
  State<FormularioAcesso> createState() => _FormularioAcessoState();
}

class _FormularioAcessoState extends State<FormularioAcesso> {
  final _form = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _email = TextEditingController();
  final _focoEmail = FocusNode();
  final _focoSenha = FocusNode();
  String? _sugestao;
  final _senha = TextEditingController();
  bool _oculta = true;
  bool _enviando = false;

  @override
  void initState() {
    super.initState();
    if (!widget.cadastro) {
      EmailLocal.ler().then((email) {
        if (mounted && email != null) setState(() => _sugestao = email);
      });
    }
  }

  Future<void> _esquecer() async {
    final removeu = await EmailLocal.atualizar(null);
    if (!mounted) return;
    if (removeu) {
      setState(() => _sugestao = null);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível remover a sugestão.')),
      );
    }
  }

  @override
  void dispose() {
    _nome.dispose();
    _focoEmail.dispose();
    _focoSenha.dispose();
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
        'invalid-credential' ||
        'wrong-password' ||
        'user-not-found' => 'E-mail ou senha inválidos.',
        'too-many-requests' => 'Muitas tentativas. Aguarde e tente novamente.',
        'network-request-failed' => 'Verifique sua conexão e tente novamente.',
        'operation-not-allowed' => 'O acesso por e-mail está indisponível.',
        'user-disabled' => 'Esta conta está desativada.',
        _ => 'Não foi possível concluir o acesso.',
      };
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(mensagem)));
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cadastro = widget.cadastro;
    return Scaffold(
      appBar: AppBar(title: const Text('Lavoisier')),
      body: AutofillGroup(
        child: Form(
          key: _form,
          autovalidateMode: AutovalidateMode.onUnfocus,
          child: Pagina(
            resumo: const Destaque(
              'Nutrição e economia',
              'Compare porções e economize nas refeições.',
              Icons.eco_outlined,
            ),
            conteudo: Painel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Titulo(
                    cadastro ? 'Crie sua conta' : 'Bem-vindo ao Lavoisier',
                  ),
                  const SizedBox(height: 20),
                  if (cadastro) ...[
                    TextFormField(
                      controller: _nome,
                      enabled: !_enviando,
                      autofillHints: const [AutofillHints.name],
                      decoration: const InputDecoration(
                        labelText: 'Nome completo',
                        prefixIcon: Icon(Icons.person),
                      ),
                      validator: (valor) => (valor ?? '').trim().isEmpty
                          ? 'Digite seu nome.'
                          : null,
                    ),
                    const SizedBox(height: 16),
                  ],
                  TextFormField(
                    controller: _email,
                    focusNode: _focoEmail,
                    textInputAction: TextInputAction.next,
                    enabled: !_enviando,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    decoration: const InputDecoration(
                      labelText: 'E-mail do paciente',
                      prefixIcon: Icon(Icons.email),
                    ),
                    validator: (valor) =>
                        RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                            .hasMatch((valor ?? '').trim())
                        ? null
                        : 'Digite um e-mail válido.',
                  ),
                  if (!cadastro && !_enviando && _sugestao != null)
                    ListenableBuilder(
                      listenable: Listenable.merge([_email, _focoEmail]),
                      builder: (context, _) {
                        final email = _sugestao!;
                        final busca = _email.text.trim().toLowerCase();
                        if (!_focoEmail.hasFocus ||
                            !email.toLowerCase().startsWith(busca)) {
                          return const SizedBox.shrink();
                        }
                        return TextFieldTapRegion(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Material(
                              color: const Color(0xff242424),
                              borderRadius: BorderRadius.circular(12),
                              clipBehavior: Clip.antiAlias,
                              child: Row(
                                children: [
                                  Expanded(
                                    child: InkWell(
                                      onTap: () {
                                        _email.value = TextEditingValue(
                                          text: email,
                                          selection: TextSelection.collapsed(
                                            offset: email.length,
                                          ),
                                        );
                                        _focoSenha.requestFocus();
                                      },
                                      child: Container(
                                        constraints: const BoxConstraints(
                                          minHeight: 48,
                                        ),
                                        alignment: Alignment.centerLeft,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 10,
                                        ),
                                        child: Text(
                                          email,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip:
                                        'Esquecer e-mail neste dispositivo',
                                    onPressed: _esquecer,
                                    icon: const Icon(
                                      Icons.close,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _senha,
                    focusNode: _focoSenha,
                    enabled: !_enviando,
                    obscureText: _oculta,
                    autofillHints: [
                      cadastro
                          ? AutofillHints.newPassword
                          : AutofillHints.password,
                    ],
                    decoration: InputDecoration(
                      suffixIcon: IconButton(
                        tooltip: _oculta ? 'Mostrar senha' : 'Ocultar senha',
                        onPressed: () => setState(() => _oculta = !_oculta),
                        icon: Icon(
                          _oculta
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                      labelText: 'Senha',
                      prefixIcon: const Icon(Icons.lock),
                    ),
                    validator: (valor) {
                      if (valor == null || valor.isEmpty) {
                        return 'Digite a senha.';
                      }
                      if (cadastro && valor.length < 6) {
                        return 'Use pelo menos 6 caracteres.';
                      }
                      return null;
                    },
                    onFieldSubmitted: (_) => _enviar(),
                  ),
                ],
              ),
            ),
            acoes: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Acao(
                  _enviando
                      ? 'Aguarde…'
                      : (cadastro ? 'Confirmar cadastro' : 'Entrar'),
                  _enviar,
                  ocupado: _enviando,
                ),
                if (cadastro)
                  TextButton(
                    onPressed: _enviando ? null : () => Navigator.pop(context),
                    child: const Text('Voltar ao login'),
                  ),
                if (!cadastro)
                  TextButton(
                    onPressed: _enviando
                        ? null
                        : () => Navigator.pushNamed(context, '/cadastro'),
                    child: const Text('Ainda não tem conta? Cadastrar-se'),
                  ),
                if (!cadastro)
                  TextButton(
                    onPressed: _enviando
                        ? null
                        : () async {
                            final aceitou = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: Text(
                                  widget.express
                                      ? 'Demonstração Express'
                                      : 'Usar sem conta?',
                                ),
                                content: Text(
                                  widget.express
                                      ? 'Use apenas dados fictícios. O histórico é compartilhado por quem usa este servidor local.'
                                      : 'As trocas ficam neste dispositivo, separadas da sua conta. Quem tiver acesso a este perfil poderá vê-las.',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx, false),
                                    child: const Text('Cancelar'),
                                  ),
                                  FilledButton(
                                    onPressed: () => Navigator.pop(ctx, true),
                                    child: const Text('Continuar'),
                                  ),
                                ],
                              ),
                            );
                            if (mounted && aceitou == true) {
                              widget.abrir?.call();
                            }
                          },
                    child: Text(
                      widget.express
                          ? 'Testar servidor Express'
                          : 'Usar neste dispositivo',
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
