# Etapa 7 — Gerenciamento de estado global e recursos do dispositivo

## Estado compartilhado

O Lavoisier usa `Provider` com `ChangeNotifier` para compartilhar o total
economizado nas substituições de alimentos confirmadas durante a execução
do aplicativo. A classe `EconomiaState`, em `lib/economia_state.dart`,
armazena esse valor em centavos. O `ChangeNotifierProvider` é configurado
no `main.dart`, acima do `MaterialApp`.

O total é global porque duas telas usam o mesmo valor. A tela de substituição
lê `EconomiaState` com `context.read` e registra a economia depois que o
Firebase confirma a gravação. A tela inicial observa o estado com
`context.watch` e atualiza o quadro **Economia Total Gerada Hoje** quando
`notifyListeners()` é chamado.

O total fica em memória e volta a zero quando o aplicativo é reiniciado.
Os registros de substituição ficam no Firebase Realtime Database. O app
usa Dio para gravar, consultar e excluir esses registros pela API REST.

## Recurso nativo e justificativa

O recurso escolhido foi o menu nativo de compartilhamento do Android,
integrado com o pacote `share_plus`. Ele permite que o usuário copie ou
envie um resumo das substituições e da economia registrada em cada troca
por um aplicativo de sua escolha.

## Permissões

O compartilhamento de texto pelo menu nativo do Android dispensa
permissões adicionais em tempo de execução. A consulta ao Firebase
depende de conexão com a internet.

## Fluxo de utilização

1. O usuário confirma uma troca na tela de substituição.
2. O app grava a troca no Firebase via Dio e adiciona a economia ao estado
   compartilhado após a confirmação do servidor.
3. No Início, o quadro de economia mostra o total atualizado.
4. No Histórico, o usuário toca no ícone **Compartilhar resumo**.
5. O app monta um texto com as trocas carregadas e abre o menu nativo do
   Android. O usuário pode copiar o texto, escolher um destino ou fechar
   o menu.

## Tratamento de falhas

O botão de compartilhamento fica desabilitado enquanto o Histórico está
carregando, durante uma exclusão ou outro compartilhamento, quando há erro
na consulta ou quando não há mensagens para compartilhar.

Se ocorrer uma falha ao abrir o menu, o app exibe um aviso e mantém o
Histórico acessível. Se o sistema não informar o resultado do
compartilhamento, o app mostra um aviso específico. Fechar o menu mantém
o usuário no Histórico. Se o Firebase rejeitar a gravação de uma troca ou
a requisição falhar, o app informa a falha e mantém o total anterior.

## Execução e teste no Android

Com o Flutter e o SDK do Android configurados, conecte um aparelho com
depuração USB habilitada. Na raiz do projeto, execute:

```text
flutter pub get
flutter devices
flutter run -d ID_DO_APARELHO
```


Substitua `ID_DO_APARELHO` pelo identificador exibido em `flutter devices`.

1. Entre no app e anote o valor exibido no quadro de economia do Início.
2. Pesquise **Salmão** e toque em **Trocar** na opção **Tilápia**.
3. Volte ao Início e verifique o acréscimo de **R$ 8,00**.
4. Abra o **Histórico** e confirme que a troca aparece na lista.
5. Toque em **Compartilhar resumo**. No menu do Android, escolha
   **Copiar** e cole o texto em um aplicativo de notas para conferir
   se ele contém a troca e a economia.
6. Volte ao Início e verifique se o total permaneceu igual após compartilhar. 

O fluxo foi testado em um Moto E22 com Android 12. A troca apareceu no
Histórico, o menu nativo abriu com o resumo e o quadro do Início mostrou
R$ 8,00 após uma troca iniciada com o total zerado.

## Evidência do teste no Android

A captura mostra a troca de Salmão por Tilápia no Histórico e o menu nativo de compartilhamento aberto no Moto E22.

![Menu nativo de compartilhamento do Lavoisier no Android](./etapa-07-compartilhamento.jpeg)