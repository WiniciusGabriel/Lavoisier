# Evidências da revisão da interface

As telas abaixo foram renderizadas pelo Flutter em 390 × 844 pixels lógicos com sessão, banco e preferências simulados. As capturas antecedem a expansão do catálogo e a inclusão do mapa. Para reproduzir a versão atual, siga o [roteiro de apresentação](apresentacao.md).

| Acesso | Busca | Comparação | Histórico |
| --- | --- | --- | --- |
| ![Login com opção de revelar senha](ui-login.png) | ![Busca de Patinho com 150 g](ui-inicio.png) | ![Seleção de Lombo Suíno com 158,6 g](ui-comparacao.png) | ![Registro da troca e valor economizado](ui-historico.png) |

A porção original custa R$ 6,75. A alternativa custa R$ 3,97. O histórico mostra a diferença estimada de R$ 2,78.

### Edição da porção

Ao mudar o Patinho de 150 para 200 g, a alternativa passa para 211,4 g de Lombo Suíno e a economia estimada passa de R$ 2,78 para R$ 3,71.

![Edição com prévia do novo valor](ui-edicao.png)

## Como verificar

| Verificação | Resultado da revisão | Como reproduzir |
| --- | --- | --- |
| Flutter | 26 testes aprovados, 936 de 1.230 linhas (76,10%) | `flutter test --coverage` e `dart tool/cobertura.dart` |
| Acessibilidade | 54 verificações dentro de três testes de widgets | `flutter test test/widget_test.dart` |
| Dio e Express | Fluxo completo com servidor temporário e teste de persistência no servidor aprovados | [Etapa 5](etapa-05.md#testes) |
| Regras Firebase | Dois usuários emulados com isolamento e validação das alterações | [Etapa 8](etapa-08.md#teste-das-regras) |

### Consulta de preços em aparelho físico

Em 16/12/2026, uma consulta de frango iniciada no Moto E22 passou pelo Express do notebook e retornou HTTP 200, com três chamadas externas, três produtos e zero falhas. No teste direto do aparelho, foram recuperados três registros após reiniciar o aplicativo e simular indisponibilidade da consulta. Preços e quantidade de resultados podem variar.

### Conferência em celular ou emulador

1. Use o ícone **Modo local** no topo do login e anote o total inicial. Busque Patinho com 150 g, selecione o cartão Lombo Suíno e confirme.
2. Feche o app pelas configurações do Android usando **Forçar parada**. Mantenha os dados do aplicativo. Abra o Lavoisier novamente e selecione o mesmo modo local.
3. Confira se o registro reaparece, edite para 200 g e reabra outra vez. Deve haver apenas uma troca com economia de R$ 3,71.
4. Abra **Compartilhar resumo** e cancele. Exclua o registro de teste, reabra o app e confira o total inicial.
5. Com o TalkBack, percorra os campos e ações por gestos. Verifique a leitura do alimento, da porção, da economia e da seleção antes de confirmar. Confira se os controles de editar e excluir identificam a troca correta.

### Referências

- [Testes de interface](../test/widget_test.dart) exercitam a navegação em 320 px com texto a 160% e em 1024 px com escala padrão, além de validação, gravação, exclusão e recuperação de erro.
- [Roteiro de acessibilidade](etapa-03.md#roteiro-de-teste) para conferência manual do foco, do teclado e do leitor de tela em aparelho físico.
- [Compartilhamento no Android](etapa-07-compartilhamento.jpeg) registrado na entrega da etapa 7.
- [Resultados e comandos](etapa-08.md) para reproduzir os testes e a cobertura.
