import 'dart:io';

import 'package:appcifras/aplicacao/publicacao/manifesto_biblioteca_oficial.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/verificar_biblioteca.dart';

void main() {
  late Directory pasta;
  setUp(() async {
    pasta = await Directory.systemTemp.createTemp('p1-');
  });
  tearDown(() async => pasta.delete(recursive: true));

  Future<File> criar(
    String nome,
    String musica,
    String versao, {
    bool principal = true,
    String titulo = 'Canção',
    String artista = 'Artista',
    String tom = 'C',
    String extra = '',
  }) {
    return File('${pasta.path}/$nome.cho').writeAsString(
      [
        '{appcifras_schema:2}',
        '{appcifras_id:$musica}',
        '{appcifras_version_id:$versao}',
        '{appcifras_version_name:$nome}',
        if (principal) '{appcifras_primary:true}',
        '{title:$titulo}',
        '{artist:$artista}',
        '{key:$tom}',
        '[C]Letra',
        extra,
      ].join('\n'),
    );
  }

  test('somente filhos diretos e nenhuma saída gravada', () async {
    await Directory('${pasta.path}/sub').create();
    await criar('sub/ignorada', 'm', 'v');
    expect((await verificarPasta(pasta)).bloqueada, isTrue);
    final f = await criar('ação', 'm', 'v');
    final bytes = await f.readAsBytes();
    final r = await verificarPasta(pasta);
    expect(r.bloqueada, isFalse);
    expect(await f.readAsBytes(), bytes);
    expect(await pasta.list(recursive: true).length, 3);
  });

  test('alternativa sem marca é válida e não é duplicidade', () async {
    await criar('original', 'm', 'v1');
    await criar('outra', 'm', 'v2', principal: false);
    final r = await verificarPasta(pasta);
    expect(r.bloqueada, isFalse);
    expect(r.texto, contains('Avisos editoriais: 0'));
  });

  test('colisão entre músicas produz um erro com todos os arquivos', () async {
    await criar('um', 'm', 'v');
    await criar('dois', 'n', 'v');
    await criar('tres', 'o', 'v');
    final r = await verificarPasta(pasta);
    expect(r.bloqueada, isTrue);
    expect(r.texto, contains('Erros impeditivos: 1'));
    expect(r.texto, contains('dois.cho, tres.cho, um.cho'));
  });

  test('ID duplicado, título e artista divergentes no mesmo grupo', () async {
    await criar('um', 'm', 'v');
    await criar(
      'dois',
      'm',
      'v',
      titulo: 'Outro',
      artista: 'B',
      principal: false,
    );
    final r = await verificarPasta(pasta);
    expect(r.bloqueada, isTrue);
    expect(r.texto, contains('ID de versão repetido'));
    expect(r.texto, contains('Títulos divergentes'));
    expect(r.texto, contains('Artistas divergentes'));
  });

  test('zero e duas principais bloqueiam a geração', () async {
    await criar('um', 'm', 'v1');
    await criar('dois', 'm', 'v2');
    await criar('tres', 'n', 'v3', principal: false);
    final r = await verificarPasta(pasta);
    expect(r.bloqueada, isTrue);
    expect(r.texto, contains('2 principais'));
    expect(r.texto, contains('0 principais'));
  });

  test('tom inválido, metadados ausentes e UTF-8 inválido', () async {
    await criar('um', 'm', 'v', tom: '???');
    await File('${pasta.path}/dois.cho').writeAsString('[G]Teste');
    await File('${pasta.path}/tres.cho').writeAsBytes([255]);
    final r = await verificarPasta(pasta);
    expect(r.bloqueada, isTrue);
    expect(r.texto, contains('tom ausente, repetido ou inválido'));
    expect(r.texto, contains('schemaAusenteOuInvalido'));
    expect(r.texto, contains('utf8Invalido'));
  });

  test('triagem editorial informa linhas e duplicidade sem bloquear', () async {
    await criar('um', 'm', 'v', extra: '  E|--3--\nA|- letra');
    await criar('dois', 'n', 'w', titulo: ' CANCAO ');
    final r = await verificarPasta(pasta);
    expect(r.bloqueada, isFalse);
    expect(r.texto, contains('linhas 10, 11'));
    expect(r.texto, contains('Possível duplicidade'));
  });

  test(
    'compara por ID e hash sem presumir retiradas ou bloquear reagrupamento',
    () async {
      final f = await criar('um', 'm', 'v');
      await criar('dois', 'm', 'w', principal: false);
      await criar('tres', 'n', 'x');
      await criar('quatro', 'o', 'y');
      final hash = sha256.convert(await f.readAsBytes()).toString();
      final anterior = ManifestoBibliotecaOficial.fromJson({
        'schema': 1,
        'generation': 'base',
        'publishedAt': '2026-01-01T00:00:00Z',
        'files': [
          for (final id in ['v', 'w', 'x', 'z'])
            {
              'idMusica': 'm',
              'idVersaoMusica': id,
              'sha256': hash,
              'size': await f.length(),
              'path': 'musicas/$id.cho',
            },
        ],
      });
      final r = await verificarPasta(pasta, anterior: anterior);
      expect(r.bloqueada, isFalse);
      expect(
        r.texto,
        contains('Novos: 1 | Idênticos: 1 | Alterados com mesmos IDs: 1'),
      );
      expect(r.texto, contains('tres.cho: m → n'));
      expect(r.texto, contains('não vistos neste recorte: 1'));
    },
  );
}
