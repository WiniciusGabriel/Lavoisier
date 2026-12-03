# Lavoisier

Aplicativo Flutter para encontrar substituições alimentares mais econômicas
a partir da porção prescrita e de critérios nutricionais.

## Problema e objetivo

Pacientes em acompanhamento nutricional nem sempre encontram os alimentos
prescritos ou conseguem comprá-los pelo preço previsto. Trocar um alimento
sem considerar a porção pode alterar as calorias e os macronutrientes do plano.

O Lavoisier ajuda a comparar opções da mesma categoria. O paciente informa o
alimento e a quantidade em gramas. O app calcula porções alternativas,
filtra as opções pelas faixas nutricionais do protótipo e mostra quais
trocas reduzem o custo estimado.

## Funcionalidades

- **Cadastro e login** com e-mail e senha pelo Firebase Authentication.
- **Busca de substituições** por alimento e quantidade prescrita, com
  comparação de calorias, proteínas, carboidratos e gorduras.
- **Comparação de custos** entre a porção original e a porção alternativa.
- **Economia diária** recalculada a partir das trocas registradas no dia.
- **Histórico por conta** com consulta, exclusão e compartilhamento das trocas.

O catálogo usa valores nutricionais de referência e preços estimados por
100 g. As faixas de comparação do protótipo são de ±10% para calorias
e ±15% para cada macronutriente.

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

### Roteiro rápido para demonstração

1. Crie uma conta no app e busque **Patinho** com **150 g**.
2. Compare a opção **Lombo Suíno** com a porção original e confirme a troca.
3. Confira o cartão **Economia de hoje** e recarregue a página para verificar
   se o valor foi mantido.
4. Abra o **Histórico**, exclua a troca e confira a atualização do total.
5. Para verificar a separação dos históricos, registre uma troca em uma
   conta e confira que ela só aparece ao entrar com essa conta.

## Segurança e qualidade — Etapa 8

O Firebase Authentication gerencia a sessão. As regras do Realtime
Database permitem que cada conta acesse somente o próprio histórico.
O aplicativo valida o endpoint HTTPS do banco antes de iniciar a conexão.

Na execução de referência, **11 testes passaram**, com **82,89% de
cobertura de linhas do cliente Flutter**. Os testes incluem validação
da URL do Firebase, cálculo nutricional, economia diária e fluxos de
interface com banco simulado.

Para reproduzir os resultados na raiz do projeto:

```sh
flutter analyze --no-fatal-infos
flutter test --coverage
dart tool/cobertura.dart
```

O último comando lê `coverage/lcov.info` e verifica a meta de **70%**.
Consulte a [documentação da Etapa 8](docs/etapa-08.md) para ver os
cenários, o escopo da cobertura e os resultados detalhados.

## Tecnologias e estrutura

| Tecnologia | Uso no projeto |
| --- | --- |
| Flutter e Dart | Interface e regras de substituição nutricional |
| Firebase Authentication | Cadastro, login e sessão |
| Firebase Realtime Database | Histórico individual de trocas |
| Provider e ChangeNotifier | Sincronização do histórico e do total na interface |
| `share_plus` | Compartilhamento do resumo do histórico |
| `flutter_test` e `flutter_lints` | Testes automatizados e análise estática |

```text
lib/
├── main.dart              Inicialização e navegação
├── app_data.dart          Catálogo de alimentos
├── economia_state.dart    Estado do histórico e da economia diária
├── lavoisier/             Configuração, cálculo nutricional e registros
└── screens/               Telas do aplicativo
test/                      Testes unitários e de widgets
tool/cobertura.dart         Verificação da meta de cobertura
docs/                      Proposta, arquitetura e documentação das etapas
backend/                   API Node.js da demonstração da Etapa 5
database.rules.json        Regras do Firebase Realtime Database
```

## Evolução do projeto

| Etapa | Entrega |
| --- | --- |
| [02](docs/etapa-02.md) | Protótipo em Flutter |
| [03](docs/etapa-03.md) | Estrutura de telas e navegação |
| [04](docs/etapa-04.md) | Persistência local dos dados do protótipo |
| [05](docs/etapa-05.md) | Integração com a API REST em Node.js |
| [06](docs/etapa-06.md) | Integração com o Firebase Realtime Database |
| [07](docs/etapa-07.md) | Estado compartilhado e compartilhamento do histórico |
| [08](docs/etapa-08.md) | Segurança, testes automatizados e análise estática |

[Proposta do projeto](docs/proposta.md) ·
[Arquitetura](docs/arquitetura.md) ·
[Evidências](docs/evidencias.md)