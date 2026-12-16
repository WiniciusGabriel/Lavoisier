import 'package:flutter/material.dart';

const floresta = Color(0xff104c40);
const lima = Color(0xffd9f79b);

ThemeData temaLavoisier() {
  final base = ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: floresta,
      primary: floresta,
      surface: Colors.white,
    ),
    scaffoldBackgroundColor: const Color(0xfff4f7f3),
  );
  final borda = OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: const BorderSide(color: Color(0xff81968e)),
  );
  return base.copyWith(
    appBarTheme: AppBarTheme(
      backgroundColor: const Color(0xfff4f7f3),
      foregroundColor: floresta,
      centerTitle: false,
      titleTextStyle: base.textTheme.titleLarge!.copyWith(
        fontWeight: FontWeight.w800,
        fontSize: 21,
        color: floresta,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      errorMaxLines: 4,
      border: borda,
      enabledBorder: borda,
      focusedBorder: borda.copyWith(
        borderSide: const BorderSide(color: floresta, width: 2),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 54),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: base.textTheme.labelLarge!.copyWith(
          fontWeight: FontWeight.w700,
          fontSize: 16,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: floresta,
      actionTextColor: lima,
    ),
  );
}

class Titulo extends StatelessWidget {
  const Titulo(this.texto, {super.key});
  final String texto;
  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      texto,
      style: const TextStyle(
        fontSize: 23,
        height: 1.2,
        fontWeight: FontWeight.w800,
        color: floresta,
      ),
    ),
  );
}

class Painel extends StatelessWidget {
  const Painel({super.key, required this.child, this.destaque = false});
  final Widget child;
  final bool destaque;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: destaque ? floresta : Colors.white,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: destaque ? floresta : const Color(0xffdce6df)),
    ),
    child: destaque
        ? DefaultTextStyle.merge(
            style: const TextStyle(color: Colors.white),
            child: child,
          )
        : child,
  );
}

// A coluna de ações rola junto com o conteúdo se o teclado reduzir a altura.
class Pagina extends StatelessWidget {
  const Pagina({
    super.key,
    required this.resumo,
    required this.conteudo,
    required this.acoes,
  });
  final Widget resumo, conteudo, acoes;
  @override
  Widget build(BuildContext context) => SafeArea(
    child: LayoutBuilder(
      builder: (context, limites) {
        final ampla =
            limites.maxWidth >= 760 &&
            MediaQuery.textScalerOf(context).scale(16) <= 22;
        final blocos = ampla
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 4, child: resumo),
                  const SizedBox(width: 24),
                  Expanded(flex: 6, child: conteudo),
                ],
              )
            : Column(children: [resumo, const SizedBox(height: 16), conteudo]);
        final compacto =
            limites.maxHeight < 390 ||
            MediaQuery.textScalerOf(context).scale(16) > 24;
        final rodape = Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: acoes,
        );
        final lista = SingleChildScrollView(
          padding: const EdgeInsets.only(top: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [blocos, if (compacto) rodape],
          ),
        );
        return Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: ampla ? 990 : 560),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.center,
                      child: SizedBox(width: double.infinity, child: lista),
                    ),
                  ),
                  if (!compacto) rodape,
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}

class Acao extends StatelessWidget {
  const Acao(
    this.texto,
    this.executar, {
    super.key,
    this.icone = Icons.arrow_forward_rounded,
    this.ocupado = false,
  });
  final String texto;
  final VoidCallback? executar;
  final IconData icone;
  final bool ocupado;
  @override
  Widget build(BuildContext context) => FilledButton.icon(
    onPressed: ocupado ? null : executar,
    icon: ocupado
        ? const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              semanticsLabel: 'Processando',
            ),
          )
        : Icon(icone),
    label: Text(texto, textAlign: TextAlign.center),
  );
}

class Destaque extends StatelessWidget {
  const Destaque(this.legenda, this.valor, this.icone, {super.key, this.extra});
  final String legenda, valor;
  final IconData icone;
  final Widget? extra;
  @override
  Widget build(BuildContext context) => Painel(
    destaque: true,
    child: Row(
      children: [
        CircleAvatar(
          backgroundColor: lima,
          foregroundColor: floresta,
          radius: 25,
          child: Icon(icone, size: 28),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                legenda,
                style: const TextStyle(
                  color: lima,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                valor,
                style: const TextStyle(
                  fontSize: 24,
                  height: 1.15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              ?extra,
            ],
          ),
        ),
      ],
    ),
  );
}
