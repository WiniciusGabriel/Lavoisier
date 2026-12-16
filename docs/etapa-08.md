# Etapa 8 — Segurança, testes e qualidade de código

## Informações sensíveis, tokens e transporte

O cadastro trata nome, e-mail e senha. Nome e e-mail ficam na conta do
Firebase Authentication. O aplicativo entrega a senha ao SDK nas operações
de cadastro e login, sem gravá-la em armazenamento próprio nem registrá-la
em log. O SDK gerencia a sessão e a renovação dos tokens. O comando Sair
encerra a sessão do paciente.

O histórico contém alimentos, porções, data e economia. As regras em
`database.rules.json` autorizam leitura, criação, edição e exclusão no caminho
`/pacientes/<uid>/historico` apenas quando o UID autenticado corresponde ao
paciente do caminho. As regras também validam a estrutura dos registros e
a data do servidor. A edição preserva a data da criação.

A configuração aceita somente URLs HTTPS do Realtime Database. Ela rejeita
outros domínios e URLs com credenciais, parâmetros ou fragmentos. O endereço
vem de `firebase_options.dart` ou de `FIREBASE_DATABASE_URL`. A configuração
do cliente identifica o app. O acesso aos dados é controlado pela
autenticação e pelas regras do banco. Chaves privadas de serviço e tokens
administrativos ficam fora do repositório.

No modo local, as preferências guardam apenas trocas, sem credenciais. A lista fica disponível a quem usa o perfil local. A demonstração Express opera apenas em debug por HTTP em 127.0.0.1, com dados fictícios e sem autenticação. Não envia dados da conta ao servidor de demonstração.

## Organização do código

- `lib/main.dart` inicializa os SDKs e seleciona o fluxo conforme a sessão.
- `lib/lavoisier/configuracao_firebase.dart` valida a URL do banco.
- `lib/lavoisier/nutricao.dart` calcula porções equivalentes e compara custos.
- `lib/lavoisier/troca.dart` interpreta registros e calcula o total do dia.
- `lib/economia_state.dart` sincroniza o histórico e atualiza o estado da interface.
- `lib/screens/` contém os formulários, a busca, a comparação e o histórico.

## Testes automatizados e resultados

| Arquivo | Cenários | Resultado |
| --- | --- | --- |
| `test/configuracao_firebase_test.dart` | Endpoints HTTPS válidos e rejeição de URLs inseguras ou incompatíveis | 2 testes aprovados |
| `test/correcoes_test.dart` | Equivalência nutricional, custos, caso Patinho, total diário, validação do peso e registros legados | 6 testes aprovados |
| `test/widget_test.dart` | Layouts de 320 e 1024 px, persistência local, edição, validação de cadastro, busca, gravação, exclusão e recuperação de falha no histórico | 6 testes aprovados |
| `test/historico_test.dart` | Contrato HTTP, rejeição de falhas e de respostas inválidas | 2 testes aprovados |

Os testes de widget usam sessão e banco simulados. Na revisão da interface,
passaram **16 testes** e a cobertura atingiu **87,25% (746 de 855 linhas)** do cliente Flutter.
A medição exclui `firebase_options.dart`, gerado pelo FlutterFire, e
`app_data.dart`, que contém dados constantes. O script falha abaixo de
70% e quando falta informação de cobertura para um arquivo executável do
cliente.

Nos testes separados do Express, passaram o teste de reinício do servidor e o de integração do cliente Dart pela rede local. Esses dois testes ficam fora da medição de cobertura acima.

No teste manual anterior no Chrome, foram confirmados cadastro, busca por porção,
persistência após recarregar, atualização após exclusão e separação do
histórico entre duas contas.

## Análise estática

O projeto usa `flutter_lints` em `analysis_options.yaml`. A regra
`avoid_print` está explícita. Na revisão da interface, o analisador concluiu a execução sem apontamentos.

## Como executar

Na raiz do projeto:

```sh
flutter pub get
flutter analyze --no-fatal-infos
flutter test --coverage
dart tool/cobertura.dart
```

O arquivo `coverage/lcov.info` contém o detalhamento da cobertura.

Para o teste manual, mantenha a autenticação por e-mail e senha ativada e
as regras de `database.rules.json` publicadas. Rode `flutter run -d chrome`.
Use Patinho com 150 g na conta A e Tilápia com 120 g na conta B. Confira a
separação dos históricos e o total diário após excluir uma troca.
