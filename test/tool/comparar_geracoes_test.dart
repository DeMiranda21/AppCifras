import 'dart:convert';
import 'dart:io';

import 'package:appcifras/aplicacao/publicacao/manifesto_biblioteca_oficial.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/comparar_geracoes.dart' as p3;

Map<String, Object> item(
  String id, {
  String musica = 'm',
  String hash = 'a',
  String? caminho,
  int tamanho = 10,
}) => {
  'idMusica': musica,
  'idVersaoMusica': id,
  'sha256': hash * 64,
  'size': tamanho,
  'path': caminho ?? 'musicas/$id.cho',
};

ManifestoBibliotecaOficial geracao(
  String nome,
  List<Map<String, Object>> itens,
) => ManifestoBibliotecaOficial.fromJson({
  'schema': 1,
  'generation': nome,
  'publishedAt': '2026-01-01T00:00:00Z',
  'files': itens,
});

void main() {
  late Directory temp, controle, revisao;
  final antiga = geracao('a', [item('fica'), item('sai'), item('aguarda')]);
  final proxima = geracao('b', [item('fica')]);
  setUp(() async {
    temp = await Directory.systemTemp.createTemp('p3-');
    controle = await Directory('${temp.path}/controle').create();
    revisao = await Directory('${temp.path}/revisao').create();
  });
  tearDown(() async => temp.delete(recursive: true));

  test(
    'distingue conteúdo, caminho e inclusão de versões de uma mesma música',
    () {
      final r = p3.comparar(
        antiga,
        geracao('b', [
          item('aguarda', caminho: 'novo.cho'),
          item('fica'),
          item('sai', hash: 'b'),
          item('nova'),
          item('outra', musica: 'n'),
          item('mais', musica: 'n'),
        ]),
        {},
        {},
      );
      expect(r.bloqueada, isFalse);
      expect(r.itens[p3.Situacao.nova], hasLength(3));
      expect(r.musicasNovas, {'n'});
      for (final s in [
        p3.Situacao.alterada,
        p3.Situacao.movida,
        p3.Situacao.igual,
      ]) {
        expect(r.itens[s], hasLength(1));
      }
    },
  );

  test('lote parcial nunca implica retirada, mesmo com cifra incompleta em subpasta', () async {
    final sub = await Directory('${revisao.path}/lote').create();
    final f = await File('${sub.path}/outro nome.CHO')
        .writeAsString('{appcifras_version_id:aguarda}\n[C');
    final bytes = await f.readAsBytes();
    final ids = await p3.lerRevisao(revisao);
    final r = p3.comparar(antiga, proxima, ids, {});
    expect(r.itens[p3.Situacao.revisao], ['aguarda (m)']);
    expect(r.itens[p3.Situacao.ausente], ['sai (m)']);
    expect(r.itens[p3.Situacao.retirada], isEmpty);
    expect(r.bloqueada, isTrue);
    expect(await f.readAsBytes(), bytes);
    expect(await controle.list().length, 0);
  });

  test('retirada privada persistente só afeta a versão confirmada', () async {
    final registro = p3.prepararRetirada(
      antiga,
      proxima,
      'sai',
      '  duplicada ',
      {'aguarda'},
      {},
    );
    expect(await controle.list().length, 0);
    await registro.gravar(controle);
    final registros = await p3.lerRetiradas(controle);
    expect(registros['sai']!.motivo, 'duplicada');
    final r = p3.comparar(antiga, proxima, {'aguarda'}, registros);
    expect(r.itens[p3.Situacao.retirada], ['sai (m) — duplicada']);
    expect(r.itens[p3.Situacao.revisao], hasLength(1));
    expect(r.itens[p3.Situacao.igual], hasLength(1));
    expect(
      () => p3.prepararRetirada(antiga, proxima, 'sai', 'outra', {}, registros),
      throwsFormatException,
    );
    await expectLater(
      registro.gravar(controle),
      throwsA(isA<FileSystemException>()),
    );
    expect((await p3.lerRetiradas(controle))['sai']!.motivo, 'duplicada');
  });

  test(
    'recusa motivo vazio, ID desconhecido, presente ou ainda em revisão',
    () {
      for (final id in ['desconhecida', 'aguarda', 'fica']) {
        expect(
          () => p3.prepararRetirada(antiga, proxima, id, 'motivo', {
            'aguarda',
          }, {}),
          throwsFormatException,
        );
      }
      expect(
        () => p3.prepararRetirada(antiga, proxima, 'sai', '  ', {}, {}),
        throwsFormatException,
      );
    },
  );

  test('impede reintrodução mesmo após gerações intermediárias e com outro vínculo', () {
    final controle = {
      'sai': p3.prepararRetirada(antiga, proxima, 'sai', 'motivo', {}, {}),
    };
    final c = geracao('c', [item('fica')]);
    final d = geracao('d', [
      item('fica'),
      item('sai', musica: 'outra', hash: 'b'),
    ]);
    final limpo = p3.comparar(proxima, c, {}, controle);
    expect(limpo.bloqueada, isFalse);
    expect(limpo.itens[p3.Situacao.retirada], isEmpty);
    expect(
      p3.comparar(c, d, {}, controle).relatorio(),
      contains('reintrodução'),
    );
    expect(p3.comparar(c, d, {}, controle).bloqueada, isTrue);
    expect(p3.comparar(c, proxima, {'sai'}, controle).bloqueada, isTrue);
  });

  test('retirada obsoleta não aprova desaparecimento de outro conteúdo', () {
    final controle = {
      'sai': p3.prepararRetirada(antiga, proxima, 'sai', 'motivo', {}, {}),
    };
    final outra = geracao('outra', [item('fica'), item('sai', hash: 'c')]);
    final r = p3.comparar(outra, proxima, {}, controle);
    expect(r.bloqueada, isTrue);
    expect(r.itens[p3.Situacao.retirada], isEmpty);
    expect(
      p3
          .comparar(
            geracao('base', [item('fica'), item('sai')]),
            proxima,
            {},
            controle,
          )
          .bloqueada,
      isFalse,
    );
  });

  test(
    'sinaliza vínculos, tamanho, sobreposição, geração reutilizada e vazia',
    () {
      final r = p3.comparar(
        antiga,
        geracao('a', [
          item('sai', musica: 'x'),
          item('fica', tamanho: 3),
          item('aguarda'),
        ]),
        {'aguarda'},
        {},
      );
      expect(r.itens[p3.Situacao.conflito], hasLength(4));
      expect(r.bloqueada, isTrue);
      expect(p3.comparar(proxima, geracao('c', []), {}, {}).bloqueada, isTrue);
    },
  );

  test('controle inválido, registro renomeado ou cifra sem ID interrompem a leitura', () async {
    final f = await File('${controle.path}/erro.json').writeAsString('{');
    await expectLater(p3.lerRetiradas(controle), throwsFormatException);
    final registro = p3.prepararRetirada(
      antiga,
      proxima,
      'sai',
      'motivo',
      {},
      {},
    );
    await f.writeAsString(registro.json);
    await expectLater(p3.lerRetiradas(controle), throwsFormatException);
    await File('${revisao.path}/x.cho').writeAsString('{title:teste}');
    await expectLater(p3.lerRevisao(revisao), throwsFormatException);
  });

  test('CLI só grava com confirmação e não altera manifestos', () async {
    final manifestos = await Directory('${temp.path}/manifestos').create();
    final a = await File('${manifestos.path}/a.json')
        .writeAsString(antiga.codificar());
    final b = await File('${manifestos.path}/b.json')
        .writeAsString(proxima.codificar());
    final args = [
      '--controle',
      controle.path,
      '--anterior',
      a.path,
      '--revisao',
      revisao.path,
      '--candidata',
      b.path,
      '--retirar',
      'sai',
      '--motivo',
      'repetida',
    ];
    await p3.main(args);
    expect(await controle.list().length, 0);
    await p3.main([...args, '--confirmar']);
    expect(await controle.list().length, 1);
    expect((await p3.lerRetiradas(controle)).keys, ['sai']);
    expect(await a.readAsBytes(), utf8.encode(antiga.codificar()));
    expect(await b.readAsBytes(), utf8.encode(proxima.codificar()));
  });
}
