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
