# Etapa 7 — Estado compartilhado e compartilhamento nativo

## Estado global

[EconomiaState](../lib/economia_state.dart) é um `ChangeNotifier` disponibilizado pelo `ChangeNotifierProvider` acima das telas da sessão. Ele mantém a lista de trocas, o estado de carregamento e gravação e eventuais erros. A tela de comparação registra a escolha, o histórico permite editar e excluir, e o início exibe a economia. Compartilhar a mesma fonte evita totais divergentes entre telas.

O total de hoje é calculado em centavos a partir dos registros do dia local. Ao reabrir o app, o estado é reconstruído com o histórico da fonte selecionada. O total também é recalculado ao mudar o dia e ao retomar o app. Uma edição mantém a data original. Corrigir uma troca de ontem não a transforma em economia de hoje.

| Modo | Comunicação e armazenamento |
| --- | --- |
| Conta | O SDK do Realtime Database observa o histórico do UID autenticado em tempo real. Sair encerra a sessão e descarta o estado da conta. |
| Neste dispositivo | O app carrega a lista das preferências locais sem enviá-la para uma conta. |
| Express em debug | [HistoricoExpress](../lib/lavoisier/historico.dart) usa Dio para consultar, criar, editar e remover registros pela API REST. |

## Recurso nativo e permissões

Em **Onde comprar?**, o Flutter Map usa mapas do OpenStreetMap e três marcadores fixos em Goiânia. O usuário pode selecionar um ponto ou consultar a lista de endereços. **Traçar rota no Google Maps** usa `url_launcher` para abrir o destino. O Lavoisier não solicita localização precisa. Se o mapa não carregar, a lista continua acessível.

Em **Histórico**, o botão **Compartilhar resumo** chama `SharePlus.instance.share`. O menu do sistema permite escolher o aplicativo de destino ou cancelar. O usuário pode levar as trocas à consulta com o nutricionista. O resumo contém **todas as trocas carregadas**, com alimentos, pesos e economia de cada item. O compartilhamento de texto não exige acesso à câmera, aos contatos ou aos arquivos. A comunicação com o banco remoto usa a permissão de internet declarada no Android.

## Estados e falhas

O botão fica indisponível durante carregamento, gravação ou compartilhamento, se a consulta falhar ou se a lista estiver vazia. Se o dispositivo não informar o resultado, o app avisa. Se a abertura do menu falhar, a tela permanece disponível e exibe uma mensagem. Cancelar não altera as trocas nem a economia.

## Roteiro de demonstração

Com Flutter e Android configurados, execute na raiz:

```sh
flutter pub get
flutter devices
flutter run -d ID_DO_APARELHO
```

Substitua `ID_DO_APARELHO` pelo identificador listado. Use uma conta de teste ou o ícone **Modo local** no topo do login. Para testar o Dio, siga a [etapa 5](etapa-05.md).

1. Anote o valor de **Economia de hoje**. Busque **Patinho** com **150 g** e confirme **158,6 g de Lombo Suíno**. O total deve aumentar em **R$ 2,78**.
2. Abra o histórico, toque em **Compartilhar resumo** e confira o menu do sistema. Cancele sem enviar. O total deve permanecer igual.
3. Toque no lápis, mude para **200 g** e confira **211,4 g** de Lombo Suíno e **R$ 3,71** de economia. Salve. A mesma troca passa a contribuir com R$ 3,71 no lugar dos R$ 2,78 anteriores.
4. No mesmo dia, feche e reabra o app no mesmo modo e perfil. Confira a troca editada. Exclua apenas esse registro e confirme o retorno ao total inicial.
5. Para verificar o estado sem alternativas, busque **Ovo Cozido com 100 g**. O catálogo atual não oferece troca que atenda a todos os critérios nessa porção. Para comparar várias opções, use **Salmão com 100 g**.

Os valores acima são verificados em [correcoes_test.dart](../test/correcoes_test.dart).

## Registro histórico

A [captura original no Moto E22](etapa-07-compartilhamento.jpeg) mostra o menu nativo da [versão da etapa 7](https://github.com/WiniciusGabriel/Lavoisier/tree/etapa-07). Os dados e o cálculo daquela versão eram diferentes. Consulte as [telas da versão revisada](evidencias.md) para reproduzir a demonstração atual.
