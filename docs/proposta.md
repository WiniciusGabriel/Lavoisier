# Lavoisier — substituições alimentares mais econômicas

## Problema e público

Pacientes adultos em acompanhamento nutricional recebem um plano alimentar, mas o alimento prescrito pode estar caro ou indisponível. Trocar pelo mesmo peso de outro alimento pode mudar o valor energético e a composição da refeição. O paciente precisa comparar porções e custos antes de decidir.

## Objetivo e limites

O Lavoisier compara o alimento e a quantidade já prescritos com alternativas da mesma categoria no catálogo. O app calcula uma porção que respeita simultaneamente as faixas do protótipo de ±10% para calorias e ±15% para cada macronutriente. Só exibe opções com custo estimado menor. Quando nenhuma atende aos critérios, informa o resultado sem relaxar as faixas.

Os valores de referência e os preços estimados são por 100 g. O paciente pode compartilhar o histórico com o nutricionista. A prescrição e a avaliação de restrições individuais continuam com o profissional.

## Fluxo e telas

1. **Acesso e cadastro** — entrar com e-mail e senha, criar uma conta ou utilizar o histórico deste dispositivo.
2. **Início** — consultar a economia de hoje, buscar um alimento e informar a porção em gramas.
3. **Substituições** — comparar a porção original com as alternativas, selecionar uma opção e confirmar.
4. **Histórico** — conferir as trocas, corrigir porções com recálculo, excluir registros e compartilhar o resumo.

## Tecnologias e armazenamento

O cliente Flutter usa Dart e um catálogo local com referências TACO e USDA. O Firebase Authentication identifica a conta. O Realtime Database mantém o histórico individual. O modo local usa preferências do dispositivo. A demonstração de backend usa Node.js e Express em desenvolvimento. Os históricos são independentes.

## Evolução da proposta

A [proposta da etapa 1](https://github.com/WiniciusGabriel/Lavoisier/blob/etapa-01/docs/proposta.md) previa perfis de paciente e nutricionista, cadastro e visualização de planos e PostgreSQL com Docker. A entrega atual concentra a comparação e o registro das trocas no fluxo do paciente. O usuário informa a porção do plano que recebeu. O perfil profissional e a gestão de planos ficaram fora da versão atual. O detalhe da porção aparece junto das alternativas.

[Repositório e estrutura de diretórios](../README.md) · [Arquitetura](arquitetura.md) · [Evidências](evidencias.md)
