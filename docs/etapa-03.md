# Etapa 3 — Navegação, ergonomia e acessibilidade

## Caminho da pessoa usuária

1. Sem sessão, o app abre o login. A rota `/cadastro` abre o formulário de criação de conta. O botão inferior permite retornar ao login.
2. Com sessão, o início mostra a economia diária e a busca. Use o menu inferior para acessar o histórico ou sair.
3. Ao buscar, um termo com várias correspondências abre uma lista na base da tela. Com uma única correspondência, o app abre diretamente a comparação.
4. A comparação mostra a porção prescrita e as alternativas por economia decrescente. A primeira começa selecionada. Toque em outro cartão para alterar a seleção antes de tocar em **Trocar**. Voltar preserva a busca.
5. Após salvar, o app volta ao início. Em **Histórico** (`/history`), é possível compartilhar, atualizar, excluir com confirmação ou retornar ao início.

## Ergonomia e feedback

Os comandos de uso frequente ficam próximos à borda inferior para reduzir o alcance do polegar. O botão principal tem altura mínima de 54 pixels lógicos. A lista de opções usa toda a área do cartão para seleção. Ícone, contorno e cor distinguem a escolha ativa. Campos inválidos recebem mensagens específicas. Uma gravação em andamento bloqueia novas confirmações. O histórico diferencia carregamento, erro com nova tentativa, lista vazia e registros disponíveis.

## Acessibilidade

Os títulos usam cabeçalhos semânticos. A seleção informa o estado selecionado e a economia do dia usa uma região dinâmica. Os controles de ícone recebem descrições, incluindo exibir ou ocultar senha, voltar, atualizar e excluir. A cor é acompanhada por texto ou ícone. A tela pode ser percorrida com rolagem e texto ampliado.

## Roteiro de teste

Após a [configuração](../README.md#como-executar), execute `flutter run -d chrome` ou `flutter run -d ID_DO_APARELHO`.

- Tente entrar sem preencher o formulário. Confira os erros e o botão de visibilidade da senha.
- Entre em uma conta de teste. Escolha Patinho, digite 150 g e compare com Lombo Suíno. Volte sem salvar e confirme que os campos permanecem preenchidos.
- Repita e confirme a troca. Verifique o aviso, o total diário e o histórico. Cancele a exclusão antes de repetir e confirmar.
- Em aparelho físico, ative TalkBack ou VoiceOver. Percorra os campos, as opções e as ações inferiores. Confira o anúncio da seleção e a ordem do foco. Repita com fonte ampliada, teclado aberto e orientação horizontal.
- Execute `flutter test test/widget_test.dart` para conferir o fluxo com banco simulado.

Os testes de acessibilidade aplicam três verificações do Flutter a seis telas ou estados (acesso, cadastro, início, comparação, histórico e edição). Cobrem 390 × 844, 740 × 320 em paisagem e 320 × 568 com texto a 200%, totalizando 54 verificações. O teste confere contraste mínimo, identificação dos controles e área mínima de toque no Android. A leitura falada e o conforto ao segurar o celular exigem verificação no dispositivo.

A [tag etapa-03](https://github.com/WiniciusGabriel/Lavoisier/tree/etapa-03) mantém as rotas originais do protótipo. Este roteiro descreve a versão revisada.
