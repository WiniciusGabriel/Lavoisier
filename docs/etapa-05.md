# Etapa 5 — Cliente Flutter com Dio e servidor Express

## Servidor no fluxo principal

Na versão atual, **Onde comprar?** usa o Express conectado pelo USB mesmo durante uma sessão Firebase. O servidor consulta preços, filtra produtos e alimenta o [painel](../backend/painel.html). Siga o [roteiro com o notebook](apresentacao.md) para executar esse fluxo. O [contrato de ofertas](etapa-06.md) é independente do histórico.

## Histórico REST opcional

Em [HistoricoExpress](../lib/lavoisier/historico.dart), o cliente Dio usa `requestUri` para os quatro métodos da API. O cliente limita a conexão e o recebimento a dez segundos cada e verifica o status antes de interpretar a lista JSON. Os [testes do cliente](../test/historico_test.dart) usam interceptadores do Dio para simular respostas. O [teste de integração](../tool/express_test.dart) usa o servidor real em uma porta temporária.

## Executar

Use Node.js 22 ou superior e as dependências Flutter do projeto. Em um terminal na raiz, execute:

```sh
cd backend
npm ci
npm start
```

Em outro terminal na raiz:

```sh
flutter pub get
flutter run -d chrome --dart-define=EXPRESS=true
```

No Android conectado por USB ou emulador, execute `adb reverse tcp:3000 tcp:3000` e `flutter run -d ID_DO_APARELHO --dart-define=EXPRESS=true`. A exceção HTTP do Android é exclusiva de debug e limitada a localhost e 127.0.0.1.

Saia de qualquer conta aberta e escolha **Testar servidor Express**. A opção substitui o botão de uso local apenas nessa execução de depuração. O login com conta continua usando o Firebase. O Express é uma demonstração local de usuário único, sem autenticação. Use apenas dados fictícios.

## Fluxo completo

1. Busque Patinho com 150 g. Confira a alternativa e confirme em **Trocar**.
2. Abra **Histórico** e atualize. Confira os nomes, porções e a economia. Crie uma segunda troca para comparar.
3. Toque no lápis da primeira troca. Informe 200 g e confirme o recálculo. O ID e a data permanecem iguais.
4. Reinicie o servidor e atualize o histórico. Os dois registros devem voltar.
5. Exclua um deles, confirme e atualize. O outro deve permanecer.
6. Pare o servidor e solicite uma atualização. Confira a mensagem de erro. Reinicie o servidor e toque em **Tentar novamente**.

## Contrato de comunicação

Base local `http://127.0.0.1:3000/api/historico`. O [cliente](../lib/lavoisier/historico.dart) e o [servidor](../backend/server.js) usam listas de objetos JSON em todas as respostas de sucesso. O cliente calcula a equivalência, valida o peso e compara custos. O servidor valida a estrutura, os limites numéricos e os nomes, atribui ID e data e persiste a lista em `backend/historico.local.json`, fora do Git.

| Operação | Caminho | Sucesso |
| --- | --- | --- |
| GET | base | 200 |
| POST | base | 201 |
| PUT | base/:id | 200 |
| DELETE | base/:id | 200 |

Exemplo de corpo para criação e edição:

```json
{"original":"Patinho (Carne Magra)","alternativa":"Lombo Suíno","gramasOriginais":150,"gramasAlternativa":158.6,"economiaEmCentavos":278}
```

Cada registro retornado inclui também `id` e `criadaEm`. Dados inválidos geram 400 e IDs ausentes geram 404. O app exibe progresso e só confirma após o status esperado e a interpretação da resposta. Se a conexão falhar após o envio, atualize a lista antes de repetir. Não há troca automática para o armazenamento local.

## Testes

Na raiz, use `node --test backend/server.test.js backend/ofertas.test.js` para testar persistência, filtros e cache. Execute `flutter test tool/express_test.dart` para exercitar o cliente Dio contra um Express temporário, com o PreçoMelhor simulado. A [tag original](https://github.com/WiniciusGabriel/Lavoisier/tree/etapa-05) preserva o protótipo anterior.
