# Etapa 2 — Interface do Lavoisier

O paciente informa a porção prescrita e compara alternativas mais baratas que respeitam as faixas de calorias e macronutrientes. O catálogo e os preços são de referência.

## Telas e entradas

| Tela | O que a pessoa pode fazer |
| --- | --- |
| Acesso | Digitar o e-mail ou selecionar o último endereço usado neste dispositivo, esquecer a sugestão, revelar a senha ou abrir o cadastro |
| Cadastro | Preencher nome, e-mail e senha e confirmar a conta |
| Início | Consultar a economia do dia, digitar um alimento ou tocar numa sugestão e informar gramas |
| Catálogo | Escolher um dos oito grupos, filtrar alimentos com trocas mais baratas para a porção e selecionar o item da busca |
| Substituições | Conferir a porção original, comparar custos e nutrientes, selecionar uma alternativa e registrar a troca |
| Histórico | Consultar as trocas da conta, compartilhar um resumo, atualizar a lista ou excluir um registro |

## Componentes e adaptação

O [tema e os componentes compartilhados](../lib/widgets/interface.dart) concentram cores, formas, espaçamentos e padrões de interação. `Destaque` apresenta o objetivo da tela ou o total diário. `Painel` agrupa dados relacionados. `Titulo` marca cabeçalhos para a leitura assistida. `Acao` combina ícone, texto e progresso. A comparação usa o mesmo componente de porção para os dois alimentos.

`Pagina` usa a largura disponível e a escala de texto. A partir de 760 pixels lógicos, com texto de 16 px escalado até 22 px, o resumo e o conteúdo ficam lado a lado. Em telas menores ou com fonte maior, ficam empilhados. A largura máxima evita campos muito longos. Ações ficam na base da tela e entram na rolagem quando o espaço vertical é curto ou o texto está muito ampliado. As sugestões se distribuem em linhas com `Wrap`. O histórico usa uma lista de construção sob demanda.

## Execução e verificação

Siga a [configuração do Firebase e do Flutter](../README.md#como-executar). Execute `flutter run -d chrome` e compare as larguras de 320 e 1024 px. Teste também a abertura do teclado e a ampliação da fonte. O [roteiro de navegação](etapa-03.md) descreve as ações esperadas.

## Versão original

A [tag etapa-02](https://github.com/WiniciusGabriel/Lavoisier/tree/etapa-02) preserva o protótipo com login, início, detalhe da refeição, substituição e histórico. Na versão atual, os detalhes da porção e as alternativas ficam juntos para facilitar a comparação. O cadastro tem tela própria.
