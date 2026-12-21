# AppCifras — Orientações Permanentes

## Propósito

App Flutter para músicos, centrado em uma Biblioteca Musical local para
consulta e organização de cifras. O aplicativo deve continuar útil sem
internet. A Biblioteca Oficial pública é preparada pelo curador e é
distribuída por manifesto versionado e arquivos `.cho` via HTTPS; depois da
atualização local, o uso essencial continua offline.

## Hierarquia da documentação

Antes de decidir ou implementar, consulte:

1. `docs/principios.md` para princípios permanentes;
2. `docs/modelo-dominio.md` para conceitos musicais e regras de domínio;
3. `docs/decisoes-mvp.md` para o escopo e simplificações aprovados do MVP;
4. `docs/especificacao-funcional.md`, `docs/roadmap-desenvolvimento.md` e
   `docs/requisitos-nao-funcionais.md` como referências complementares.

Para o MVP, `docs/decisoes-mvp.md` resolve divergências temporárias de
escopo. Decisões permanentes de conceito musical pertencem ao Modelo de
Domínio.

## Princípios obrigatórios

- Offline é prioridade após os dados estarem disponíveis localmente.
- O usuário é dono de seus arquivos; prefira formatos acessíveis e não
  proprietários.
- A Biblioteca Musical é o centro da experiência, não arquivos isolados.
- O usuário edita a música por conceitos musicais comuns; o AppCifras mantém o
  ChordPro canônico por trás. A sintaxe textual é modo avançado e fallback.
- A lógica de domínio não depende de Flutter, telas, banco de dados ou APIs.
- Clareza, baixo acoplamento e responsabilidade única valem mais que padrões
  sofisticados sem necessidade concreta.
- Implemente de forma incremental; não antecipe recursos futuros.
- Durante ensaios e cultos, rapidez, estabilidade e poucos toques prevalecem
  sobre efeitos visuais.

## Escopo aprovado do MVP

Inclui:

- biblioteca local, busca por título, artista e letra, filtros de origem,
  Energia e Tags e preferências locais;
- cadastro, edição em texto simples e exclusão confirmada de músicas;
- título, artista, tom original e conteúdo com letra e acordes obrigatórios;
- conteúdo das músicas estruturado em ChordPro;
- visualização de cifras, ajuste de fonte e transposição;
- leitura por cifras e regras de conversão por graus no domínio. A interface
  por graus, favoritos e configurações gerais ficam para depois da primeira
  release pessoal;
- Listas de Culto com criação, inclusão, reordenação, navegação e versão
  concreta por item, data e Ministrante opcionais, tom por ocorrência e
  Histórico derivado das Listas (H1a–H4);
- atualização a partir de uma única Biblioteca Oficial pública, sem login nem
  escolha de pasta remota, com falhas isoladas por arquivo e uso local
  posterior;
- funcionamento offline.

Ficam fora do MVP atual: sincronização genérica em nuvem ou entre aparelhos,
importação de PDF, compartilhamento, múltiplas bibliotecas públicas ou
assináveis, coleções, histórico de execução autônomo, modo palco, rolagem
automática, estatísticas, Bluetooth, MIDI, IA e colaboração. A importação
em lote continua aprovada para uma etapa futura. A base de versões até C2 foi ampliada com E1,
a escolha da principal (E2a) e a organização das versões (E2b). Novas expansões
e o rework amplo do editor serão reavaliados depois de uso real em ensaios
e cultos. Histórico
derivado das Listas não é subsistema autônomo.

## Regras de domínio do MVP

- Música é uma entidade independente, identificada por ID e persistida
  localmente.
- Biblioteca Musical é um escopo organizacional, não um Aggregate Root formal
  no MVP.
- Lista de Culto tem identidade própria, data e Ministrante opcionais. Cada
  item referencia Música e versão por ID e guarda o tom da ocorrência, que
  pode ser nulo em itens legados.
- Registro de Tom e Tag não são entidades completas no MVP. Origem sincronizada
  é um vínculo leve de uma VersaoMusica com a única Biblioteca Oficial; não
  criar uma abstração genérica de fontes ou bibliotecas. Não criar subsistema
  separado de histórico de execução enquanto Listas de Culto forem a memória
  operacional das ministrações.
- A transposição nunca altera o conteúdo original nem o tom original da
  música.
- Na exibição por graus, converta somente acordes diatônicos para o tom atual.
  Acordes não diatônicos e inversões permanecem como cifras absolutas com a
  grafia original.
- ChordPro textual é o modo avançado e fallback. A edição por blocos já é uma
  projeção assistida do ChordPro; futuras operações devem preservar essa fonte
  canônica e só ampliar o editor quando houver necessidade aprovada.

## Dados e persistência

- Preserve o conteúdo ChordPro fornecido pelo usuário.
- Uma representação interpretada para renderização, transposição e graus deve
  ser derivada do ChordPro, sem substituir o conteúdo original.
- Metadados associados ao ChordPro devem ter esquema versionável.
- A exclusão de música é definitiva no armazenamento local e exige confirmação
  explícita. Não implemente lixeira ou exclusão lógica no MVP.

## Arquitetura e qualidade

- Mantenha entidades, objetos de valor e serviços musicais em Dart puro,
  isolados da interface.
- Use casos de uso para coordenar domínio e persistência.
- Mantenha infraestrutura local atrás de abstrações de repositório.
- Teste parser ChordPro, transposição e conversão de graus sem depender de
  widgets.
- Valide a experiência em um Samsung Galaxy A72: abertura de músicas,
  operação offline, rolagem fluida, leitura confortável, transposição sem
  atraso perceptível e consumo moderado de memória e bateria.

## Conduta de mudanças

- Não altere o escopo do MVP nem documentos de decisão sem aprovação explícita
  do proprietário.
- Atualize a documentação oficial quando uma decisão permanente mudar.
- Não faça commit, push, exclusões destrutivas ou alterações fora da tarefa
  solicitada sem autorização explícita.

## Referências técnicas consolidadas

- Android mínimo aprovado de API 23. A divergência com o APK debug observado
  está registrada em `docs/requisitos-nao-funcionais.md`.
- O subconjunto de acordes aceito pelo parser está definido em
  `docs/decisoes-mvp.md`; a notação atual usa fundamentais A–G.
- Metadados associados ao ChordPro continuam sujeitos a esquema versionado.
- Arquivos publicados usam o schema 2, com identidades explícitas de Musica e
  VersaoMusica; arquivos locais antigos não exigem migração imediata. O app
  consome a Biblioteca Oficial exclusivamente pelo protocolo HTTPS. A tabela
  física da antiga configuração SAF permanece apenas para compatibilidade de
  schema com bancos existentes e não integra o produto nem o runtime.
