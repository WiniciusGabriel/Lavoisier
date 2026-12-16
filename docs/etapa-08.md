# Etapa 8 — Segurança, testes e qualidade de código

## Informações sensíveis, tokens e transporte

O cadastro trata nome, e-mail e senha. Nome e e-mail ficam na conta do
Firebase Authentication. O aplicativo entrega a senha ao SDK nas operações
de cadastro e login, sem gravá-la em armazenamento próprio nem registrá-la
em log. O SDK gerencia a sessão e a renovação dos tokens. O comando Sair
encerra a sessão do paciente.

Depois de uma autenticação bem-sucedida ou da restauração de uma sessão,
o app guarda o último e-mail em preferências locais para sugeri-lo no login.
O endereço fica visível a quem tocar no campo nesse perfil do dispositivo,
inclusive após sair. O botão **Esquecer e-mail neste dispositivo** remove
a sugestão sem alterar a conta. O app não salva a senha nessas preferências.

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

As preferências locais guardam trocas avulsas, sugestão de e-mail e cache de preços. Quem usa o mesmo perfil do aparelho pode ver esses dados. O Express opera em 127.0.0.1, sem autenticação. No Android, o HTTP local fica limitado à depuração. Use dados de teste e mantenha o painel restrito ao notebook. A consulta de ofertas envia o termo de compra sem enviar a conta Firebase.

O Express lê a chave do PreçoMelhor de `backend/.env`, ignorado pelo Git. No modo pessoal de depuração, a [configuração Android](../android/app/src/main/kotlin/com/example/lavoisier/MainActivity.kt) usa o Android Keystore para decifrar a credencial provisionada para o aparelho. A chave fica disponível em memória durante a consulta HTTPS. Use somente aparelhos confiáveis e evite compartilhar sessões de depuração.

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
| `test/correcoes_test.dart` | Equivalência em todo o catálogo, custos, caso Patinho, total diário, validação do peso e registros legados | 7 testes aprovados |
| `test/widget_test.dart` | Seleção por categoria, sugestão e remoção do e-mail, layouts de 320 a 1024 px, contraste, rótulos, tamanho de toque, persistência local, edição, cadastro, busca, gravação, exclusão e falha no histórico | 11 testes aprovados |
| `test/historico_test.dart` | Contrato HTTP com Dio, rejeição de falhas e de respostas inválidas | 2 testes aprovados |
| `test/ofertas_test.dart` | Cache sem rede, termos, conversão de peso, datas e menor preço por kg | 4 testes aprovados |

Os testes de widget usam sessão e banco simulados. Na revisão de 16/12/2026,
passaram **26 testes** e a cobertura atingiu **75,97% (936 de 1.232 linhas)** do cliente Flutter.
A tela de mercados ficou sem cobertura automatizada (0 de 121 linhas). O mapa e as rotas têm [roteiro manual](apresentacao.md).
A medição exclui `firebase_options.dart`, gerado pelo FlutterFire, e
`app_data.dart`, que contém dados constantes. O script falha abaixo de
70% e quando falta informação de cobertura para um arquivo executável do
cliente.

Passaram separadamente os três testes Node.js e a integração Dio–Express com preços simulados. Esses testes ficam fora da medição de cobertura acima.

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

## Teste das regras

Com Firebase CLI, Java 21 ou superior e Node.js 22 ou superior, execute na raiz:

```sh
firebase emulators:exec --config firebase.test.json --project demo-lavoisier --only auth,database "node --test tool/firebase.test.js"
```

O [teste](../tool/firebase.test.js) cria duas contas temporárias no emulador de autenticação e usa as regras do projeto no emulador de banco. Verifica criação, leitura, edição e exclusão pelo titular, rejeição de alterações da data, peso inválido e campo desconhecido. Também confere a recusa de acesso sem autenticação e a recusa de leitura, escrita e exclusão entre as contas nos dois sentidos. Nenhuma conta real é necessária.

Para verificar o app manualmente, entre em duas contas de teste em perfis separados do navegador. Registre Patinho com 150 g na conta A e 200 g na B. Selecione o cartão Lombo Suíno em ambas antes de confirmar. Confira os acréscimos de R$ 2,78 e R$ 3,71, respectivamente. Edite a troca de A, exclua-a e confira que a de B permaneceu intacta.
