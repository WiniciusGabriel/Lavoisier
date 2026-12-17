# Etapa 4 — Histórico persistente neste dispositivo

Na tela de acesso escolha o ícone **Modo local** no topo do login e confirme. Se houver uma conta aberta, saia primeiro. O modo sem conta mantém uma lista própria por instalação ou perfil do navegador. Não há cópia para o Firebase nem importação dos dados de contas.

## Outras preferências do dispositivo

O [último e-mail autenticado](../lib/lavoisier/email_local.dart) pode ser removido no login. As consultas de preços ficam em JSON por termo, sob `precos.goiania.v1.<termo>`, com data da consulta e dos produtos. Esses dados são compartilhados pelos usuários do aparelho. No modo pessoal, uma consulta completa pode ser reutilizada por 12 horas. Em caso de falha, uma resposta anterior pode reaparecer mesmo depois desse prazo. Confira a data de cada preço.

## Mecanismo e estrutura

[HistoricoLocal](../lib/lavoisier/historico.dart) usa `shared_preferences` porque o protótipo guarda uma lista pequena, lida por inteiro. A chave `lavoisier.historico.local.v1` contém JSON com um ID por troca, nomes dos dois alimentos, porções em gramas, economia em centavos e instante da criação em milissegundos. O banco local não armazena senha, token ou identificação da conta. Quem usa o mesmo perfil do dispositivo pode consultar os registros. Limpar os dados do app ou site apaga essa lista.

## Operações

- **Criar e armazenar** — a comparação calcula as alternativas. Ao tocar em **Trocar**, o aplicativo atribui ID e data, grava o JSON e atualiza a tela após a confirmação da escrita.
- **Recuperar** — ao entrar novamente no modo local, a lista é lida do armazenamento. O início mostra o total do dia. O histórico mostra as trocas por data.
- **Atualizar** — no histórico, toque no lápis, altere a porção original e confira os novos valores antes de salvar. A aplicação recalcula o peso equivalente e a economia, mantém o ID e a data e substitui o item. Quantidades inválidas ou trocas que deixam de atender aos critérios impedem a gravação.
- **Remover** — a lixeira solicita confirmação e remove somente o ID escolhido.

## Teste de encerramento e reabertura

1. Na raiz execute `flutter pub get` e `flutter run -d chrome --web-port=7357`. Use sempre o mesmo perfil persistente e endereço. No Android, reabra o app instalado sem desinstalar ou limpar dados.
2. Entre no modo local, busque Patinho com 150 g, confirme a troca e consulte o histórico.
3. Encerre e reabra o app. Volte ao modo local e confira o registro e o total.
4. Edite a porção para 200 g, salve, reabra e confira que existe um único registro atualizado.
5. Exclua a troca e repita a abertura. O item removido deve continuar ausente.

O teste em [widget_test.dart](../test/widget_test.dart) reconstrói o aplicativo com preferências simuladas entre as operações. A [tag original](https://github.com/WiniciusGabriel/Lavoisier/tree/etapa-04) documenta a implementação anterior com listas de texto.
