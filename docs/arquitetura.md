# Arquitetura do Lavoisier

## Fluxo de uma troca

1. [Inicialização](../lib/main.dart) valida a URL HTTPS e observa a sessão do Firebase Authentication. Cada conta recebe um `EconomiaState` ligado a `pacientes/<uid>/historico`.
2. A [tela inicial](../lib/screens/home_patient_screen.dart) normaliza a busca e valida o peso. O [catálogo](../lib/app_data.dart) contém os valores de referência por 100 g.
3. O [cálculo nutricional](../lib/lavoisier/nutricao.dart) encontra porções da mesma categoria dentro das tolerâncias de energia e de cada macronutriente. Descarta alternativas sem economia e ordena as demais pelo valor economizado.
4. A [comparação](../lib/screens/substitution_screen.dart) permite selecionar uma alternativa. Só a confirmação solicita a gravação da troca com data do servidor.
5. O [estado compartilhado](../lib/economia_state.dart) escuta o banco, ordena registros e recalcula o total diário em centavos. Início e histórico observam esse mesmo estado. A exclusão exige confirmação.
6. O [histórico](../lib/screens/history_screen.dart) envia o resumo ao menu de compartilhamento do dispositivo somente por ação da pessoa usuária.

## Interface e dados

Os [componentes compartilhados](../lib/widgets/interface.dart) definem o tema, a distribuição responsiva e os botões. Os cálculos ficam separados dos widgets. As [regras do banco](../database.rules.json) restringem os registros por UID e precisam ser publicadas no projeto Firebase utilizado.

## Comunicação REST

```mermaid
flowchart LR
  A[Flutter] -->|Sessão| B[Firebase Authentication]
  A -->|Histórico por UID| C[Realtime Database]
  A -->|Dio via USB| D[Express no notebook]
  D -->|HTTPS| E[PreçoMelhor]
  A -->|Modo pessoal via HTTPS| E
  D --> F[Painel local]
  A --> G[Preferências locais]
```

O [cliente de preços](../lib/lavoisier/ofertas.dart) consulta o status do Express antes de decidir onde buscar os produtos. O servidor prioriza seu cache por loja e termo. Sem o servidor, o Android de teste configurado pode usar a API diretamente. A [tela de mercados](../lib/screens/mercados_screen.dart) informa a origem dos preços. A confirmação da troca continua usando os custos estimados do catálogo. Veja o [roteiro completo](apresentacao.md).

No modo de demonstração, o Dio envia as requisições GET, POST, PUT e DELETE ao Express. Após validar o status e interpretar o JSON, o cliente publica a lista atualizada para o mesmo estado usado pelas telas. O fluxo autenticado utiliza os SDKs do Firebase. Veja os [contratos da API REST](etapa-05.md) e as [operações por conta](etapa-06.md).

## Evolução do escopo

A proposta inicial previa prescrição pelo nutricionista e um servidor próprio. Na versão atual, o paciente informa a porção já prescrita. A comparação reúne o detalhe da porção e a substituição. O Firebase armazena o histórico por conta. A versão revisada oferece três implementações de [Historico](../lib/lavoisier/historico.dart). A sessão autenticada usa Firebase. Sem conta, é possível escolher o armazenamento local em preferências ou, na demonstração de debug, o servidor Express. Cada fluxo tem seu próprio estado, sem migração automática de registros.

Ao editar no histórico, a tela recalcula a alternativa com a mesma função da busca. O estado grava os novos pesos e a economia no mesmo ID, preserva a data e recalcula o total do dia. Para o modo com conta, as novas regras do Realtime Database precisam estar publicadas.
