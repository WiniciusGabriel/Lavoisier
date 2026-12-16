# Etapa 6 — Integração com PreçoMelhor e Firebase

## Consulta de preços

| GET no Express | Resultado |
| --- | --- |
| `/api/status` | Identifica o serviço local como `lavoisier-express`. |
| `/api/ofertas?q=frango` | Consulta até três produtos por loja. O parâmetro `atualizar=1` solicita renovação do cache. |
| `/api/painel` | Retorna as dez requisições mais recentes em memória para a página `/painel`. |

O [servidor](../backend/ofertas.js) usa HTTPS e o cabeçalho `X-API-Key` em `GET /api/v1/retailers/{id}/products` do [PreçoMelhor](https://www.precomelhor.com.br/desenvolvedores). Para frango, busca “peito de frango”. As lojas consultadas são Rede Store Campinas (20989), Fama Redestore (19663) e Hiper Moreira (819). O [modo pessoal](apresentacao.md) usa Dio diretamente no Android configurado.

Exemplo ilustrativo de resposta do Express, com valores em centavos:

```json
{"falhas":0,"origem":"Express → PreçoMelhor","ofertas":[
  {"loja":819,"nome":"Peito de frango 400g","centavos":2690,"porKg":6725,"data":"2026-12-03"}
]}
```

O servidor converte `min_price` em centavos e preserva a data de `last_updated`. O campo `porKg` fica nulo quando a massa é incerta. O destaque de menor preço exige pelo menos dois valores por kg. A busca é limitada e pode trazer marcas e preparos diferentes.

Durante a consulta a tela indica carregamento. HTTP 200 pode incluir resultados parciais ou uma lista vazia. A ausência de preço não comprova falta de estoque. Termos inválidos recebem 400 e falha em todas as lojas retorna 503. Se a consulta falhar, o app tenta recuperar uma resposta local e mantém a estimativa da porção.

## Histórico autenticado

O histórico por conta usa os SDKs Flutter de Firebase Authentication e Realtime Database. Os históricos [local](etapa-04.md) e [Express](etapa-05.md) são independentes. Para testar o Firebase, entre com uma conta.

## Configuração

1. Em um projeto Firebase, ative o provedor de e-mail e senha e crie o Realtime Database. Para outro projeto, execute `flutterfire configure` e confira a URL em `lib/firebase_options.dart`.
2. Publique [database.rules.json](../database.rules.json) no banco correspondente antes de testar. Não registre senhas, tokens ou arquivos de conta de serviço no Git.
3. Execute `flutter pub get` e `flutter run -d chrome` na raiz. No Android, obtenha o identificador em `flutter devices` e use `flutter run -d ID_DO_APARELHO`.

A base configurada é `https://lavoisier-94c3e-default-rtdb.firebaseio.com`. O [inicializador](../lib/main.dart) aceita a substituição por `--dart-define=FIREBASE_DATABASE_URL=URL_HTTPS_DO_BANCO` do mesmo projeto. A [validação](../lib/lavoisier/configuracao_firebase.dart) exige HTTPS e domínio compatível. A autenticação e a renovação da sessão ficam a cargo do SDK.

## Operações e formato

A coleção é `pacientes/<uid>/historico`. Cada filho tem um ID gerado por `push()`. O UID vem da sessão. As regras restringem o acesso à conta correspondente. O [cliente atual](../lib/lavoisier/historico.dart) utiliza as operações abaixo. As equivalências REST descrevem a finalidade de cada ação. O SDK gerencia o transporte e mantém a assinatura em tempo real.

| Ação | Caminho relativo à coleção | SDK | Equivalente REST |
| --- | --- | --- | --- |
| Consultar e acompanhar | coleção | `onValue` | GET inicial e atualizações contínuas |
| Criar | novo ID | `push().set(...)` | PUT no ID gerado |
| Editar | ID existente | `child(id).set(...)` | PUT |
| Excluir | ID existente | `child(id).remove()` | DELETE |

Exemplo de um registro recebido, sem dados de conta:

```json
{
  "original": "Patinho (Carne Magra)",
  "alternativa": "Lombo Suíno",
  "gramasOriginais": 150,
  "gramasAlternativa": 158.6,
  "economiaEmCentavos": 278,
  "criadaEm": 1797422400000
}
```

Na criação, o cliente envia `ServerValue.timestamp`. O servidor resolve a data em milissegundos. A edição preserva o ID e a data. A leitura percorre os filhos da coleção, converte cada valor em uma troca e ordena os registros do mais recente para o mais antigo.

## Estados e verificação

- **Carregamento** — a tela de histórico mostra progresso até a primeira resposta. Uma gravação pendente impede nova confirmação.
- **Sucesso** — busque 150 g de Patinho, confirme 158,6 g de Lombo Suíno e verifique o acréscimo de R$ 2,78. Reabra o app na mesma conta e edite para 200 g. A economia do registro passa a R$ 3,71.
- **Ausência de dados** — em uma conta nova ou após excluir a última troca, o histórico convida a iniciar a busca.
- **Erro** — se a leitura falhar, a interface oferece **Tentar novamente**. Uma falha de gravação gera um aviso. Verifique o histórico antes de repetir. Os testes de widgets simulam falha de consulta e recuperação.

Para verificar a separação entre contas, veja o [teste das regras](etapa-08.md#teste-das-regras). A [tag etapa-06](https://github.com/WiniciusGabriel/Lavoisier/tree/etapa-06) preserva a API REST anterior com GET e POST em `/historico.json` e DELETE em `/historico/<id>.json`. Esse caminho antigo fica bloqueado pelas regras atuais.
