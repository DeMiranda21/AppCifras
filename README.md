# AppCifras

Aplicativo Flutter para Android voltado à consulta de cifras e à preparação
de repertórios para ensaios e cultos. Músicas já disponíveis localmente podem
ser pesquisadas, abertas e organizadas em Listas de Culto offline. A
Biblioteca Oficial é atualizada por HTTPS, e o conteúdo musical é mantido em
ChordPro.

## Estado atual

A base funcional está publicada em `main` até **E2b** (`abe930e`). A primeira
release pessoal Android será uma instalação limpa no Galaxy A72, com a
Biblioteca Oficial revisada. A [curadoria local](tool/README-curadoria.md)
conta com validação editorial (P1) e agrupamento de versões em cópias (P2).
Consulte o [roadmap](docs/roadmap-desenvolvimento.md) para a ordem de trabalho,
os critérios de aceite e o que ainda precisa de decisão.

- **Biblioteca** com atualização incremental por HTTPS, busca por título,
  artista e letra, filtros de origem, Energia e Tags e uso offline.
- **Cifras** com entrada contextual, edição por blocos ou ChordPro avançado,
  transposição, zoom e versões. É possível salvar uma cópia pessoal de uma
  cifra oficial, escolher a principal e organizar as alternativas.
- **Listas e Histórico** com data, Ministrante, versão e tom por item. O
  Histórico por música abre a Lista ou a cifra da ocorrência. **Adicionar
  músicas** combina busca, Energia, Tags e tempo desde a última utilização.

A validação no A72 cobre a jornada HTTPS, H1c–H4, E1 e a identificação e
edição de versões oficiais. O filtro de origem e E2a/E2b têm cobertura
automatizada e ainda não tiveram validação manual específica no aparelho.

## Desenvolvimento

Com Flutter e o SDK Android configurados, execute na raiz do repositório:

```powershell
flutter pub get
flutter devices
flutter run -d "ID_DO_DISPOSITIVO"
flutter test --reporter compact
flutter analyze
```

O script `./scripts/build_android.ps1 -Mode debug` gera o APK com o hash
obtido do Git e a URL configurada para a Biblioteca Oficial. Para
testar a atualização oficial com `flutter run`, passe
`--dart-define=APPCIFRAS_LIBRARY_BASE_URL=<url-base>`. Confira a versão e o
hash em **Sobre o AppCifras**. Um APK gerado sem essas definições pode ficar
sem atualização oficial ou sem identificação do commit.

## Documentação

- [Orientações do projeto](AGENTS.md) e [princípios](docs/principios.md) — hierarquia e critérios permanentes.
- [Requisitos não funcionais](docs/requisitos-nao-funcionais.md) — plataforma, integridade e validação.
- [Questões abertas](docs/anotacoes.md) — decisões pendentes e referências de trabalho local.

- [Especificação funcional](docs/especificacao-funcional.md) — comportamento do app.
- [Roadmap](docs/roadmap-desenvolvimento.md) — entregas, pendências e prioridades.
- [Decisões do MVP](docs/decisoes-mvp.md) e [modelo de domínio](docs/modelo-dominio.md) — escopo e regras.
- [Manifesto oficial](docs/manifesto-biblioteca-oficial.md) e [guia de curadoria](tool/README-curadoria.md) — publicação e operação local.
