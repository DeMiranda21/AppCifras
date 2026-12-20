# AppCifras

Aplicativo Flutter para Android voltado à consulta de cifras e à preparação
de repertórios para ensaios e cultos. Músicas já disponíveis localmente podem
ser pesquisadas, abertas e organizadas em Listas de Culto offline. A
Biblioteca Oficial é atualizada por HTTPS, e o conteúdo musical é mantido em
ChordPro.

## Estado atual

O `main` inclui a H1a, base do contexto das Listas (`6fc5d11`), e a H1b,
resolução histórica de tom e inclusão em lote (`6799ed6`). A H1c foi
consolidada em `1ebe1f7`. Ela integra data, Ministrante e
tom por ocorrência na interface. A edição da Lista e o tom por item durante
o swipe foram validados manualmente no Galaxy A72 com o build
`6799ed6-dirty`. A H2 (`709525b`) mostra a última utilização por música,
o último tom por versão e o resumo da seleção em **Adicionar músicas**.
Os três comportamentos foram validados no Galaxy A72 com o build
`ead194d-dirty`.

A H3 acrescenta o **Histórico** por música, com filtro por Ministrante, em
**Listas de Culto** e na cifra aberta pela Biblioteca. Cada ocorrência permite
abrir a Lista de origem ou a cifra na versão e no tom registrados. A H4
combina busca, Energia, Tags e tempo desde a última utilização em **Adicionar
músicas**. Os filtros da H4 e os atalhos do Histórico foram validados no
Galaxy A72. A próxima etapa do roadmap é a auditoria completa do app.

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
`--dart-define=APPCIFRAS_LIBRARY_BASE_URL=<url-base>`.

## Documentação

- [Especificação funcional](docs/especificacao-funcional.md) — comportamento do app.
- [Roadmap](docs/roadmap-desenvolvimento.md) — entregas, pendências e prioridades.
- [Decisões do MVP](docs/decisoes-mvp.md) e [modelo de domínio](docs/modelo-dominio.md) — escopo e regras.
- [Manifesto oficial](docs/manifesto-biblioteca-oficial.md) e [guia de curadoria](tool/README-curadoria.md) — publicação e operação local.
