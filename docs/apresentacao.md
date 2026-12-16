# Demonstração de ponta a ponta

## Preparar o notebook

Use um APK de depuração comum, sem `EXPRESS=true`. O servidor roda no notebook. O Firebase mantém a sessão e o histórico na nuvem. Para reproduzir o teste, configure o [projeto Flutter](../README.md#como-executar), instale Node.js 24 e salve a chave do [PreçoMelhor](https://www.precomelhor.com.br/desenvolvedores) em `backend/.env`, na variável `PRECOMELHOR_API_KEY`. Esse arquivo é local e deve ficar fora do Git.

Na raiz, instale as dependências uma vez. Conecte um celular Android com depuração USB autorizada e execute no PowerShell:

```powershell
npm ci --prefix backend
./tool/conectar-ofertas.ps1
```

O script inicia o Express se necessário e encaminha a porta 3000. Repita a segunda linha após reconectar o cabo. Para um emulador, execute `node backend/server.js` se o Express estiver parado e use `adb -e reverse tcp:3000 tcp:3000` em outro terminal. Para instalar no dispositivo escolhido, consulte `flutter devices` e execute `flutter run -d ID_DO_APARELHO`.

Abra o [painel local](http://127.0.0.1:3000/painel) e a aba de dados do Realtime Database. Use uma conta de teste e evite exibir dados pessoais ou chaves.

## Roteiro de cinco minutos

| Tempo | O que mostrar |
| --- | --- |
| 0:00–0:40 | Explique a dificuldade de manter o plano alimentar dentro do orçamento. Entre com uma conta Firebase. |
| 0:40–1:40 | Explore o catálogo, busque Patinho com 150 g e selecione Frango sem Pele Assado. Explique os limites de 10% para energia e 15% para cada macronutriente. |
| 1:40–3:00 | Toque em **Onde comprar?** e confira a origem da resposta no celular e no painel. Mostre os produtos, a data, o mapa e o preço por kg. Se aparecer cache, use **Consultar novamente** uma vez. |
| 3:00–4:30 | Volte, toque em **Trocar** e mostre o novo registro no Firebase e no histórico. Edite a porção para 200 g e exclua somente o registro de teste. |
| 4:30–5:00 | Resuma as melhorias de acessibilidade, os testes e a recuperação de consultas salvas. |

## Onde comprar em Goiânia

Na tela de substituições, selecione uma alternativa e toque em **Onde comprar?**.
Para demonstrar, procure Patinho, informe 150 g e selecione Frango sem Pele Assado.
O mapa usa OpenStreetMap e a rota abre o Google Maps. Os três pontos são
referências fixas em Campinas e arredores. O app não precisa acessar o GPS.
O PreçoMelhor retorna até três produtos relacionados por loja. O menor valor
por kg considera apenas os resultados com massa identificada. Confira a data,
o tipo de produto e a disponibilidade. Preços de compra não substituem o custo
estimado da porção preparada nem alteram a seleção nutricional ou o histórico.


### Apresentação com Express, Firebase e PreçoMelhor

No APK debug comum, entre com uma conta Firebase. Deixe o histórico em
Firebase e abra o [painel do Express](http://127.0.0.1:3000/painel) no notebook.
Com o encaminhamento USB ativo, **Onde comprar?** detecta o Express e usa
`GET /api/ofertas?q=frango` via Dio, mesmo com uma busca salva no celular.
O Express acessa o PreçoMelhor via HTTPS. O trecho local usa HTTP em loopback
pelo USB. O painel mantém em memória as dez últimas buscas e mostra o termo,
o status HTTP, a duração, os produtos e a quantidade de chamadas externas.
Use **Consultar novamente** para ignorar os dois caches e consumir uma nova
consulta. Confirme a origem no celular. Se houver falha, a tela indica quando
estiver exibindo dados salvos. Sem encaminhamento, o aparelho configurado
volta ao modo pessoal a partir da próxima consulta.

Volte à substituição e toque em **Trocar**. Confira o registro em Histórico e
em `pacientes/<uid>/historico` no console do Realtime Database. O aplicativo
usa o SDK Firebase para a gravação autenticada. O Express intermedeia preços
e não recebe credenciais Firebase ou dados do histórico nesse fluxo.
O parâmetro `EXPRESS=true` serve apenas para o histórico REST avulso e
é desnecessário nesta apresentação.


O Express mantém resultados por termo e loja por 12 horas, com orçamento local de até 36 produtos por processo. Falhas também podem reduzir o saldo local. Se o painel não registrar uma consulta, confira o encaminhamento USB e a origem da resposta. O notebook precisa de internet para consultar preços e o celular para carregar o mapa e sincronizar a conta.

### Demonstração pessoal no Android

Com o APK debug instalado, Node 24 e a chave em `backend/.env`, desative o encaminhamento com `adb -d reverse --remove tcp:3000` se estiver ativo. Conecte o
aparelho autorizado e execute `node tool/preparar-celular.js SERIAL`
na raiz do projeto. Substitua SERIAL pelo identificador exibido por
`adb devices`. O script reinicia o app, cifra a credencial para o Android
Keystore desse dispositivo, testa a consulta de frango e simula uma falha
de rede para validar o armazenamento local. Depois desconecte o cabo.

O modo pessoal usa Dio e HTTPS diretamente pelo celular. As consultas completas
são reutilizadas por 12 horas. **Consultar novamente** pede nova consulta,
que pode consumir créditos (até três produtos por loja). Se a rede falhar,
o app sinaliza a consulta salva e mantém as datas originais. Mapa e rotas
podem precisar de internet. Use o modo local para demonstrar o histórico offline.
O modo pessoal é para aparelho de teste confiável. A chave pode ser acessada
durante a depuração. Para distribuição, use um servidor protegido. Para remover
a credencial do aparelho, remova o arquivo privado `no_backup/precos.rsa` via
`adb shell run-as com.example.lavoisier rm no_backup/precos.rsa` e reinicie o app.
