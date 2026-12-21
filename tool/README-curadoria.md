# Curadoria local da biblioteca

## Revisar cifras já convertidas

Execute os comandos na raiz do projeto. P1 e P2 leem os arquivos `.cho`
diretamente na pasta indicada, sem percorrer subpastas ou seguir links.
Nenhum desses comandos publica conteúdo na internet.

### P1 — verificar

```powershell
$biblioteca = 'E:\Projetos\AppCifras - Biblioteca'
$entrada = Join-Path $biblioteca 'BibliotecaOficial\Revisados'
dart run tool/verificar_biblioteca.dart --entrada $entrada --manifesto "$biblioteca\PublicacaoNova\manifest.json"
```

O manifesto anterior é opcional. A comparação considera ID de versão,
vínculo com a música e hash. Uma seleção parcial não prova retiradas.
O código de saída é 0 sem bloqueios estruturais, 1 com bloqueios, 2 em
falha de leitura ou formato do manifesto e 64 para uso incorreto.
Revisar possíveis tablaturas e duplicidades mesmo quando a saída for 0.

### P2 — agrupar versões em uma cópia

Exemplo de simulação com nomes fictícios, usando a mesma variável de entrada.

```powershell
dart run tool/agrupar_versoes.dart --entrada $entrada --base 'original.cho' --principal 'acustica.cho' --incluir 'simplificada.cho'
```

A base fornece ID da música, título e artista. A principal pode ser outra
versão. Ambas já entram no grupo. Repita `--incluir` para as demais versões.
Use os nomes exatos e confira todos os vínculos. Se houver colisão de ID
de versão, a base mantém o seu e as cópias conflitantes recebem novos UUIDs.
Colisões sem a base e grupos incompletos exigem rever a seleção.

Sem `--saida`, os UUIDs são provisórios e nada é gravado. Para gerar uma
cópia, acrescente `--saida` com o caminho de uma pasta irmã inexistente.
Essa pasta recebe `Revisados` com todos os .cho da entrada e o grupo ajustado,
`Originais` com as versões anteriores dos arquivos modificados e
`alteracoes.json` com o registro da operação. Para acumular agrupamentos,
use a nova pasta `Revisados` como entrada da próxima execução. Confira o
resultado completo com P1 antes de adotar qualquer cópia.

### P3 — comparar gerações e registrar retiradas

Compare o manifesto da geração anterior com o de uma candidata gerada
localmente. Use sempre a mesma pasta privada de controle, já existente,
exclusiva para os registros e fora das gerações, da revisão e do Git.
Guarde uma cópia de segurança dessa pasta. Um controle vazio não conhece
decisões anteriores.

Exemplo com caminhos fictícios em PowerShell:

```powershell
$opcoes = @(
  '--anterior', 'D:\Geracoes\Anterior\manifest.json',
  '--candidata', 'D:\Geracoes\Candidata\manifest.json',
  '--revisao', 'D:\Acervo\Para Revisão',
  '--controle', 'D:\Controle\Retiradas'
)
dart run tool/comparar_geracoes.dart @opcoes
dart run tool/comparar_geracoes.dart @opcoes --detalhar
```

A P3 compara IDs, vínculos, hashes, tamanhos e caminhos dos manifestos.
Não baixa arquivos nem substitui a validação das cifras pela P1 e pelo
publicador. A pasta de revisão é lida recursivamente, sem seguir links.
Uma cifra em revisão precisa de um único ID de versão, mesmo que sua
edição musical ainda esteja incompleta.

- Uma versão anterior ausente na candidata e encontrada na revisão fica
  **em revisão**. Sem registro nem correspondência, fica **sem decisão**.
  Nenhuma dessas situações cria uma retirada. Uma versão inédita presente
  apenas na fila de revisão não integra a comparação entre gerações.
- O mesmo ID em revisão e na candidata, um vínculo trocado ou o retorno
  de uma versão retirada são conflitos. Uma mudança de caminho com os
  mesmos IDs e bytes é informada separadamente.
- Saída 0 indica comparação sem pendências. Saída 1 indica que a candidata
  não deve substituir integralmente a anterior. Saída 2 indica dados ou
  operação inválidos ou falha de leitura/gravação. Saída 64 indica uso incorreto.
  O comando de geração local continua independente desta verificação.

Para uma retirada deliberada, informe o ID da **versão** da geração anterior
e o motivo. A primeira linha simula. A segunda registra a decisão privada.

```powershell
dart run tool/comparar_geracoes.dart @opcoes --retirar 'ID_DA_VERSAO' --motivo 'Duplicata conferida'
dart run tool/comparar_geracoes.dart @opcoes --retirar 'ID_DA_VERSAO' --motivo 'Duplicata conferida' --confirmar
```

A versão precisa estar ausente da candidata e da fila de revisão. A confirmação
cria um JSON por ID com data UTC, motivo, geração e entrada de origem.
O registro não sobrescreve decisões anteriores. Para retirar uma música
inteira, conferir cada versão. Repetir a comparação após registrar decisões.
Registros permanecem válidos para detectar reaparecimentos pelo mesmo ID
mesmo quando a versão já saiu da geração anterior. Um novo ID para o mesmo
conteúdo exige revisão editorial. Nenhuma operação remove cifras, modifica
manifestos, envia dados ou muda o comportamento do aplicativo.

## Antes de retomar um lote

Verificar a configuração e a localização das origens. Os comandos abaixo
são exemplos. Lotes arquivados podem já ter mudado de pasta. O manifesto
interno da curadoria registra o processamento dos arquivos de entrada.
O [manifesto público](../docs/manifesto-biblioteca-oficial.md) descreve uma
geração distribuída aos aparelhos.

### QX-01 — revisão editorial

1. Identificar a geração online e comparar seus IDs e hashes com a saída
   local. Confirmar qual seleção de arquivos alimentou o publicador.
2. Usar os relatórios e o inventário para localizar possíveis tablaturas.
   A preservação de trechos pelo conversor não significa aprovação editorial.
   Revisar manualmente e manter instrumentais legítimos.
3. Corrigir na origem e registrar retiradas por ID no controle privado.
   Conferir a seleção após reprocessar o lote para evitar reintroduções.
4. Preparar uma pasta de entrada apenas com os `.cho` selecionados no
   primeiro nível. Gerar uma saída separada e comparar com a anterior,
   verificando retiradas, identidades preservadas, hashes e avisos.
   A publicação por HTTPS é uma etapa independente.

## Comandos de curadoria

Ferramenta de linha de comando separada do aplicativo Flutter. Ela reutiliza o
conversor textual, o parser de acordes e o validador schema 2 do AppCifras, sem
alterar o comportamento do aplicativo.

Simulação, sem escrita:

```powershell
dart run tool/curadoria.dart --biblioteca "E:\Projetos\AppCifras - Biblioteca" --lote "Lote 02" --simular
```

Processamento:

```powershell
dart run tool/curadoria.dart --biblioteca "E:\Projetos\AppCifras - Biblioteca" --lote "Lote 02"
```

Para reaplicar regras atualizadas a origens cujo hash não mudou, preservando os
UUIDs registrados:

```powershell
dart run tool/curadoria.dart --biblioteca "E:\Projetos\AppCifras - Biblioteca" --lote "Lote 02" --reavaliar
```

Inventário global somente leitura (não cria UUID, CHO ou relatório):

```powershell
dart run tool/curadoria.dart --biblioteca "E:\Projetos\AppCifras - Biblioteca" --inventario-global
```

Acrescente `--detalhes` para imprimir a decisão e os motivos editoriais de cada
arquivo, inclusive durante uma simulação.

O comando de conversão lê somente arquivos `.txt` filhos diretos do lote
informado. As
saídas ficam em `prontos`, `revisar` e `bloqueados`. O `manifest.json` guarda o
hash SHA-256 da origem e do CHO gerado, além das identidades estáveis. Uma nova
execução ignora origens inalteradas. O checkpoint registra a identidade antes
da gravação do CHO e permite retomar uma execução interrompida. Manifesto,
checkpoint e relatório são gravados atomicamente e mantêm backup `.bak`.

Os TXT de origem nunca são escritos, movidos, renomeados ou excluídos. Um CHO
existente sem vínculo com a mesma origem é tratado como conflito e não é
sobrescrito.

Se um CHO vinculado foi editado depois da geração, a execução mantém o arquivo
intacto e registra conflito. Use `--adotar-cho-editado` para aceitar o conteúdo
atual como base protegida ou `--substituir-cho-editado` para gerar novamente; a
substituição cria antes uma cópia em `.curadoria-backups`.

O arquivo opcional `curadoria_overrides.json`, na raiz da biblioteca, usa o
caminho exato da origem e nunca aproxima títulos:

```json
{
  "schema": 1,
  "overrides": {
    "Lote 02/Exemplo.txt": {
      "artista": "Artista confirmado",
      "nomeVersao": "Acústica",
      "aprovado": true,
      "observacao": "Conferido na fonte original"
    }
  }
}
```

Também são aceitos `titulo`, `tom`, `decisaoDuplicidade`,
`idMusicaCompartilhado` (UUID v4 deliberadamente compartilhado) e `principal`.
