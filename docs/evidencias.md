# Evidências da revisão da interface

As telas abaixo foram renderizadas pelo Flutter em 390 × 844 pixels lógicos com sessão, banco e preferências simulados. O catálogo e o cálculo são os mesmos usados pelo aplicativo.

| Acesso | Busca | Comparação | Histórico |
| --- | --- | --- | --- |
| ![Login com opção de revelar senha](ui-login.png) | ![Busca de Patinho com 150 g](ui-inicio.png) | ![Seleção de Lombo Suíno com 158,6 g](ui-comparacao.png) | ![Registro da troca e valor economizado](ui-historico.png) |

A porção original custa R$ 6,75. A alternativa custa R$ 3,97. O histórico mostra a diferença estimada de R$ 2,78.

### Edição da porção

Ao mudar o Patinho de 150 para 200 g, a alternativa passa para 211,4 g de Lombo Suíno e a economia estimada passa de R$ 2,78 para R$ 3,71.

![Edição com prévia do novo valor](ui-edicao.png)

## Como verificar

- [Testes de interface](../test/widget_test.dart) exercitam a navegação em 320 px com texto a 160% e em 1024 px com escala padrão, além de validação, gravação, exclusão e recuperação de erro.
- [Roteiro de acessibilidade](etapa-03.md#roteiro-de-teste) para conferência manual do foco, do teclado e do leitor de tela em aparelho físico.
- [Compartilhamento no Android](etapa-07-compartilhamento.jpeg) registrado na entrega da etapa 7.
- [Resultados e comandos](etapa-08.md) para reproduzir os testes e a cobertura.
