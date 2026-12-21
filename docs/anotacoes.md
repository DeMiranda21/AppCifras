# Anotações abertas

Este arquivo é versionado no Git. Reúne perguntas abertas, sem substituir as
[decisões do MVP](decisoes-mvp.md) ou a [ordem de trabalho](roadmap-desenvolvimento.md).
Ao resolver uma questão, registrar a decisão no documento responsável e retirar
a pergunta daqui.

## Antes da primeira release pessoal

1. Qual identidade Android e certificado serão mantidos nas próximas versões?
2. Quais endereços HTTPS serão usados para testes e para a geração definitiva?
   Como validar uma nova geração antes de substituir a anterior?
3. Como cumprir o mínimo aprovado de API 23 diante do debug observado com API 24?
   Conferir primeiro o candidato e as dependências.
4. Como reconhecer uma cifra retirada que volte com outro ID? A P3 já
   sinaliza reintroduções pelo mesmo ID de versão. A decisão de retirar
   conteúdo do catálogo não muda a regra de preservação no aparelho.

## Onde conferir evidências locais

- Na pasta privada da Biblioteca, consultar `LEIA-ME-local.md`, a
  geração de saída e o respectivo relatório. Conferir o identificador do
  manifesto publicado antes de comparar totais.
- `tool/relatorios/` e `.dart_tool/` contêm resultados locais de ferramentas.
  São evidências de execuções específicas e podem ser regenerados ou removidos.
  Os procedimentos ficam no [guia de curadoria](../tool/README-curadoria.md).
- Não copiar para o Git cifras privadas, segredos, dados do aparelho ou
  relatórios de lotes. Registrar conclusões reproduzíveis e a geração avaliada.

## Qualidade das cifras

Permanecem abertas, para decisão ou medição antes da implementação:

- como impedir futuramente a entrada de novas tablaturas no catálogo sem
  remover trechos instrumentais legítimos.

A retirada atual de tablaturas é decisão de curadoria do conteúdo publicado.
Não está aprovada uma validação automática de tablatura.

## Reavaliação do editor após uso real

Observar em ensaios, cultos e manutenção cotidiana quais operações ainda tornam
o editor atual lento ou inseguro. Reavaliar então o recorte do editor comum e
do diagnóstico contextual da transposição, em vez de assumir antecipadamente
que o rework completo é o próximo bloqueio.

## Critérios concretos de ambiguidade

Calibrar com exemplos reais quais candidatos de acorde devem gerar
ProblemaDeCifra na entrada manual. A decisão já fixada é conservadora: A–G
continua sendo a notação aceita nesta etapa, rótulos conhecidos permanecem
texto e a dúvida não vira acorde automaticamente. Permanecem abertos apenas os
limites heurísticos necessários para manter baixa a taxa de falsos positivos.

## Importação em lote

Continuam abertas:

- política para identificar duplicata, Música existente ou nova VersaoMusica;
- ação diante de possível duplicata: pular, revisar, atualizar ou outra;
- destino de um `.txt` cuja conversão conservadora não seja confiável:
  revisão obrigatória, rascunho, ignorar com relatório ou outra alternativa;
- necessidade de preservar permanentemente o texto original `.txt` depois da
  conversão para ChordPro.

## Múltiplas bibliotecas e compartilhamento

Bibliotecas públicas ou assináveis, bibliotecas de igrejas/equipes,
distribuição remota e conflitos entre origens são possibilidade distante. Não
orientam o domínio, a persistência ou o roadmap de curto prazo, que mantêm uma
única Biblioteca principal e oficial. Antes de qualquer implementação futura,
avaliar necessidade real, autoria, direitos, versionamento, conflitos,
privacidade e alternativas técnicas.
