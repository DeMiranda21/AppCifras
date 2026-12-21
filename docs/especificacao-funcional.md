# Especificação Funcional — AppCifras

## Objetivo

App Android para músicos de igreja manterem uma Biblioteca Musical local,
consultarem cifras com rapidez e organizarem repertórios para ensaios e cultos.
O uso cotidiano não depende de internet nem exige conhecimento de ChordPro.

## Meta imediata de produção pessoal

A próxima versão utilizável deve permitir a jornada completa: atualizar a
Biblioteca Oficial pública, localizar uma música na Biblioteca, abrir e
transpor a versão correta, organizá-la em Lista de Culto, usá-la em ensaio ou
culto e continuar consultando todo o conteúdo já local sem acesso à origem.
Melhorias amplas de edição e conveniência serão priorizadas depois de observar
esse uso real.

Antes de novas funcionalidades e da preparação da primeira release, a
experiência básica deve ser confiável com a Biblioteca real: entrada e retorno
rápidos, localização relevante da música e cifras corretas e legíveis.

## Capacidades atuais

### Biblioteca Musical

A Biblioteca reúne músicas locais identificadas individualmente. Cada música
válida tem título, artista, tom original e conteúdo musical. O usuário cadastra
por texto/colagem, importa ChordPro, edita, exclui com confirmação e pesquisa
por título, artista ou conteúdo visível da letra. Resultados encontrados na
letra podem exibir uma linha correspondente. A pesquisa pode ser combinada com
filtros de origem, energia e tags. **Origem** começa em **Todas** e permite
selecionar **Biblioteca Oficial** ou **Músicas locais**. A origem segue o
vínculo da versão principal, como o símbolo na Biblioteca. Criar uma versão
pessoal alternativa mantém a música no grupo da principal. **Limpar filtros**
restaura todas as origens e preserva o texto da pesquisa.

Sem consulta, a ordem é A–Z por título. Com texto, prevalece a melhor
correspondência de cada música, nesta ordem decrescente de prioridade.

1. Título exato.
2. Início do título.
3. Outro trecho do título.
4. Artista, quando o título não corresponde.
5. Somente letra.

A pesquisa normaliza caixa, acentos e espaços. Dentro de cada grupo, a ordem
usa título normalizado, título original e ID da música, nessa sequência.

### Conteúdo e leitura

ChordPro é o formato canônico. A cifra mostra título, artista, tom de execução
e letra com acordes em layout responsivo. Conteúdo ou acordes não reconhecidos
são preservados; acordes não interpretáveis ficam visíveis e bloqueiam
transposição insegura.

As cifras publicadas não devem conter tablaturas. A retirada é feita no
conteúdo ChordPro que alimenta a publicação, e não por ocultação na leitura.
Trechos instrumentais úteis que não sejam tablaturas permanecem. A curadoria
pode corrigir progressivamente cifras e retirar manualmente músicas
inadequadas do catálogo; uma geração posterior não deve restaurar conteúdo
que tenha sido corrigido ou removido na fonte curada.

### Tom de execução

O usuário altera temporariamente o tom por semitom. A alteração não reescreve
a música nem o tom original. Na Biblioteca, a alteração atualiza a preferência
local da versão. Ao reabrir, a cifra usa essa preferência ou, na sua ausência,
o tom original. Para aberturas pela Lista, vale a regra contextual descrita
abaixo para a H1c.

### Listas de Culto

O usuário cria, renomeia e exclui Listas, inclui músicas, reordena itens e os
remove mediante confirmação. No detalhe, pode trocar a versão concreta de um
item por outra versão ativa da mesma Música. Ao abrir uma música da Lista,
percorre os itens na ordem preparada. O tom por item já é persistido na H1b,
e a visualização contextual integra a H1c.

## Entrada, edição e distribuição

### Entrada manual e revisão

A experiência comum não expõe ChordPro. O usuário cola texto normal, o
AppCifras analisa e converte apenas o que reconhece com segurança, mantém o
ChordPro internamente e apresenta pontos de decisão em sequência. Cada etapa
mostra `Problema X de N`, o trecho no contexto, o motivo e somente as ações
compatíveis com aquela ocorrência.

As ações disponíveis são `É acorde`, `É texto` e `Corrigir acorde`. Uma
correção de acorde usa campo curto e validação musical antes de ser aplicada.
Depois de cada decisão, o documento é analisado novamente e a revisão segue
para o próximo problema atual. O usuário pode voltar ou avançar, mas não precisa
localizar o trecho, selecioná-lo, lembrar avisos anteriores nem editar sintaxe.

Trechos desconhecidos que possam ser preservados não impedem salvar. O
aplicativo informa limitações concretas, como indisponibilidade de transposição,
e bloqueia apenas quando não consegue formar um documento minimamente válido
ou quando um campo obrigatório está inválido. Título, artista e tom original
continuam fora da sequência, em campos próprios.

### Edição comum e modo avançado

A infraestrutura dessa revisão será reutilizada depois para localizar o trecho
que bloqueia transposição. Em uma etapa posterior, o editor comum aplicará
ações musicais sobre acordes, texto, linhas e seções sem depender de seleção
automática, `RenderEditable`, busca textual ou menu contextual nativo. A base
já entregue de reconhecimento estrutural, blocos e transformações puras será
adaptada, sem trocar o ChordPro como fonte canônica.

Na tela **Editar música**, o usuário alterna entre blocos e **ChordPro
avançado**. O texto canônico continua disponível para edição direta. Ao salvar
uma alteração musical na principal pessoal, pode atualizar a mesma versão ou
criar uma nova. Na sobrescrita, mudanças simultâneas de título e artista
preservam os acordes, a letra e o tom editados (E1). Alterar apenas metadados
de catálogo ou classificação não cria uma versão.

O rework do editor comum e o diagnóstico contextual dos trechos que bloqueiam
transposição continuam desejáveis, mas não são requisito para iniciar uso
pessoal em produção. O uso real determinará o próximo recorte dessas melhorias.

### Atualização da Biblioteca Oficial

A Biblioteca Oficial é única e pública. O usuário não faz login nem escolhe
pasta remota. A atualização futura consulta por HTTPS um manifesto versionado,
baixa somente os arquivos `.cho` necessários, incorpora-os ao armazenamento
local e mantém a Biblioteca utilizável offline. O fluxo não converte `.txt`,
não abre revisão interativa e não substitui importação.

O curador prepara cada geração com uma ferramenta local que valida integralmente
os arquivos antes de produzir `manifest.json` e os bytes prontos para
hospedagem. O manifesto contém identidades, SHA-256, tamanho e path relativo;
título, artista, tom e nome da versão permanecem no ChordPro schema 2.

Cada arquivo usa schema 2 e identifica explicitamente a Musica, a VersaoMusica,
o nome da versão e, para a primeira incorporação, a principal inicial. Nome,
caminho, título e rótulo da versão não são identidade. Arquivos inválidos,
duplicidades e grupos inconsistentes são informados sem impedir Músicas
independentes.

O símbolo da Biblioteca Oficial identifica a origem da versão principal na
Biblioteca e da versão aberta na cifra. Ao salvar alterações musicais de uma
versão vinculada à Biblioteca Oficial, o app preserva a original e sugere
“Título da música — Versão Pessoal” para a cópia local. O usuário pode
confirmar o nome sem digitar ou editá-lo. A opção **Usar como versão principal**
começa desmarcada. A cópia é local e não retorna à publicação oficial.

No seletor da cifra aberta pela Biblioteca, tocar em uma versão apenas a abre.
O menu de cada alternativa ativa oferece **Definir como principal**, inclusive
para voltar à versão oficial. A escolha muda a abertura padrão, a letra
pesquisável, o símbolo e o filtro de origem. As Listas existentes mantêm a
versão e o tom de cada item, inclusive ao salvar uma cópia a partir da Lista.

Os seletores indicam a origem de cada versão. Na Biblioteca, o usuário pode
renomear versões pessoais, inclusive a principal. Uma alternativa pode ser
arquivada e restaurada em **Versões arquivadas**. Enquanto arquivada, continua
disponível nas Listas que já a referenciam e fica fora das novas seleções.
Somente alternativas pessoais sem referência em Lista oferecem **Excluir
versão**, com confirmação definitiva. Arquivar ou excluir a alternativa
aberta na Biblioteca volta a exibir a principal.

Atualizações externas preservam os IDs e as referências das Listas. Uma
alternativa já usada em Lista exige que o curador publique novo IdVersaoMusica
em vez de sobrescrevê-la.

Quando um arquivo desaparece após uma enumeração completa, seu conteúdo local,
último tom e referências são preservados e a origem passa a ausente. Reaparecer
com os mesmos IDs recupera o mesmo vínculo. Falha de acesso ou de uma geração
incompleta não é remoção. O conteúdo incorporado continua disponível offline.

Ao fim, um relatório simples informa adicionadas, atualizadas, inalteradas,
origens ausentes e ignoradas com erro, com arquivo e motivo breve para cada
falha.

A Biblioteca Oficial é atualizada exclusivamente pelo manifesto e pelos
arquivos públicos via HTTPS. A integração Android SAF anterior foi removida e
não há seleção de pasta ou configuração de provedor no produto. Apenas a
tabela física legada pode permanecer no banco para compatibilidade de schema.

### Demais evoluções

A inclusão inicial em Lista usa a principal. Escolher outra versão já nessa
etapa (C3), importação múltipla, BPM, backup e estatísticas continuam fora
da experiência entregue.

## Contexto da Lista e histórico

### H1a e H1b no main

ListaCulto possui DataCulto e Ministrante opcionais. Desde a H1a, toda nova
Lista recebe `criadaEm`, o instante técnico imutável de criação, distinto da
data do culto. A atualização de contexto preserva esse instante. A Lista salva
compõe o histórico independentemente de confirmação de execução. A base entrou
no schema 8 e permanece no schema 10.

Listas anteriores à H1 mantêm DataCulto, Ministrante e `criadaEm` nulos; seus
itens mantêm tom histórico nulo. Continuam válidas, utilizáveis e abrindo com a
mesma Música, VersaoMusica, posição, ordem e referências.

Desde a H1b, a inclusão em lote grava o tom inicial de cada novo item. A
precedência é o último tom histórico do Ministrante na mesma Música e
VersaoMusica, a preferência global da versão e, por fim, o tom original.
Sem Ministrante associado, a consulta começa pela preferência global.

“Último tom” considera somente itens com tom registrado em Listas com
DataCulto conhecida. A consulta ordena por DataCulto decrescente e usa
`criadaEm` decrescente para desempatar o mesmo dia.

### H1c — integração contextual entregue

A edição da Lista e o tom por item durante o swipe foram validados
manualmente no Galaxy A72 com o build `6799ed6-dirty`.

O usuário pode criar e editar Listas com nome, data e Ministrante. Data e
Ministrante podem ser definidos, alterados ou limpos. O seletor aceita toda
a faixa de DataCulto, de 01/01/0001 a 31/12/9999. A edição grava os três
campos juntos. A tela de Listas e seu detalhe mostram a data e o nome do
Ministrante, com “Data não informada” e “Ministrante não informado” para
campos vazios. `criadaEm` é metadado técnico.

É possível cadastrar, renomear, arquivar e restaurar Ministrantes. Um
Ministrante arquivado sai das novas seleções usuais e continua identificado
pelo nome atual nas Listas que o referenciam. Nomes iguais são permitidos.
Ao cadastrar um nome equivalente ao de um Ministrante ativo, a interface
solicita confirmação explícita.

Ao abrir uma cifra pela Lista, o tom registrado no item tem precedência.
Um item legado sem tom usa temporariamente a preferência global da versão
ou o tom original. A primeira alteração explícita grava o tom somente
naquela ocorrência. O swipe respeita o tom de cada item. Se a gravação
terminar depois de um swipe, o item editado recebe o novo tom em memória e
a cifra aberta conserva sua posição e tonalidade.

Trocar o Ministrante de uma Lista preserva todos os tons existentes e afeta
somente o fallback de músicas adicionadas depois. Trocar a versão de um item
também preserva seu tom; item com tom nulo continua nulo e usa o fallback
temporário correspondente à nova versão.

### H2 — histórico ao adicionar músicas

No seletor **Adicionar músicas**, a última utilização considera qualquer
versão da música em Listas datadas do Ministrante, inclusive itens sem tom.
O último tom considera somente registros com tom na versão que será incluída.
As duas informações podem vir de ocorrências diferentes. O resumo indica
quantas músicas selecionadas têm histórico. Sem Ministrante associado,
o seletor informa essa ausência e mantém a inclusão disponível.

A última utilização, o último tom por versão e o resumo foram validados
no Galaxy A72 com o build `ead194d-dirty`.

### H3 — consulta ao histórico

O ajuste da H3 deixa **Histórico** com uma única visão, dedicada à consulta
por música. O repertório completo de um culto é consultado no detalhe de sua
Lista de Culto. Nesta entrega, o botão **Histórico** continua na tela de Listas
de Culto. Na cifra aberta pela Biblioteca, **Histórico da música** abre
diretamente as ocorrências dessa música, considerando todas as versões.

- A tela abre com o campo **Buscar por música ou artista** e o filtro
  **Ministrante**, inicialmente em **Todos os ministrantes**. Busca e filtro se
  combinam. As opções individuais correspondem a Ministrantes com ocorrências,
  inclusive arquivados, e o filtro usa a identidade do cadastro. **Todos os
  ministrantes** também inclui ocorrências sem Ministrante informado.
- A lista inicial contém as músicas com pelo menos uma ocorrência datada
  no filtro de Ministrante selecionado, em ordem
  alfabética por título. A busca usa título ou artista, sem distinção de caixa
  ou acentos. Cada resultado mostra título, artista e data da última utilização
  no recorte. Tocar em uma música expande o resultado.
- O resultado expandido começa com **Último tom por versão**. Para cada versão
  presente no recorte, mostra o nome da versão, o tom em destaque e a data da
  ocorrência que forneceu esse tom. Em **Todos os ministrantes**, mostra também
  o Ministrante daquela ocorrência. O resumo usa a ocorrência mais recente
  com data e tom registrado da mesma versão. Uma versão sem ocorrência elegível
  mostra **Sem tom registrado em culto com data**. A última utilização da música
  pode vir de outra ocorrência e considera qualquer versão, mesmo sem tom.
- A seguir, **Ocorrências** lista cada uso da música, com data, Ministrante,
  versão, tom e nome da Lista. Tons diferentes da mesma versão e do mesmo
  Ministrante permanecem nas respectivas ocorrências.
  Toque no nome da Lista para abrir seu detalhe ou no botão **Abrir cifra**
  para ir direto à versão e ao tom daquele item.
  As ocorrências são ordenadas por data do culto decrescente, com `criadaEm`
  como desempate. As Listas sem data
  aparecem no fim para músicas que também têm uso datado no filtro. Os campos vazios
  aparecem como **Data não informada**, **Ministrante não informado** ou **Tom
  não registrado**. Um tom registrado em Lista sem data aparece na ocorrência,
  mas fica fora do resumo. A consulta usa metadados locais das Listas, músicas e
  versões e funciona offline.
- Quando o histórico está vazio, a tela informa que ainda não há ocorrências.
  Se a busca ou o filtro não retornar resultados, informa que nenhuma música
  corresponde aos critérios e mantém os controles acessíveis.

### H4 — apoio à escolha de repertório em Adicionar músicas

O usuário prepara a Lista no seletor **Adicionar músicas**. A tela identifica
o contexto como **Histórico de [Ministrante]**, usando o Ministrante da Lista.
A busca e os filtros de Energia, Tags e tempo se combinam. Alterar a busca ou
um filtro preserva as músicas já marcadas e seu total em **Adicionar (N)**.
O resumo da H2 conta, entre as selecionadas, as músicas com utilização datada
no recorte.

O filtro de tempo permite uma opção por vez e começa em **Qualquer data**.

- **Qualquer data** inclui músicas com e sem ocorrência no recorte.
- **Ainda não usada por [Ministrante]** inclui músicas sem ocorrência no
  recorte. Uma ocorrência em outra Lista sem data do mesmo Ministrante
  também impede que a música apareça nessa opção.
- **Há mais de 30 dias** e **Há mais de 60 dias** exigem uma última utilização
  datada e com idade estritamente maior que o limite em dias de calendário.

O recorte usa outras Listas do mesmo Ministrante até a data da Lista em
montagem, inclusive. Quando a Lista em montagem está sem data, usa o dia
local atual. A data da última utilização considera qualquer versão, inclusive
itens sem tom. O último tom vem da ocorrência datada mais recente com tom
registrado para a versão que será incluída. Os dados podem vir de ocorrências
diferentes. A inclusão em lote usa esse mesmo recorte para definir o tom
inicial. Na ausência de tom histórico elegível, usa a preferência local da
versão e, depois, o tom original.

Cada resultado mostra título, artista, data do último uso e último tom da
versão a incluir, identificada pelo nome. Se faltar uma utilização datada,
mostra **Sem uso datado**. Se faltar um tom elegível para a versão, mostra
**Sem tom registrado para [versão]**. As ocorrências completas e os tons de
outras versões são consultados em **Histórico**.

Sem Ministrante, a tela oferece busca, Energia, Tags e inclusão e informa
**Defina um Ministrante na Lista para filtrar por último uso** junto ao filtro
de tempo indisponível. Se a consulta histórica falhar, a tela informa a
indisponibilidade e mantém busca, Energia, Tags e inclusão disponíveis.

Por exemplo, ao preparar a Lista de Ana para 20/12, **Calma** e **Há mais de
30 dias** incluem uma música calma que ela usou pela última vez em 05/11. Se
esse uso foi da versão Acústica e o último tom registrado da versão Principal
foi G numa ocorrência anterior, o resultado mostra **Último uso · 05/11** e
**Último tom da versão Principal · G**. Se a Principal for a versão incluída,
G será o tom inicial. Uma música calma que Ana usou pela última vez em 20/11
fica fora desse filtro, pois completou exatamente 30 dias.

Sincronização e importação são fluxos distintos. Importação genérica e em lote
permanece uma evolução própria. Colaboração e múltiplas bibliotecas não fazem
parte da experiência atual. Ordem, dependências e prioridades estão em
roadmap-desenvolvimento.md.
