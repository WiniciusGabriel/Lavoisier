# Lavoisier

Aplicativo Flutter para encontrar substituições alimentares mais econômicas
a partir da porção prescrita e de critérios nutricionais.

[Como executar](#como-executar) · [Demonstração](#roteiro-rápido-para-demonstração) · [Interface](docs/etapa-02.md) · [Acessibilidade](docs/etapa-03.md) · [Evidências](docs/evidencias.md)

[Apresentação de cinco minutos](docs/apresentacao.md) · [Arquitetura](docs/arquitetura.md) · [API de preços](docs/etapa-06.md)

## Problema e objetivo

Pacientes em acompanhamento nutricional nem sempre encontram os alimentos
prescritos ou conseguem comprá-los pelo preço previsto. Trocar um alimento
sem considerar a porção pode alterar as calorias e os macronutrientes do plano.

O Lavoisier ajuda a comparar opções da mesma categoria. O paciente informa o
alimento e a quantidade em gramas. O app calcula porções alternativas,
filtra as opções pelas faixas nutricionais do protótipo e mostra quais
trocas reduzem o custo estimado.

## Fluxo de substituição

| Busca por porção | Comparação e seleção | Histórico de trocas |
| --- | --- | --- |
| ![Busca de Patinho](docs/ui-inicio.png) | ![Alternativa com economia de R$ 2,78](docs/ui-comparacao.png) | ![Troca registrada](docs/ui-historico.png) |

Capturas anteriores à expansão do catálogo e ao mapa, com sessão e banco simulados. Veja as [evidências e instruções de teste](docs/evidencias.md).

## Funcionalidades

- **Cadastro e login** com e-mail e senha pelo Firebase Authentication. Toque no campo de e-mail para usar o último endereço autenticado neste dispositivo. O botão × remove a sugestão local.
- **Busca de substituições** por alimento e quantidade prescrita, com
  comparação de calorias, proteínas, carboidratos e gorduras.
- **Comparação de custos** entre a porção original e a porção alternativa.
- **Economia diária** recalculada a partir das trocas registradas no dia.
- **Histórico por conta** com consulta, edição de porções, exclusão e compartilhamento das trocas.

O catálogo usa valores nutricionais de referência e preços estimados por
100 g. As faixas de comparação do protótipo são de ±10% para calorias
e ±15% para cada macronutriente.

## Onde comprar em Goiânia

Selecione **Frango sem Pele Assado** entre as alternativas para 150 g de Patinho e toque em **Onde comprar?**. A tela mostra três lojas em Campinas e arredores, produtos relacionados, preços com data e rotas. A comparação por kg depende da massa identificada. Os preços de loja não alteram a economia estimada da porção preparada.

No Android de teste, o app detecta o Express pelo USB. Sem o notebook, um aparelho configurado pode consultar o PreçoMelhor diretamente. O cache preserva as datas dos preços sem exibir aviso adicional. Veja o [guia de configuração e demonstração](docs/apresentacao.md).

## Explorar o catálogo

O app inclui **167 alimentos em oito grupos**. No início, informe o peso e toque em **Explorar catálogo**. Sem peso, a consulta usa 100 g. O filtro inicial mostra apenas alimentos com pelo menos uma alternativa mais barata. Desative-o para consultar a lista completa. Toque em um alimento para preencher a busca e ajuste a quantidade antes de comparar.

Para 100 g, 86 alimentos de origem têm pelo menos uma opção e o cálculo encontra 276 pares de substituição. A quantidade muda com a porção e o arredondamento do custo em centavos. Exemplos para testar são Salmão, Lentilha Cozida, Banana Prata e Pão de Milho.

Os novos registros vêm da TACO, 4ª edição (NEPA/Unicamp), em [formato JSON](https://brolesi.github.io/taco/). O campo `taco` em [app_data.dart](lib/app_data.dart) identifica a linha de origem. Os valores se referem a 100 g, com energia arredondada para kcal inteiras e macronutrientes para décimos de grama. Os preços são estimativas ilustrativas do app. A comparação não verifica alergias nem restrições individuais.

## Como executar

### Pré-requisitos

- Flutter SDK compatível com o `pubspec.yaml`.
- Google Chrome para executar a versão Web.
- Projeto Firebase configurado com Authentication por e-mail e senha e
  Realtime Database.

Abra um terminal na raiz do repositório e execute:

```sh
flutter pub get
flutter run -d chrome
```

Ao usar outro projeto Firebase, gere o `lib/firebase_options.dart` com
`flutterfire configure` e publique as regras de `database.rules.json` no
Realtime Database correspondente.

### Como escolher o histórico

| Modo | Como abrir | Armazenamento |
| --- | --- | --- |
| Conta | Entre com e-mail e senha | Firebase por UID. Para editar, publique a versão atual de [database.rules.json](database.rules.json) no projeto correspondente. |
| [Local](docs/etapa-04.md) | Escolha o ícone **Modo local** no topo do login sem entrar em uma conta | Preferências do perfil local, sem sincronização |
| [Express com Dio](docs/etapa-05.md) | Na raiz, execute `npm ci --prefix backend` e `node backend/server.js`. Em outro terminal rode `flutter run -d chrome --dart-define=EXPRESS=true` e escolha **Testar servidor Express** | Arquivo de demonstração no servidor local, somente em debug |

Os três históricos são independentes. No histórico, o lápis abre a edição da porção e mostra a nova equivalência antes da confirmação. A alteração preserva a data e o identificador.

### Roteiro rápido para demonstração

1. Crie uma conta no app e busque **Patinho** com **150 g**.
2. Toque no cartão **Lombo Suíno** entre as alternativas. Confira a seleção de 158,6 g no rodapé e toque em **Trocar**.
3. Confira o cartão **Economia de hoje** e recarregue a página para verificar
   se o valor foi mantido.
4. Abra o **Histórico**, exclua a troca e confira a atualização do total.
5. Para verificar a separação dos históricos, registre uma troca em uma
   conta e confira que ela só aparece ao entrar com essa conta.

## Segurança e qualidade — Etapa 8

O Firebase Authentication gerencia a sessão. As regras do Realtime
Database permitem que cada conta acesse somente o próprio histórico.
O aplicativo valida o endpoint HTTPS do banco antes de iniciar a conexão.

Na execução de referência, **26 testes passaram**, com **76,10% de
cobertura de linhas do cliente Flutter**. Os testes incluem validação
da URL do Firebase, cálculo nutricional, economia diária e fluxos de
interface com banco simulado.

Para reproduzir os resultados na raiz do projeto:

```sh
flutter analyze --no-fatal-infos
flutter test --coverage
dart tool/cobertura.dart
```

Para testar o servidor separadamente, instale as dependências com `npm ci --prefix backend`. Execute `node --test backend/server.test.js backend/ofertas.test.js` e `flutter test tool/express_test.dart`. O segundo teste usa Dio e um servidor Express temporário.

O [teste das regras com duas contas](docs/etapa-08.md#teste-das-regras) usa os emuladores locais do Firebase. O [roteiro Android](docs/etapa-03.md#roteiro-de-teste) serve para celular ou emulador.

O comando de cobertura lê `coverage/lcov.info` e verifica a meta de **70%**.
Consulte a [documentação da Etapa 8](docs/etapa-08.md) para ver os
cenários, o escopo da cobertura e os resultados detalhados.

## Tecnologias e estrutura

| Tecnologia | Uso no projeto |
| --- | --- |
| Flutter e Dart | Interface e regras de substituição nutricional |
| Firebase Authentication | Cadastro, login e sessão |
| Firebase Realtime Database | Histórico individual de trocas |
| Dio e Express | Consulta de ofertas, painel local e CRUD de demonstração via REST |
| SharedPreferences | Histórico local, sugestão de e-mail e cache de consultas |
| Flutter Map e URL Launcher | Mapa OpenStreetMap e rotas externas |
| Provider e ChangeNotifier | Sincronização do histórico e do total na interface |
| `share_plus` | Compartilhamento do resumo do histórico |
| `flutter_test` e `flutter_lints` | Testes automatizados e análise estática |

```text
lib/
├── main.dart              Inicialização e navegação
├── app_data.dart          Catálogo de alimentos
├── economia_state.dart    Estado do histórico e da economia diária
├── widgets/              Tema, painéis e controles responsivos
├── lavoisier/             Configuração, cálculo nutricional e registros
└── screens/               Telas do aplicativo
test/                      Testes unitários e de widgets
tool/cobertura.dart         Verificação da meta de cobertura
docs/                      Proposta, arquitetura e documentação das etapas
backend/                   Express, painel e integração com o PreçoMelhor
database.rules.json        Regras do Firebase Realtime Database
```

## Evolução do projeto

As tags preservam as versões entregues. Os guias das etapas 2 a 5 também descrevem as melhorias posteriores.

| Etapa | Entrega |
| --- | --- |
| [01](docs/proposta.md) | Problema e proposta original |
| [02](docs/etapa-02.md) | Protótipo em Flutter |
| [03](docs/etapa-03.md) | Estrutura de telas e navegação |
| [04](docs/etapa-04.md) | Persistência local e edição de porções |
| [05](docs/etapa-05.md) | Integração com a API REST em Node.js |
| [06](docs/etapa-06.md) | Integrações com Firebase e PreçoMelhor |
| [07](docs/etapa-07.md) | Estado compartilhado e compartilhamento do histórico |
| [08](docs/etapa-08.md) | Segurança, testes automatizados e análise estática |

[Proposta do projeto](docs/proposta.md) ·
[Arquitetura](docs/arquitetura.md) ·
[Evidências](docs/evidencias.md)
