# Requisitos Não Funcionais

## Plataforma

- Android é a plataforma principal, com mínimo API 23 (Android 6.0).
- Flutter permanece em canal estável.
- Samsung Galaxy A72 é a referência de validação prática.
- iOS é evolução futura, sem comprometer a independência do domínio e da
  aplicação.

### Verificações da primeira release pessoal

| Item | Evidência na auditoria | Aceite do candidato |
| --- | --- | --- |
| Android | O mínimo aprovado é API 23. O debug observado no A72 declarava 24. O Gradle usa `flutter.minSdkVersion`. | Conferir o manifesto final e testar o mínimo aprovado. Se incompatível, corrigir ou obter decisão explícita para mudar o requisito. |
| Internet | `android.permission.INTERNET` aparece em debug e profile. O manifesto principal não a declara. | Conferir manifesto mesclado e APK. Testar manifesto HTTPS e download de uma versão. A ausência no arquivo principal, isoladamente, não prova falha no APK. |
| Identidade | O [Gradle](../android/app/build.gradle.kts) usa o ID de exemplo e a chave de debug na configuração de release. | Comparar pacote, certificado e número de versão com a instalação existente. Não presumir compatibilidade. |
| Rastreabilidade | O hash e a URL dependem da configuração de compilação. | Comparar versão, build e hash em Sobre com o candidato e confirmar a origem HTTPS configurada. |

## Offline e confiabilidade

- Biblioteca, cifras, Listas de Culto e preferências locais funcionam sem
  internet.
- Cada versão mantém sua cifra em arquivo ChordPro UTF-8. SQLite guarda
  índices derivados e dados próprios, como Listas e preferências.
- Persistência mantém coerência entre arquivo e índice e não perde conteúdo
  silenciosamente em falhas.

### Integridade após a primeira instalação limpa

A primeira release pessoal dispensa a migração do acervo de testes do A72.
Na instalação limpa, criar dados de teste e conferir os vínculos antes e
depois de atualizar a Biblioteca e reiniciar o app.

- IDs, conteúdo e tom original dos arquivos `.cho`, incluindo músicas próprias,
  cópias pessoais e alternativas arquivadas.
- Catálogo SQLite/Drift (schema atual 10), principal, origens sincronizadas,
  geração, Energia, Tags e preferências por versão.
- Ministrantes, Listas, datas, ordem, IDs dos itens, versão concreta e tom de
  cada ocorrência, incluindo valores legados nulos.

Reabrir sem rede, comparar pesquisa e Histórico e repetir após atualização
HTTPS. Banco e arquivos devem corresponder ao mesmo estado. Os arquivos
temporários de uma gravação não substituem uma cópia recuperável da instalação.

## Desempenho e legibilidade

- Abrir música, pesquisar, navegar entre itens e transpor deve ter resposta
  percebida como imediata no aparelho de referência.
- Entrar na Biblioteca e retornar a ela deve permanecer responsivo com a
  Biblioteca Oficial completa, inclusive acima de 2.000 músicas. A solução
  deve ser escolhida a partir de medição que separe consulta SQLite, leitura e
  parsing de ChordPro, criação do índice de pesquisa e construção de widgets.
- Listagem e pesquisa da Biblioteca reutilizam projeções leves e índices
  textuais persistidos; não devem reconstruir todas as Musicas nem ler todos os
  arquivos `.cho` em cada abertura ou retorno.
- O detalhe de Lista e as consultas históricas trabalham com IDs, colunas
  SQLite, projeções leves e mapas agregados. Devem deduplicar referências,
  evitar consultas por item, não reconstruir ChordPro para responder histórico
  e isolar a falha de uma versão sem derrubar a Lista.
- Inclusões múltiplas devem resolver versões e tons em lote e persistir em
  transação. A navegação por swipe não deve repetir consulta histórica a cada
  item, e o seletor de músicas deve reutilizar `ItemBiblioteca`.
- Rolagem é fluida, com consumo moderado de memória e bateria.
- A cifra cabe na largura útil sem truncamento, ellipsis ou rolagem horizontal
  no modo normal; o reflow preserva acorde e trecho associado.
- Interface de celular é legível, acessível e exige poucos toques.

## Manutenibilidade

- Domínio e aplicação independentes de Flutter e infraestrutura.
- Baixo acoplamento, responsabilidades claras e testes proporcionais ao risco.
- Evoluções preservam contratos e conteúdo existente sempre que possível.
