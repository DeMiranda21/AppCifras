import 'package:appcifras/aplicacao/casos_de_uso/editar_versao_musica.dart';
import 'package:appcifras/aplicacao/casos_de_uso/ciclo_vida_versoes_musicas.dart';

import 'dart:async';

import 'package:appcifras/aplicacao/casos_de_uso/musicas.dart';
import 'package:appcifras/aplicacao/casos_de_uso/listas_culto.dart';
import 'package:appcifras/aplicacao/casos_de_uso/tom_execucao.dart';
import 'package:appcifras/aplicacao/casos_de_uso/versoes_musicas.dart';
import 'package:appcifras/aplicacao/diagnostico/medicao_desempenho_visualizacao.dart';
import 'package:appcifras/aplicacao/portas/gerador_id_versao_musica.dart';
import 'package:appcifras/aplicacao/portas/repositorio_sincronizacao.dart';
import 'package:appcifras/aplicacao/portas/repositorio_tom_execucao.dart';
import 'package:appcifras/apresentacao/musica/contexto_navegacao_lista_culto.dart';
import 'package:appcifras/apresentacao/musica/controle_tela_ativa.dart';
import 'package:appcifras/apresentacao/musica/tela_visualizacao_musica.dart';
import 'package:appcifras/dominio/chordpro/documento_chordpro.dart';
import 'package:appcifras/dominio/entidades/musica.dart';
import 'package:appcifras/dominio/entidades/origem_sincronizada_versao.dart';
import 'package:appcifras/dominio/entidades/versao_musica.dart';
import 'package:appcifras/dominio/entidades/item_lista_culto.dart';
import 'package:appcifras/dominio/objetos_de_valor/id_item_lista_culto.dart';
import 'package:appcifras/dominio/objetos_de_valor/id_lista_culto.dart';
import 'package:appcifras/dominio/objetos_de_valor/id_musica.dart';
import 'package:appcifras/dominio/objetos_de_valor/id_versao_musica.dart';
import 'package:appcifras/dominio/objetos_de_valor/nota.dart';
import 'package:appcifras/dominio/objetos_de_valor/tom.dart';
import 'package:appcifras/dominio/repositorios/repositorio_musicas.dart';
import 'package:appcifras/dominio/repositorios/repositorio_listas_culto.dart';
import 'package:appcifras/dominio/repositorios/repositorio_versoes_musicas.dart';
import 'package:appcifras/dominio/servicos/parser_documento_chordpro.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

RenderPointerListener _listenerDaCifra(WidgetTester tester) {
  final areaDaCifra = find.byKey(const ValueKey('conteudo-cifra'));
  expect(areaDaCifra, findsOneWidget);
  final listener = tester.renderObject<RenderPointerListener>(areaDaCifra);
  expect(listener.hasSize, isTrue);
  expect(listener.size.isEmpty, isFalse);
  return listener;
}

Rect _retanguloInterativoDaCifra(WidgetTester tester) {
  final listener = _listenerDaCifra(tester);
  final retangulo = listener.localToGlobal(Offset.zero) & listener.size;
  expect(retangulo.width, greaterThan(0));
  expect(retangulo.height, greaterThan(0));
  return retangulo;
}

void _confirmarPontoInterativoDaCifra(WidgetTester tester, Offset ponto) {
  final listener = _listenerDaCifra(tester);
  final cadeia = tester.hitTestOnBinding(ponto).path;
  final cadeiaFormatada = cadeia
      .map((entrada) => entrada.target.runtimeType)
      .join(' -> ');
  expect(
    cadeia.any((entrada) => identical(entrada.target, listener)),
    isTrue,
    reason:
        'O ponto $ponto não atingiu o Listener da cifra. '
        'Retângulo: ${_retanguloInterativoDaCifra(tester)}. '
        'Cadeia: $cadeiaFormatada',
  );
}

void main() {
  final parser = ParserDocumentoChordPro();

  Tom tom(String valor) => parser
      .interpretar('{key: $valor}')
      .elementos
      .whereType<DiretivaTomChordPro>()
      .single
      .tom!;

  Musica musica(String conteudo) => Musica(
    id: IdMusica('musica-1'),
    documento: parser.interpretar(
      '{title: Grande é o Senhor}\n'
      '{artist: Exemplo}\n'
      '{key: C}\n'
      '{appcifras_schema: 1}\n'
      '{appcifras_id: musica-1}\n$conteudo',
    ),
  );

  Musica musicaComId(String id, String titulo, String conteudo) => Musica(
    id: IdMusica(id),
    documento: parser.interpretar(
      '{title: $titulo}\n'
      '{artist: Exemplo}\n'
      '{key: C}\n'
      '{appcifras_schema: 1}\n'
      '{appcifras_id: $id}\n$conteudo',
    ),
  );

  ContextoNavegacaoListaCulto contextoDaLista(
    List<Musica> musicas, {
    required int indiceAtual,
    List<Tom?>? tons,
  }) => ContextoNavegacaoListaCulto(
    idLista: IdListaCulto('lista-1'),
    itens: [
      for (var indice = 0; indice < musicas.length; indice += 1)
        ItemListaCulto(
          id: IdItemListaCulto('item-${indice + 1}'),
          idLista: IdListaCulto('lista-1'),
          idMusica: musicas[indice].id,
          posicao: indice,
          tom: tons?[indice],
        ),
    ],
    indiceAtual: indiceAtual,
  );

  Future<void> montarTelaComRepositorio(
    WidgetTester tester,
    RepositorioMusicas repositorio, {
    TextScaler? textScaler,
    RepositorioTomExecucao? repositorioTomExecucao,
    RepositorioVersoesMusicas? repositorioVersoes,
    RepositorioOrigensSincronizadas? repositorioOrigens,
    VoidCallback? aoAlterarBiblioteca,
    GeradorIdVersaoMusica? geradorIdVersao,
    ContextoNavegacaoListaCulto? contextoListaCulto,
    ControleTelaAtiva? controleTelaAtiva,
    MedicaoDesempenhoVisualizacao? medicaoDesempenho,
    AtualizarTomItemListaCulto? atualizarTomItemListaCulto,
  }) {
    final versoesEdicao =
        repositorioVersoes ??
        _RepositorioVersoesMemoria(
          repositorio is _RepositorioMemoria
              ? [repositorio.musica.versaoPrincipal]
              : [],
        );
    return tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(textScaler: textScaler ?? TextScaler.noScaling),
        child: MaterialApp(
          home: TelaVisualizacaoMusica(
            idMusica:
                contextoListaCulto?.itemAtual.idMusica ?? IdMusica('musica-1'),
            obterMusicaPorId: ObterMusicaPorId(repositorio),
            obterVersaoMusicaPorId: ObterVersaoMusicaPorId(versoesEdicao),
            definirVersaoPrincipal: DefinirVersaoPrincipal(versoesEdicao),
            aoAlterarBiblioteca: aoAlterarBiblioteca,
            listarVersoesMusica: repositorioVersoes == null
                ? null
                : ListarVersoesMusica(
                    repositorioVersoes,
                    origens: repositorioOrigens,
                  ),
            organizacaoVersoes: (
              renomear: RenomearVersaoMusica(
                versoesEdicao,
                origens: repositorioOrigens,
              ),
              arquivar: ArquivarVersaoMusica(versoesEdicao),
              restaurar: RestaurarVersaoMusica(versoesEdicao),
              excluir: ExcluirVersaoMusica(
                versoesEdicao,
                origens: repositorioOrigens,
              ),
            ),
            criarVersaoMusica:
                repositorioVersoes == null || geradorIdVersao == null
                ? null
                : CriarVersaoMusica(
                    repositorio: repositorioVersoes,
                    geradorId: geradorIdVersao,
                  ),
            editarVersaoMusica: EditarVersaoMusica(
              repositorio: versoesEdicao,
              repositorioMusicas: repositorio,
              criarVersao: CriarVersaoMusica(
                repositorio: versoesEdicao,
                geradorId:
                    geradorIdVersao ??
                    _GeradorIdVersaoFake(IdVersaoMusica('nova-edicao')),
              ),
              avaliarPolitica: AvaliarPoliticaEdicaoVersao(
                versoesEdicao,
                repositorioOrigens: repositorioOrigens,
              ),
              repositorioOrigens: repositorioOrigens,
            ),
            atualizarMusica: AtualizarMusica(
              repositorio: repositorio,
              parserDocumento: parser,
            ),
            excluirMusica: ExcluirMusica(repositorio),
            obterUltimoTomExecucao: repositorioTomExecucao == null
                ? null
                : ObterUltimoTomExecucao(repositorioTomExecucao),
            salvarUltimoTomExecucao: repositorioTomExecucao == null
                ? null
                : SalvarUltimoTomExecucao(repositorioTomExecucao),
            removerUltimoTomExecucao: repositorioTomExecucao == null
                ? null
                : RemoverUltimoTomExecucao(repositorioTomExecucao),
            contextoListaCulto: contextoListaCulto,
            atualizarTomItemListaCulto: atualizarTomItemListaCulto,
            medicaoDesempenho: medicaoDesempenho,
            controleTelaAtiva: controleTelaAtiva ?? _ControleTelaAtivaFake(),
          ),
        ),
      ),
    );
  }

  Future<void> montarTela(
    WidgetTester tester,
    Future<Musica?> Function(IdMusica) obter, {
    TextScaler? textScaler,
  }) {
    final repositorio = _RepositorioObterFake(obter);
    return montarTelaComRepositorio(
      tester,
      repositorio,
      textScaler: textScaler,
    );
  }

  testWidgets('mede abertura até o primeiro frame da cifra', (tester) async {
    final mensagens = <String>[];
    final original = musica('[C]Letra');
    final medicao = MedicaoDesempenhoVisualizacao.iniciar(
      origem: OrigemAberturaVisualizacao.biblioteca,
      registrar: mensagens.add,
    )!;

    await montarTelaComRepositorio(
      tester,
      _RepositorioMemoria(original),
      medicaoDesempenho: medicao,
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('conteudo-cifra')), findsOneWidget);
    expect(mensagens, hasLength(1));
    expect(mensagens.single, startsWith('[QX-02][Visualizacao]'));
    expect(mensagens.single, contains('origem=biblioteca'));
    expect(mensagens.single, contains('processamento_musical_ms='));
    expect(mensagens.single, contains('construcao_interface_ms='));
  });

  Future<void> aplicarPinca(
    WidgetTester tester, {
    required double fator,
  }) async {
    final retangulo = _retanguloInterativoDaCifra(tester);
    final centro = retangulo.center;
    final distanciaInicial = ((retangulo.width - 32) * 0.4)
        .clamp(80.0, 160.0)
        .toDouble();
    final primeiroPonto = centro - Offset(distanciaInicial / 2, 0);
    final segundoPonto = centro + Offset(distanciaInicial / 2, 0);
    _confirmarPontoInterativoDaCifra(tester, primeiroPonto);
    _confirmarPontoInterativoDaCifra(tester, segundoPonto);
    final primeiro = await tester.startGesture(primeiroPonto, pointer: 1);
    await tester.pump();
    final segundo = await tester.startGesture(segundoPonto, pointer: 2);
    await tester.pump();
    await segundo.moveBy(Offset(distanciaInicial * (fator - 1), 0));
    await tester.pump();
    await primeiro.up();
    await segundo.up();
    await tester.pump();
  }

  Future<void> arrastarCifra(WidgetTester tester, Offset deslocamento) async {
    final pontoInicial = _retanguloInterativoDaCifra(tester).center;
    _confirmarPontoInterativoDaCifra(tester, pontoInicial);
    final gesto = await tester.startGesture(pontoInicial);
    await tester.pump();
    await gesto.moveBy(deslocamento);
    await gesto.up();
    await tester.pump();
    await tester.pump();
  }

  Finder trechoDaLinha(int indice, String texto) => find.descendant(
    of: find.byKey(ValueKey('linha-$indice')),
    matching: find.text(texto),
  );

  double tamanhoDaFonte(WidgetTester tester, Finder texto) =>
      tester.widget<Text>(texto).style!.fontSize!;

  testWidgets('exibe carregamento enquanto obtém a música por ID', (
    tester,
  ) async {
    final carregamento = Completer<Musica?>();
    await montarTela(tester, (_) => carregamento.future);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    carregamento.complete(musica('Letra'));
    await tester.pump();
  });

  testWidgets('exibe título, artista e tom de execução original da música', (
    tester,
  ) async {
    await montarTela(tester, (_) async => musica('Letra'));
    await tester.pumpAndSettle();

    expect(find.text('Grande é o Senhor'), findsOneWidget);
    expect(find.text('Exemplo'), findsOneWidget);
    expect(find.text('Tom: C'), findsOneWidget);
    expect(find.text('Original: C'), findsNothing);
    expect(find.text('{title: Grande é o Senhor}'), findsNothing);
    expect(find.text('{appcifras_id: musica-1}'), findsNothing);
  });

  testWidgets('troca versões recuperando conteúdo e último tom próprios', (
    tester,
  ) async {
    VersaoMusica versao({
      required String id,
      required String nome,
      required String tom,
      required String conteudo,
      required bool principal,
    }) => VersaoMusica(
      id: IdVersaoMusica(id),
      idMusica: IdMusica('musica-1'),
      nome: nome,
      documento: parser.interpretar(
        '{title: Santo Pra Sempre}\n'
        '{artist: Bethel Music}\n'
        '{key: $tom}\n'
        '{appcifras_schema: 1}\n'
        '{appcifras_id: musica-1}\n'
        '$conteudo',
      ),
      principal: principal,
      arquivada: false,
    );

    final principal = versao(
      id: 'principal',
      nome: 'Principal',
      tom: 'C',
      conteudo: '[C]Conteúdo principal',
      principal: true,
    );
    final igrejaA = versao(
      id: 'igreja-a',
      nome: 'Igreja A',
      tom: 'D',
      conteudo: '[D]Conteúdo Igreja A',
      principal: false,
    );
    final catalogo = Musica(
      id: IdMusica('musica-1'),
      titulo: 'Santo Pra Sempre',
      artista: 'Bethel Music',
      versaoPrincipal: principal,
    );
    final repositorioVersoes = _RepositorioVersoesMemoria([principal, igrejaA]);
    final repositorioTons = _RepositorioTomExecucaoFake()
      .._tons[principal.id] = parser
          .interpretar('{key: E}')
          .elementos
          .whereType<DiretivaTomChordPro>()
          .single
          .tom!
      .._tons[igrejaA.id] = parser
          .interpretar('{key: F}')
          .elementos
          .whereType<DiretivaTomChordPro>()
          .single
          .tom!;

    await montarTelaComRepositorio(
      tester,
      _RepositorioMemoria(catalogo),
      repositorioVersoes: repositorioVersoes,
      repositorioTomExecucao: repositorioTons,
    );
    await tester.pumpAndSettle();

    expect(find.text('Versão: Principal (Principal)'), findsOneWidget);
    expect(find.text('Tom: E'), findsOneWidget);
    expect(find.text('Conteúdo principal'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('seletor-versoes-musica')));
    await tester.pumpAndSettle();
    expect(find.text('Igreja A'), findsOneWidget);
    expect(find.text('Principal'), findsWidgets);
    await tester.tap(find.byKey(const ValueKey('selecionar-versao-igreja-a')));
    await tester.pumpAndSettle();

    expect(find.text('Versão: Igreja A'), findsOneWidget);
    expect(find.text('Tom: F'), findsOneWidget);
    expect(find.text('Conteúdo Igreja A'), findsOneWidget);
    expect(
      repositorioVersoes.versoes.singleWhere((versao) => versao.principal),
      principal,
    );
  });

  testWidgets('cria versão a partir da atual sem herdar último tom', (
    tester,
  ) async {
    final principal = Musica(
      id: IdMusica('musica-1'),
      documento: parser.interpretar(
        '{title: Grande é o Senhor}\n'
        '{artist: Exemplo}\n'
        '{key: C}\n'
        '{appcifras_schema: 1}\n'
        '{appcifras_id: musica-1}\n'
        '[C]Conteúdo original',
      ),
    ).versaoPrincipal;
    final catalogo = Musica(
      id: IdMusica('musica-1'),
      titulo: 'Grande é o Senhor',
      artista: 'Exemplo',
      versaoPrincipal: principal,
    );
    final repositorioVersoes = _RepositorioVersoesMemoria([principal]);
    final repositorioTons = _RepositorioTomExecucaoFake()
      .._tons[principal.id] = parser
          .interpretar('{key: E}')
          .elementos
          .whereType<DiretivaTomChordPro>()
          .single
          .tom!;

    await montarTelaComRepositorio(
      tester,
      _RepositorioMemoria(catalogo),
      repositorioVersoes: repositorioVersoes,
      repositorioTomExecucao: repositorioTons,
      geradorIdVersao: _GeradorIdVersaoFake(IdVersaoMusica('simplificada')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('seletor-versoes-musica')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('criar-versao-musica')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), ' Simplificada ');
    await tester.tap(find.text('Criar'));
    await tester.pumpAndSettle();

    expect(find.text('Versão: Simplificada'), findsOneWidget);
    expect(find.text('Tom: C'), findsOneWidget);
    expect(find.text('Conteúdo original'), findsOneWidget);
    expect(repositorioVersoes.versoes, hasLength(2));
    expect(
      repositorioVersoes.versoes.last.documento.conteudoOriginal,
      principal.documento.conteudoOriginal,
    );
    expect(repositorioVersoes.versoes.last.principal, isFalse);
    expect(repositorioVersoes.versoes.first.principal, isTrue);
  });

  testWidgets('mantém a versão registrada pela Lista sem mostrar seletor', (
    tester,
  ) async {
    final principal = musica('[C]Principal').versaoPrincipal;
    final alternativa = VersaoMusica(
      id: IdVersaoMusica('alternativa'),
      idMusica: principal.idMusica,
      nome: 'Igreja A',
      documento: parser.interpretar(
        '{title: Grande é o Senhor}\n'
        '{artist: Exemplo}\n'
        '{key: D}\n'
        '{appcifras_schema: 1}\n'
        '{appcifras_id: musica-1}\n'
        '[D]Alternativa',
      ),
      principal: false,
      arquivada: false,
    );
    final catalogo = Musica(
      id: principal.idMusica,
      titulo: 'Grande é o Senhor',
      artista: 'Exemplo',
      versaoPrincipal: principal,
    );
    final contexto = ContextoNavegacaoListaCulto(
      idLista: IdListaCulto('lista-1'),
      itens: [
        ItemListaCulto(
          id: IdItemListaCulto('item-1'),
          idLista: IdListaCulto('lista-1'),
          idMusica: catalogo.id,
          idVersaoMusica: alternativa.id,
          posicao: 0,
        ),
      ],
      indiceAtual: 0,
    );

    final repoVersoes = _RepositorioVersoesMemoria([principal, alternativa])
      ..usadas.add(alternativa.id);
    await montarTelaComRepositorio(
      tester,
      _RepositorioMemoria(catalogo),
      repositorioVersoes: repoVersoes,
      contextoListaCulto: contexto,
    );
    await tester.pumpAndSettle();

    expect(find.text('Versão: Igreja A'), findsOneWidget);
    expect(find.text('Alternativa'), findsOneWidget);
    expect(find.byKey(const ValueKey('seletor-versoes-musica')), findsNothing);
    await tester.tap(find.byTooltip('Editar música'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextFormField>(find.byType(TextFormField).at(2))
          .controller!
          .text,
      'D',
    );
    await tester.tap(find.text('ChordPro avançado'));
    await tester.pump();
    final conteudo = find.byType(TextFormField).last;
    expect(
      tester.widget<TextFormField>(conteudo).controller!.text,
      contains('[D]Alternativa'),
    );
    expect(
      tester.widget<TextFormField>(conteudo).controller!.text,
      isNot(contains('[C]Principal')),
    );
    await tester.enterText(find.byType(TextFormField).at(2), 'E');
    await tester.ensureVisible(find.text('Salvar alterações'));
    await tester.tap(find.text('Salvar alterações'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(
      find.byKey(const ValueKey('nome-nova-versao-edicao')),
      'Nova da Lista',
    );
    await tester.pump();
    await tester.tap(find.text('Salvar versão'));
    await tester.pumpAndSettle();
    expect(find.text('Versão: Igreja A'), findsOneWidget);
    expect(find.text('Tom: D'), findsOneWidget);
    expect(contexto.itemAtual.idVersaoMusica, alternativa.id);
    expect(repoVersoes.versoes.length, 3);
    expect(
      repoVersoes.versoes[1].documento.conteudoOriginal,
      alternativa.documento.conteudoOriginal,
    );
  });

  testWidgets('exibe linha somente com letra', (tester) async {
    await montarTela(tester, (_) async => musica('Somente letra'));
    await tester.pumpAndSettle();

    expect(find.text('Somente letra'), findsOneWidget);
  });

  testWidgets('não cria faixa de letra vazia em linha instrumental', (
    tester,
  ) async {
    await montarTela(tester, (_) async => musica('[Am7] [F] [G]'));
    await tester.pumpAndSettle();

    final linhaMusical = find.byKey(const ValueKey('linha-0'));
    final textos = tester
        .widgetList<Text>(
          find.descendant(of: linhaMusical, matching: find.byType(Text)),
        )
        .map((texto) => texto.data)
        .toList();

    expect(textos, ['Am7', 'F', 'G']);
  });

  testWidgets('associa um acorde ao trecho de letra subsequente', (
    tester,
  ) async {
    await montarTela(tester, (_) async => musica('[G]Grande é o Senhor'));
    await tester.pumpAndSettle();

    final linhaMusical = find.byKey(const ValueKey('linha-0'));
    expect(linhaMusical, findsOneWidget);
    expect(
      find.descendant(of: linhaMusical, matching: find.text('G')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: linhaMusical,
        matching: find.text('Grande é o Senhor'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('exibe múltiplos acordes e seus trechos subsequentes', (
    tester,
  ) async {
    await montarTela(tester, (_) async => musica('[C]Digno de lou[D]vor'));
    await tester.pumpAndSettle();

    expect(find.text('C'), findsOneWidget);
    expect(find.text('Digno de lou'), findsOneWidget);
    expect(find.text('D'), findsOneWidget);
    expect(find.text('vor'), findsOneWidget);
  });

  testWidgets(
    'quebra linha longa entre unidades sem cortar acordes em tela estreita',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(240, 600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await montarTela(
        tester,
        (_) async =>
            musica('Tua [B11/D#]misericórdia é pra [D2(6)]sempre [A9/C#]'),
      );
      await tester.pumpAndSettle();

      final a9 = tester.getRect(find.text('A9/C#'));
      final b11 = tester.getRect(find.text('B11/D#'));
      final d2 = tester.getRect(find.text('D2(6)'));
      expect(a9.right, lessThanOrEqualTo(240));
      expect(b11.right, lessThanOrEqualTo(240));
      expect(d2.right, lessThanOrEqualTo(240));
      expect(d2.top, greaterThan(b11.top));
      expect(a9.top, d2.top);
      expect(find.byType(SingleChildScrollView), findsNothing);
    },
  );

  testWidgets('reflow instrumental não recria faixas de letra vazias', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(240, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await montarTela(
      tester,
      (_) async => musica('[Am7] [F] [G] [C] [Dm7] [E7]'),
    );
    await tester.pumpAndSettle();

    final linhaMusical = find.byKey(const ValueKey('linha-0'));
    expect(
      find.descendant(
        of: linhaMusical,
        matching: find.byKey(const ValueKey('fragmento-1')),
      ),
      findsOneWidget,
    );
    final textos = tester.widgetList<Text>(
      find.descendant(of: linhaMusical, matching: find.byType(Text)),
    );
    expect(
      textos.every((texto) => texto.data?.trim().isNotEmpty ?? false),
      isTrue,
    );
  });

  testWidgets('permite quebra interna da letra em unidade maior que a tela', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(280, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await montarTela(
      tester,
      (_) async => musica(
        '[Cmaj7(#11)/G#]uma frase de letra excepcionalmente longa sem outro acorde',
      ),
    );
    await tester.pumpAndSettle();

    final unidade = tester.getRect(find.byKey(const ValueKey('fragmento-0')));
    expect(unidade.right, lessThanOrEqualTo(280));
    expect(unidade.height, greaterThan(32));
    expect(tester.takeException(), isNull);
  });

  testWidgets('recalcula a composição com escala textual maior', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(425, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await montarTela(
      tester,
      (_) async =>
          musica('Tua [B11/D#]misericórdia é pra [D2(6)]sempre [A9/C#]'),
      textScaler: const TextScaler.linear(1.4),
    );
    await tester.pumpAndSettle();

    for (final acorde in ['B11/D#', 'D2(6)', 'A9/C#']) {
      final rect = tester.getRect(find.text(acorde));
      expect(rect.right, lessThanOrEqualTo(425));
      expect(rect.height, greaterThan(0));
    }
  });

  testWidgets('aumenta, diminui e redefine o tamanho da cifra por pinça', (
    tester,
  ) async {
    await montarTela(tester, (_) async => musica('[C]Letra'));
    await tester.pumpAndSettle();
    final tamanhoPadrao = tamanhoDaFonte(tester, find.text('Letra'));

    await aplicarPinca(tester, fator: 1.5);
    final tamanhoMaior = tamanhoDaFonte(tester, find.text('Letra'));
    expect(tamanhoMaior, greaterThan(tamanhoPadrao));
    expect(tamanhoMaior, lessThanOrEqualTo(tamanhoPadrao * 1.8));

    await tester.tap(find.byTooltip('Redefinir tamanho da cifra'));
    await tester.pump();
    expect(tamanhoDaFonte(tester, find.text('Letra')), tamanhoPadrao);

    await aplicarPinca(tester, fator: 0.5);
    final tamanhoMenor = tamanhoDaFonte(tester, find.text('Letra'));
    expect(tamanhoMenor, lessThan(tamanhoPadrao));
    expect(tamanhoMenor, greaterThanOrEqualTo(tamanhoPadrao * 0.75));
  });

  testWidgets('mantém reflow e rolagem vertical após ampliar a cifra', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(240, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await montarTela(
      tester,
      (_) async =>
          musica('Tua [B11/D#]misericórdia é pra [D2(6)]sempre [A9/C#]'),
    );
    await tester.pumpAndSettle();

    await aplicarPinca(tester, fator: 1.5);

    for (final acorde in ['B11/D#', 'D2(6)', 'A9/C#']) {
      expect(tester.getRect(find.text(acorde)).right, lessThanOrEqualTo(240));
    }
    expect(find.byType(ListView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('mantém rolagem vertical de um dedo disponível', (tester) async {
    final conteudo = List.generate(40, (_) => '[C]Letra').join('\n');
    await montarTela(tester, (_) async => musica(conteudo));
    await tester.pumpAndSettle();

    await arrastarCifra(tester, const Offset(0, -240));
    await tester.pump();

    final scrollable = tester.state<ScrollableState>(find.byType(Scrollable));
    expect(scrollable.position.pixels, greaterThan(0));
  });

  testWidgets('preserva linha vazia', (tester) async {
    await montarTela(
      tester,
      (_) async => musica('Primeira linha\n\nÚltima linha'),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('linha-vazia')), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const ValueKey('linha-vazia'))).height,
      greaterThan(0),
    );
  });

  testWidgets('trata linha com whitespace como linha vazia literal', (
    tester,
  ) async {
    await montarTela(
      tester,
      (_) async => musica('Primeira linha\n \nSegunda linha\n\nÚltima linha'),
    );
    await tester.pumpAndSettle();

    final separadores = tester
        .widgetList<SizedBox>(find.byKey(const ValueKey('linha-vazia')))
        .toList();
    expect(separadores, hasLength(2));
    expect(separadores[0].height, separadores[1].height);
  });

  testWidgets('condensa vazios separados somente por diretiva invisível', (
    tester,
  ) async {
    await montarTela(
      tester,
      (_) async => musica(
        'Primeira linha\n\n{comment: [Primeira Parte]}\n \nÚltima linha',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('linha-vazia')), findsOneWidget);
    expect(find.text('{comment: [Primeira Parte]}'), findsNothing);
  });

  testWidgets('preserva múltiplas linhas vazias sem diretiva entre elas', (
    tester,
  ) async {
    await montarTela(
      tester,
      (_) async => musica('Primeira linha\n\n\nÚltima linha'),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('linha-vazia')), findsNWidgets(2));
  });

  testWidgets('linhas musicais consecutivas não criam separador vazio', (
    tester,
  ) async {
    await montarTela(tester, (_) async => musica('[C]Primeira\n[D]Segunda'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('linha-vazia')), findsNothing);
    expect(find.byKey(const ValueKey('linha-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('linha-1')), findsOneWidget);
  });

  testWidgets('fragmento real não acumula separadores ao redor da seção', (
    tester,
  ) async {
    await montarTela(
      tester,
      (_) async => musica(
        '[Am7] [F] [G]\n'
        '[Am7] [F] [G]\n'
        '\n'
        '{comment: [Primeira Parte]}\n'
        ' \n'
        '[Am7]   Ao [F]erguermos as [G]mãos pra...',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('linha-vazia')), findsOneWidget);
    expect(find.text('Am7'), findsNWidgets(3));
    expect(find.textContaining('Ao '), findsOneWidget);
    expect(find.text('erguermos as '), findsOneWidget);
    expect(find.text('mãos pra...'), findsOneWidget);
  });

  testWidgets('preserva acorde não interpretável como texto do acorde', (
    tester,
  ) async {
    await montarTela(tester, (_) async => musica('[H7]Texto'));
    await tester.pumpAndSettle();

    expect(find.text('H7'), findsOneWidget);
    expect(find.text('Texto'), findsOneWidget);
  });

  testWidgets('mantém acorde interpretável com a aparência normal', (
    tester,
  ) async {
    await montarTela(tester, (_) async => musica('[C]Texto'));
    await tester.pumpAndSettle();

    final linha = find.byKey(const ValueKey('linha-0'));
    final acorde = tester.widget<Text>(
      find.descendant(of: linha, matching: find.text('C')),
    );

    expect(
      acorde.style?.color,
      Theme.of(tester.element(linha)).colorScheme.primary,
    );
  });

  testWidgets('destaca acorde não interpretável sem alterar seu texto', (
    tester,
  ) async {
    await montarTela(tester, (_) async => musica('[H7]Texto'));
    await tester.pumpAndSettle();

    final linha = find.byKey(const ValueKey('linha-0'));
    final acorde = tester.widget<Text>(
      find.descendant(of: linha, matching: find.text('H7')),
    );

    expect(find.text('H7'), findsOneWidget);
    expect(
      acorde.style?.color,
      Theme.of(tester.element(linha)).colorScheme.error,
    );
  });

  testWidgets('preserva conteúdo de linha não interpretada', (tester) async {
    await montarTela(tester, (_) async => musica('{linha quebrada'));
    await tester.pumpAndSettle();

    expect(find.text('{linha quebrada'), findsOneWidget);
  });

  testWidgets('exibe erro quando não consegue obter a música', (tester) async {
    await montarTela(tester, (_) => Future.error(StateError('falha')));
    await tester.pumpAndSettle();

    expect(find.text('Não foi possível carregar a música'), findsOneWidget);
  });

  testWidgets('altera o tom temporariamente com os controles de semitom', (
    tester,
  ) async {
    final original = musica('[C]Letra');
    final conteudoOriginal = original.documento.conteudoOriginal;
    final repositorio = _RepositorioObterFake((_) async => original);
    await montarTelaComRepositorio(tester, repositorio);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Aumentar tom'));
    await tester.pumpAndSettle();

    expect(find.text('Tom: C#'), findsOneWidget);
    expect(find.text('Original: C'), findsOneWidget);
    expect(find.text('C#'), findsOneWidget);
    expect(repositorio.atualizacoes, 0);
    expect(original.documento.conteudoOriginal, conteudoOriginal);
    expect(original.tomOriginal.notaFundamental, const Nota(nome: NomeNota.c));

    await tester.tap(find.byTooltip('Diminuir tom'));
    await tester.pumpAndSettle();

    expect(find.text('Tom: C'), findsOneWidget);
    expect(find.text('Original: C'), findsNothing);
    expect(find.text('C'), findsOneWidget);
    expect(repositorio.atualizacoes, 0);
  });

  testWidgets('mantém o zoom após transpor a música', (tester) async {
    await montarTela(tester, (_) async => musica('[C]Letra'));
    await tester.pumpAndSettle();
    await aplicarPinca(tester, fator: 1.5);
    final tamanhoAmpliado = tamanhoDaFonte(tester, find.text('Letra'));

    await tester.tap(find.byTooltip('Aumentar tom'));
    await tester.pumpAndSettle();

    expect(find.text('Tom: C#'), findsOneWidget);
    expect(tamanhoDaFonte(tester, find.text('Letra')), tamanhoAmpliado);
  });

  testWidgets('percorre o ciclo cromático e retorna ao tom original', (
    tester,
  ) async {
    await montarTela(tester, (_) async => musica('[C]Letra'));
    await tester.pumpAndSettle();

    for (var indice = 0; indice < 12; indice += 1) {
      await tester.tap(find.byTooltip('Aumentar tom'));
      await tester.pump();
    }
    await tester.pumpAndSettle();

    expect(find.text('Tom: C'), findsOneWidget);
    expect(find.text('Original: C'), findsNothing);
    expect(find.text('C'), findsOneWidget);
  });

  testWidgets('bloqueia transposição insegura sem alterar a cifra', (
    tester,
  ) async {
    await montarTela(tester, (_) async => musica('[C]Letra [H7]Preservado'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Aumentar tom'));
    await tester.pumpAndSettle();

    expect(find.text('Tom: C'), findsOneWidget);
    expect(find.text('C'), findsOneWidget);
    expect(find.text('H7'), findsOneWidget);
    expect(
      find.textContaining(
        'Não foi possível alterar o tom. Revise os acordes destacados na cifra',
      ),
      findsOneWidget,
    );
    expect(find.text('1 trecho impede a transposição.'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('revisar-problema-transposicao')),
      findsOneWidget,
    );
  });

  testWidgets('abre a edição posicionada no primeiro acorde problemático', (
    tester,
  ) async {
    await montarTela(tester, (_) async => musica('[C]Letra [H7]Preservado'));
    await tester.pumpAndSettle();

    final revisar = find.byKey(const ValueKey('revisar-problema-transposicao'));
    await tester.ensureVisible(revisar);
    await tester.tap(revisar);
    await tester.pumpAndSettle();

    expect(find.text('Editar música'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('modo-editor-musica')),
        matching: find.text('ChordPro avançado'),
      ),
    );
    await tester.pump();
    final campoConteudo = find.byKey(const ValueKey('conteudo-edicao'));
    final editor = tester.widget<EditableText>(
      find.descendant(of: campoConteudo, matching: find.byType(EditableText)),
    );
    expect(editor.controller.text, contains('[H7]Preservado'));
    expect(editor.controller.selection.baseOffset, greaterThan(0));
  });

  testWidgets('informa todos os trechos que impedem a transposição', (
    tester,
  ) async {
    await montarTela(tester, (_) async => musica('[H7]Primeiro [X]Segundo'));
    await tester.pumpAndSettle();

    expect(find.text('2 trechos impedem a transposição.'), findsOneWidget);
    expect(find.text('H7'), findsOneWidget);
    expect(find.text('X'), findsOneWidget);
  });

  testWidgets('mantém revisão de acorde inválido acessível após zoom', (
    tester,
  ) async {
    await montarTela(tester, (_) async => musica('[H7]Texto'));
    await tester.pumpAndSettle();
    await aplicarPinca(tester, fator: 1.5);

    expect(find.text('H7'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('revisar-problema-transposicao')),
      findsOneWidget,
    );
  });

  testWidgets('navega por swipe e atualiza o indicador da Lista de Culto', (
    tester,
  ) async {
    final musicas = [
      musicaComId('musica-1', 'Primeira', '[C]Primeira letra'),
      musicaComId('musica-2', 'Segunda', '[C]Segunda letra'),
      musicaComId('musica-3', 'Terceira', '[C]Terceira letra'),
    ];
    await montarTelaComRepositorio(
      tester,
      _RepositorioColecao(musicas),
      contextoListaCulto: contextoDaLista(musicas, indiceAtual: 1),
    );
    await tester.pumpAndSettle();

    expect(find.text('Segunda'), findsOneWidget);
    expect(find.text('2 de 3'), findsOneWidget);

    await arrastarCifra(tester, const Offset(-160, 0));
    expect(find.text('Terceira'), findsOneWidget);
    expect(find.text('3 de 3'), findsOneWidget);

    await arrastarCifra(tester, const Offset(160, 0));
    expect(find.text('Segunda'), findsOneWidget);
    expect(find.text('2 de 3'), findsOneWidget);

    await arrastarCifra(tester, const Offset(160, 0));
    expect(find.text('Primeira'), findsOneWidget);
    expect(find.text('1 de 3'), findsOneWidget);
    expect(find.text('Anterior'), findsNothing);
    expect(find.text('Próxima'), findsNothing);
  });

  testWidgets('respeita os limites da Lista de Culto ao arrastar', (
    tester,
  ) async {
    final musicas = [
      musicaComId('musica-1', 'Primeira', '[C]Primeira letra'),
      musicaComId('musica-2', 'Segunda', '[C]Segunda letra'),
      musicaComId('musica-3', 'Terceira', '[C]Terceira letra'),
    ];
    await montarTelaComRepositorio(
      tester,
      _RepositorioColecao(musicas),
      contextoListaCulto: contextoDaLista(musicas, indiceAtual: 0),
    );
    await tester.pumpAndSettle();

    await arrastarCifra(tester, const Offset(160, 0));
    expect(find.text('Primeira'), findsOneWidget);
    expect(find.text('1 de 3'), findsOneWidget);

    await arrastarCifra(tester, const Offset(-160, 0));
    await arrastarCifra(tester, const Offset(-160, 0));
    expect(find.text('Terceira'), findsOneWidget);
    expect(find.text('3 de 3'), findsOneWidget);

    await arrastarCifra(tester, const Offset(-160, 0));
    expect(find.text('Terceira'), findsOneWidget);
    expect(find.text('3 de 3'), findsOneWidget);
  });

  testWidgets('não navega por swipe quando aberta fora da Lista de Culto', (
    tester,
  ) async {
    await montarTela(tester, (_) async => musica('[C]Letra da biblioteca'));
    await tester.pumpAndSettle();

    await arrastarCifra(tester, const Offset(-160, 0));

    expect(find.text('Letra da biblioteca'), findsOneWidget);
    expect(find.byKey(const ValueKey('navegacao-lista-posicao')), findsNothing);
  });

  testWidgets('mantém rolagem vertical e ignora gesto de pinça na navegação', (
    tester,
  ) async {
    final musicas = [
      musicaComId(
        'musica-1',
        'Primeira',
        List.generate(40, (_) => '[C]Primeira letra').join('\n'),
      ),
      musicaComId('musica-2', 'Segunda', '[C]Segunda letra'),
    ];
    await montarTelaComRepositorio(
      tester,
      _RepositorioColecao(musicas),
      contextoListaCulto: contextoDaLista(musicas, indiceAtual: 0),
    );
    await tester.pumpAndSettle();

    await arrastarCifra(tester, const Offset(20, -180));
    final scrollable = tester.state<ScrollableState>(find.byType(Scrollable));
    expect(scrollable.position.pixels, greaterThan(0));
    expect(find.text('1 de 2'), findsOneWidget);

    await aplicarPinca(tester, fator: 1.5);
    expect(find.text('1 de 2'), findsOneWidget);
  });

  testWidgets('mantém zoom e reinicia a rolagem ao navegar por swipe', (
    tester,
  ) async {
    final musicas = [
      musicaComId(
        'musica-1',
        'Primeira',
        List.generate(40, (_) => '[C]Primeira letra').join('\n'),
      ),
      musicaComId('musica-2', 'Segunda', '[C]Segunda letra'),
    ];
    await montarTelaComRepositorio(
      tester,
      _RepositorioColecao(musicas),
      contextoListaCulto: contextoDaLista(musicas, indiceAtual: 0),
    );
    await tester.pumpAndSettle();
    await aplicarPinca(tester, fator: 1.5);
    final tamanhoAmpliado = tamanhoDaFonte(
      tester,
      trechoDaLinha(0, 'Primeira letra'),
    );

    await arrastarCifra(tester, const Offset(0, -180));
    expect(
      tester.state<ScrollableState>(find.byType(Scrollable)).position.pixels,
      greaterThan(0),
    );

    await arrastarCifra(tester, const Offset(-160, 0));
    expect(
      tamanhoDaFonte(tester, trechoDaLinha(0, 'Segunda letra')),
      tamanhoAmpliado,
    );
    expect(
      tester.state<ScrollableState>(find.byType(Scrollable)).position.pixels,
      0,
    );
  });

  testWidgets('reabre a visualização no tom original', (tester) async {
    final repositorio = _RepositorioObterFake((_) async => musica('[C]Letra'));
    final preferencias = _RepositorioTomExecucaoFake();
    await montarTelaComRepositorio(
      tester,
      repositorio,
      repositorioTomExecucao: preferencias,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Aumentar tom'));
    await tester.pumpAndSettle();
    expect(find.text('Tom: C#'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();

    await montarTelaComRepositorio(
      tester,
      repositorio,
      repositorioTomExecucao: preferencias,
    );
    await tester.pumpAndSettle();

    expect(find.text('Tom: C#'), findsOneWidget);
    expect(find.text('Original: C'), findsOneWidget);
  });

  testWidgets(
    'Lista usa o tom persistido do item sem consultar preferência global',
    (tester) async {
      final original = musica('[C]Letra');
      final preferencias = _RepositorioTomExecucaoFake()
        .._tons[original.versaoPrincipal.id] = tom('G');
      final contexto = contextoDaLista(
        [original],
        indiceAtual: 0,
        tons: [tom('E')],
      );

      await montarTelaComRepositorio(
        tester,
        _RepositorioMemoria(original),
        repositorioTomExecucao: preferencias,
        contextoListaCulto: contexto,
      );
      await tester.pumpAndSettle();

      expect(find.text('Tom: E'), findsOneWidget);
      expect(preferencias.obtencoes, 0);
      expect(preferencias.salvamentos, 0);
    },
  );

  testWidgets('salvar tom pendente preserva o item aberto após swipe', (
    tester,
  ) async {
    final primeira = musicaComId('musica-1', 'Primeira', '[C]Letra inicial');
    final segunda = musicaComId('musica-2', 'Segunda', '[C]Letra seguinte');
    final contexto = contextoDaLista(
      [primeira, segunda],
      indiceAtual: 0,
      tons: [tom('E'), tom('G')],
    );
    final concluir = Completer<void>();
    final listas = _RepositorioListasTomFake(contexto.itens)
      ..gravacaoPendente = concluir.future;
    await montarTelaComRepositorio(
      tester,
      _RepositorioColecao([primeira, segunda]),
      contextoListaCulto: contexto,
      atualizarTomItemListaCulto: AtualizarTomItemListaCulto(listas),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Aumentar tom'));
    await tester.pumpAndSettle();
    expect(listas.itens.first.tom, tom('E'));
    await arrastarCifra(tester, const Offset(-160, 0));
    expect(find.text('2 de 2'), findsOneWidget);
    expect(find.text('Tom: G'), findsOneWidget);

    concluir.complete();
    await tester.pumpAndSettle();
    expect(find.text('2 de 2'), findsOneWidget);
    expect(find.text('Letra seguinte'), findsOneWidget);
    expect(find.text('Tom: G'), findsOneWidget);

    await arrastarCifra(tester, const Offset(160, 0));
    expect(find.text('1 de 2'), findsOneWidget);
    expect(find.text('Tom: F'), findsOneWidget);
    expect(listas.itens.map((item) => item.tom), [tom('F'), tom('G')]);
  });

  testWidgets(
    'item legado usa fallback temporário e primeira alteração fica só na Lista',
    (tester) async {
      final primeira = musicaComId('musica-1', 'Primeira', '[C]Primeira');
      final segunda = musicaComId('musica-2', 'Segunda', '[C]Segunda');
      final contexto = contextoDaLista(
        [primeira, segunda],
        indiceAtual: 0,
        tons: [null, tom('D')],
      );
      final listas = _RepositorioListasTomFake(contexto.itens);
      final preferencias = _RepositorioTomExecucaoFake()
        .._tons[primeira.versaoPrincipal.id] = tom('G');

      await montarTelaComRepositorio(
        tester,
        _RepositorioColecao([primeira, segunda]),
        repositorioTomExecucao: preferencias,
        contextoListaCulto: contexto,
        atualizarTomItemListaCulto: AtualizarTomItemListaCulto(listas),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tom: G'), findsOneWidget);
      expect(listas.itens.first.tom, isNull);
      await tester.tap(find.byTooltip('Aumentar tom'));
      await tester.pumpAndSettle();

      expect(find.text('Tom: G#'), findsOneWidget);
      expect(listas.itens.first.tom, tom('G#'));
      expect(preferencias._tons[primeira.versaoPrincipal.id], tom('G'));
      expect(preferencias.salvamentos, 0);

      await arrastarCifra(tester, const Offset(-160, 0));
      expect(find.text('Tom: D'), findsOneWidget);
      await arrastarCifra(tester, const Offset(160, 0));
      expect(find.text('Tom: G#'), findsOneWidget);
      expect(preferencias.obtencoes, 1);
    },
  );

  testWidgets(
    'item legado sem preferência global usa o tom original sem persistir',
    (tester) async {
      final original = musica('[C]Letra');
      final contexto = contextoDaLista(
        [original],
        indiceAtual: 0,
        tons: [null],
      );
      final listas = _RepositorioListasTomFake(contexto.itens);

      await montarTelaComRepositorio(
        tester,
        _RepositorioMemoria(original),
        repositorioTomExecucao: _RepositorioTomExecucaoFake(),
        contextoListaCulto: contexto,
        atualizarTomItemListaCulto: AtualizarTomItemListaCulto(listas),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tom: C'), findsOneWidget);
      expect(listas.itens.single.tom, isNull);
    },
  );

  group('organização de versões', () {
    late Musica original;
    late _RepositorioVersoesMemoria versoes;
    late VersaoMusica pessoal;

    setUp(() {
      original = musica('[C]Original');
      pessoal = VersaoMusica(
        id: IdVersaoMusica('pessoal'),
        idMusica: original.id,
        nome: 'Ensaio',
        documento: parser.interpretar(
          '{title: Grande é o Senhor}\n{artist: Exemplo}\n{key: D}\n[D]Alternativa',
        ),
        principal: false,
        arquivada: false,
      );
      versoes = _RepositorioVersoesMemoria([original.versaoPrincipal, pessoal]);
    });

    Future<void> tocar(WidgetTester tester, Finder alvo) async {
      await tester.ensureVisible(alvo);
      await tester.tap(alvo);
      await tester.pumpAndSettle();
    }

    Future<void> abrir(WidgetTester tester) =>
        tocar(tester, find.byKey(const ValueKey('seletor-versoes-musica')));

    Future<void> montar(WidgetTester tester) async {
      await montarTelaComRepositorio(
        tester,
        _RepositorioMemoria(original),
        repositorioVersoes: versoes,
        repositorioOrigens: _OrigemOficial(original.versaoPrincipal.id),
      );
      await tester.pumpAndSettle();
      await abrir(tester);
      expect(find.text('Biblioteca Oficial · Principal'), findsOneWidget);
      expect(
        find.byKey(
          ValueKey('acoes-versao-${original.versaoPrincipal.id.valor}'),
        ),
        findsNothing,
      );
      await tocar(tester, find.text('Ensaio'));
    }

    Future<void> menu(WidgetTester tester) =>
        tocar(tester, find.byKey(const ValueKey('acoes-versao-pessoal')));

    testWidgets('renomeia a aberta, preserva o ID e rejeita espaços', (
      tester,
    ) async {
      await montar(tester);
      await abrir(tester);
      expect(find.text('Pessoal'), findsOneWidget);
      await menu(tester);
      await tocar(tester, find.text('Renomear'));
      await tester.enterText(find.byType(TextFormField), '   ');
      await tester.pump();
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Salvar'))
            .onPressed,
        isNull,
      );
      await tester.enterText(find.byType(TextFormField), '  Acústica  ');
      await tester.pump();
      await tocar(tester, find.text('Salvar'));
      expect(find.text('Versão: Acústica'), findsOneWidget);
      expect(versoes.versoes.last.id, pessoal.id);
      expect(find.text('Tom: D'), findsOneWidget);
    });

    testWidgets('usada só pode ser arquivada e restaurada, nunca excluída', (
      tester,
    ) async {
      versoes.usadas.add(pessoal.id);
      await montar(tester);
      await abrir(tester);
      expect(find.text('Pessoal · Em Lista'), findsOneWidget);
      await menu(tester);
      expect(find.text('Excluir versão'), findsNothing);
      await tocar(tester, find.text('Arquivar'));
      expect(find.text('Tom: C'), findsOneWidget);
      await abrir(tester);
      expect(find.text('Ensaio'), findsNothing);
      await tocar(tester, find.text('Versões arquivadas'));
      expect(
        find.byKey(const ValueKey('selecionar-versao-pessoal')),
        findsNothing,
      );
      await menu(tester);
      expect(find.text('Definir como principal'), findsNothing);
      expect(find.text('Excluir versão'), findsNothing);
      await tocar(tester, find.text('Restaurar'));
      await abrir(tester);
      await tocar(tester, find.text('Ensaio'));
      expect(find.text('Tom: D'), findsOneWidget);
    });

    testWidgets('excluir exige confirmação e retorna à principal', (
      tester,
    ) async {
      await montar(tester);
      for (final confirmar in [false, true]) {
        await abrir(tester);
        await menu(tester);
        await tocar(tester, find.text('Excluir versão'));
        expect(find.text('Excluir versão?'), findsOneWidget);
        expect(versoes.versoes, hasLength(2));
        await tocar(tester, find.text(confirmar ? 'Excluir' : 'Cancelar'));
        expect(find.text(confirmar ? 'Tom: C' : 'Tom: D'), findsOneWidget);
      }
      expect(versoes.versoes.single.id, original.versaoPrincipal.id);
    });
  });

  testWidgets('promover a cópia na Lista mantém a cifra e o tom do item', (
    tester,
  ) async {
    final original = musica('[C]Letra');
    final oficial = original.versaoPrincipal;
    final versoes = _RepositorioVersoesMemoria([oficial]);
    final contexto = contextoDaLista(
      [original],
      indiceAtual: 0,
      tons: [tom('F')],
    );
    await montarTelaComRepositorio(
      tester,
      _RepositorioMemoria(original),
      repositorioVersoes: versoes,
      repositorioOrigens: _OrigemOficial(oficial.id),
      contextoListaCulto: contexto,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Editar música'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(2), 'D');
    await tester.ensureVisible(find.text('Salvar alterações'));
    await tester.tap(find.text('Salvar alterações'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Usar como versão principal'));
    await tester.pump();
    await tester.tap(find.text('Salvar versão'));
    await tester.pumpAndSettle();

    expect(versoes.versoes.last.principal, isTrue);
    expect(contexto.itemAtual.idVersaoMusica, oficial.id);
    expect(find.byTooltip('Biblioteca Oficial'), findsOneWidget);
    expect(find.text('Tom: F'), findsOneWidget);
    expect(find.byKey(const ValueKey('seletor-versoes-musica')), findsNothing);
  });

  testWidgets('promove a cópia aberta e permite voltar à principal oficial', (
    tester,
  ) async {
    final original = musica('[C]Letra');
    final oficial = original.versaoPrincipal;
    final versoes = _RepositorioVersoesMemoria([oficial]);
    var alteracoes = 0;
    await montarTelaComRepositorio(
      tester,
      _RepositorioMemoria(original),
      repositorioVersoes: versoes,
      repositorioOrigens: _OrigemOficial(oficial.id),
      aoAlterarBiblioteca: () => alteracoes++,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Editar música'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(2), 'D');
    await tester.ensureVisible(find.text('Salvar alterações'));
    await tester.tap(find.text('Salvar alterações'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Usar como versão principal'));
    await tester.pump();
    await tester.tap(find.text('Salvar versão'));
    await tester.pumpAndSettle();
    expect(versoes.versoes.last.principal, isTrue);
    expect(
      find.text('Versão: Grande é o Senhor — Versão Pessoal (Principal)'),
      findsOneWidget,
    );
    expect(find.byTooltip('Biblioteca Oficial'), findsNothing);
    expect(alteracoes, 1);

    Future<void> promover(IdVersaoMusica id) async {
      await tester.tap(find.byKey(const ValueKey('seletor-versoes-musica')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('acoes-versao-${id.valor}')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Definir como principal'));
      await tester.pumpAndSettle();
    }

    await promover(oficial.id);
    expect(versoes.versoes.singleWhere((v) => v.principal).id, oficial.id);
    expect(find.byTooltip('Biblioteca Oficial'), findsOneWidget);
    expect(find.text('Tom: C'), findsOneWidget);
    expect(alteracoes, 2);
    await promover(versoes.versoes.last.id);
    expect(find.byTooltip('Biblioteca Oficial'), findsNothing);
    expect(find.text('Tom: D'), findsOneWidget);
    expect(alteracoes, 3);
    await tester.tap(find.byKey(const ValueKey('seletor-versoes-musica')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(ValueKey('selecionar-versao-${oficial.id.valor}')),
    );
    await tester.pumpAndSettle();
    expect(alteracoes, 3);
    expect(find.text('Versão: ${oficial.nome}'), findsOneWidget);
    await promover(oficial.id);
    expect(find.text('Versão: ${oficial.nome} (Principal)'), findsOneWidget);
    expect(alteracoes, 4);
  });

  for (final personalizar in [false, true]) {
    testWidgets(
      'edição oficial salva com nome ${personalizar ? 'editado' : 'sugerido'} e abre cópia local',
      (tester) async {
        final original = musica('[C]Letra');
        final principal = original.versaoPrincipal;
        final versoes = _RepositorioVersoesMemoria([principal]);
        await montarTelaComRepositorio(
          tester,
          _RepositorioMemoria(original),
          repositorioVersoes: versoes,
          repositorioOrigens: _OrigemOficial(principal.id),
        );
        await tester.pumpAndSettle();
        expect(find.byTooltip('Biblioteca Oficial'), findsOneWidget);

        await tester.tap(find.byTooltip('Editar música'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextFormField).at(2), 'D');
        await tester.ensureVisible(find.text('Salvar alterações'));
        await tester.tap(find.text('Salvar alterações'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        const sugestao = 'Grande é o Senhor — Versão Pessoal';
        final campo = find.byKey(const ValueKey('nome-nova-versao-edicao'));
        final salvar = find.widgetWithText(FilledButton, 'Salvar versão');
        expect(find.text(sugestao), findsOneWidget);
        expect(tester.testTextInput.isVisible, isFalse);
        if (personalizar) {
          await tester.enterText(campo, '  ');
          await tester.pump();
          expect(tester.widget<FilledButton>(salvar).onPressed, isNull);
          await tester.enterText(campo, '  Ensaio  ');
          await tester.pump();
        }
        await tester.tap(salvar);
        await tester.pumpAndSettle();

        final nome = personalizar ? 'Ensaio' : sugestao;
        expect(versoes.versoes, hasLength(2));
        expect(versoes.versoes.first.tomOriginal, tom('C'));
        expect(versoes.versoes.first.principal, isTrue);
        expect(versoes.versoes.last.nome, nome);
        expect(find.text('Versão: $nome'), findsOneWidget);
        expect(find.text('Tom: D'), findsOneWidget);
        expect(find.byTooltip('Biblioteca Oficial'), findsNothing);

        await tester.tap(find.byKey(const ValueKey('seletor-versoes-musica')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(ValueKey('selecionar-versao-${principal.id.valor}')),
        );
        await tester.pumpAndSettle();
        expect(find.byTooltip('Biblioteca Oficial'), findsOneWidget);
        expect(find.text('Tom: C'), findsOneWidget);
      },
    );
  }

  testWidgets('abre nova versão editada sem alterar o tom da principal', (
    tester,
  ) async {
    final original = musica('[C]Letra');
    final repositorio = _RepositorioMemoria(original);
    await montarTelaComRepositorio(tester, repositorio);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Aumentar tom'));
    await tester.pumpAndSettle();
    expect(find.text('Tom: C#'), findsOneWidget);

    await tester.tap(find.byTooltip('Editar música'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(2), 'D');
    final salvar = find.widgetWithText(FilledButton, 'Salvar alterações');
    await tester.ensureVisible(salvar);
    await tester.tap(salvar);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Salvar como nova versão'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Grande é o Senhor — Versão Pessoal'), findsNothing);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Salvar versão'),
          )
          .onPressed,
      isNull,
    );

    await tester.enterText(
      find.byKey(const ValueKey('nome-nova-versao-edicao')),
      'Novo tom',
    );
    await tester.pump();
    await tester.tap(find.text('Salvar versão'));
    await tester.pumpAndSettle();
    expect(find.text('Tom: D'), findsOneWidget);
    expect(find.text('Original: D'), findsNothing);
    expect(repositorio.musica.id, original.id);
    expect(
      repositorio.musica.tomOriginal.notaFundamental,
      const Nota(nome: NomeNota.c),
    );
  });

  testWidgets('mantém a tela ativa durante zoom, transposição e swipe', (
    tester,
  ) async {
    final primeira = musicaComId('musica-1', 'Primeira', '[C]Primeira');
    final segunda = musicaComId('musica-2', 'Segunda', '[D]Segunda');
    final controleTelaAtiva = _ControleTelaAtivaFake();
    await montarTelaComRepositorio(
      tester,
      _RepositorioColecao([primeira, segunda]),
      contextoListaCulto: contextoDaLista([primeira, segunda], indiceAtual: 0),
      controleTelaAtiva: controleTelaAtiva,
    );
    await tester.pumpAndSettle();

    expect(controleTelaAtiva.ativacoes, 1);
    expect(controleTelaAtiva.desativacoes, 0);

    await tester.tap(find.byTooltip('Aumentar tom'));
    await tester.pumpAndSettle();
    await aplicarPinca(tester, fator: 1.2);
    await arrastarCifra(tester, const Offset(-160, 0));

    expect(find.text('2 de 2'), findsOneWidget);
    expect(controleTelaAtiva.ativacoes, 1);
    expect(controleTelaAtiva.desativacoes, 0);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();

    expect(controleTelaAtiva.desativacoes, 1);
  });
}

class _RepositorioObterFake implements RepositorioMusicas {
  _RepositorioObterFake(this._obter);

  final Future<Musica?> Function(IdMusica) _obter;
  var atualizacoes = 0;

  @override
  Future<void> excluir(IdMusica id) async {}

  @override
  Future<List<Musica>> listar() async => [];

  @override
  Future<Musica?> obterPorId(IdMusica id) => _obter(id);

  @override
  Future<void> salvar(Musica musica) async {}

  @override
  Future<void> atualizar(Musica musica) async {
    atualizacoes += 1;
  }
}

class _RepositorioMemoria implements RepositorioMusicas {
  _RepositorioMemoria(this.musica);

  Musica musica;

  @override
  Future<void> atualizar(Musica musicaAtualizada) async {
    musica = musicaAtualizada;
  }

  @override
  Future<void> excluir(IdMusica id) async {}

  @override
  Future<List<Musica>> listar() async => [musica];

  @override
  Future<Musica?> obterPorId(IdMusica id) async =>
      musica.id == id ? musica : null;

  @override
  Future<void> salvar(Musica musicaNova) async {
    musica = musicaNova;
  }
}

class _RepositorioColecao implements RepositorioMusicas {
  _RepositorioColecao(Iterable<Musica> musicas)
    : _musicas = {for (final musica in musicas) musica.id: musica};

  final Map<IdMusica, Musica> _musicas;

  @override
  Future<void> atualizar(Musica musica) async => _musicas[musica.id] = musica;

  @override
  Future<void> excluir(IdMusica id) async => _musicas.remove(id);

  @override
  Future<List<Musica>> listar() async => _musicas.values.toList();

  @override
  Future<Musica?> obterPorId(IdMusica id) async => _musicas[id];

  @override
  Future<void> salvar(Musica musica) async => _musicas[musica.id] = musica;
}

class _RepositorioTomExecucaoFake implements RepositorioTomExecucao {
  final Map<IdVersaoMusica, Tom> _tons = {};
  var obtencoes = 0;
  var salvamentos = 0;

  @override
  Future<Tom?> obterUltimoTom(IdVersaoMusica idVersaoMusica) async {
    obtencoes += 1;
    return _tons[idVersaoMusica];
  }

  @override
  Future<void> removerUltimoTom(IdVersaoMusica idVersaoMusica) async {
    _tons.remove(idVersaoMusica);
  }

  @override
  Future<void> salvarUltimoTom(IdVersaoMusica idVersaoMusica, Tom tom) async {
    salvamentos += 1;
    _tons[idVersaoMusica] = tom;
  }
}

class _RepositorioListasTomFake implements RepositorioListasCulto {
  _RepositorioListasTomFake(Iterable<ItemListaCulto> itens)
    : itens = List<ItemListaCulto>.from(itens);

  final List<ItemListaCulto> itens;
  Future<void>? gravacaoPendente;

  @override
  Future<List<ItemListaCulto>> listarItens(IdListaCulto idLista) async =>
      List.unmodifiable(itens.where((item) => item.idLista == idLista));

  @override
  Future<void> atualizarTomItem(
    IdListaCulto idLista,
    IdItemListaCulto idItem,
    Tom tom,
  ) async {
    if (gravacaoPendente case final pendente?) await pendente;
    final indice = itens.indexWhere(
      (item) => item.idLista == idLista && item.id == idItem,
    );
    final atual = itens[indice];
    itens[indice] = ItemListaCulto(
      id: atual.id,
      idLista: atual.idLista,
      idMusica: atual.idMusica,
      idVersaoMusica: atual.idVersaoMusica,
      posicao: atual.posicao,
      tom: tom,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _OrigemOficial extends Fake implements RepositorioOrigensSincronizadas {
  _OrigemOficial(this.idOficial);

  final IdVersaoMusica idOficial;

  @override
  Future<OrigemSincronizadaVersao?> obterPorVersao(IdVersaoMusica id) async =>
      id != idOficial
      ? null
      : OrigemSincronizadaVersao(
          idVersaoMusica: id,
          localizadorExterno: 'oficial.cho',
          hashSha256: 'a' * 64,
          estado: EstadoOrigemSincronizada.presente,
        );
}

class _RepositorioVersoesMemoria implements RepositorioVersoesMusicas {
  _RepositorioVersoesMemoria(Iterable<VersaoMusica> versoes)
    : versoes = [...versoes];

  final List<VersaoMusica> versoes;
  final Set<IdVersaoMusica> usadas = {};

  @override
  Future<void> atualizarConteudoVersao(VersaoMusica versao) async {
    versoes[versoes.indexWhere((v) => v.id == versao.id)] = versao;
  }

  @override
  Future<List<VersaoMusica>> listarPorMusica(IdMusica idMusica) async =>
      versoes.where((versao) => versao.idMusica == idMusica).toList();

  @override
  Future<VersaoMusica?> obterPrincipalPorMusica(IdMusica idMusica) async =>
      (await listarPorMusica(idMusica))
          .cast<VersaoMusica?>()
          .firstWhere((versao) => versao!.principal, orElse: () => null);

  @override
  Future<VersaoMusica?> obterVersaoPorId(IdVersaoMusica id) async => versoes
      .cast<VersaoMusica?>()
      .firstWhere((versao) => versao!.id == id, orElse: () => null);

  @override
  Future<void> salvarVersao(VersaoMusica versao) async {
    versoes.add(versao);
  }

  @override
  Future<bool> estaUsadaEmLista(IdVersaoMusica id) async => usadas.contains(id);

  @override
  Future<void> renomear(IdVersaoMusica id, String nome) async =>
      _alterar(id, nome: nome);

  void _alterar(IdVersaoMusica id, {String? nome, bool? arquivada}) {
    final indice = versoes.indexWhere((v) => v.id == id);
    final v = versoes[indice];
    versoes[indice] = VersaoMusica(
      id: id,
      idMusica: v.idMusica,
      nome: nome ?? v.nome,
      documento: v.documento,
      principal: v.principal,
      arquivada: arquivada ?? v.arquivada,
    );
  }

  @override
  Future<void> definirComoPrincipal(IdVersaoMusica id) async {
    for (var i = 0; i < versoes.length; i++) {
      final v = versoes[i];
      versoes[i] = VersaoMusica(
        id: v.id,
        idMusica: v.idMusica,
        nome: v.nome,
        documento: v.documento,
        principal: v.id == id,
        arquivada: v.arquivada,
      );
    }
  }

  @override
  Future<void> arquivar(IdVersaoMusica id) async =>
      _alterar(id, arquivada: true);

  @override
  Future<void> restaurar(IdVersaoMusica id) async =>
      _alterar(id, arquivada: false);

  @override
  Future<void> excluirVersao(IdVersaoMusica id) async =>
      versoes.removeWhere((v) => v.id == id);
}

class _GeradorIdVersaoFake implements GeradorIdVersaoMusica {
  const _GeradorIdVersaoFake(this._id);

  final IdVersaoMusica _id;

  @override
  IdVersaoMusica gerar() => _id;
}

class _ControleTelaAtivaFake implements ControleTelaAtiva {
  var ativacoes = 0;
  var desativacoes = 0;

  @override
  Future<void> ativar() async {
    ativacoes += 1;
  }

  @override
  Future<void> desativar() async {
    desativacoes += 1;
  }
}
