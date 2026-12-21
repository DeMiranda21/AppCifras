import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/agrupar_versoes.dart';
import '../../tool/verificar_biblioteca.dart';

void main() {
  late Directory raiz, entrada, saida, copia;
  setUp(() async {
    raiz = await Directory.systemTemp.createTemp('appcifras-p2-');
    entrada = await Directory('${raiz.path}/entrada').create();
    saida = Directory('${raiz.path}/saida');
    copia = Directory('${saida.path}/Revisados');
  });
  tearDown(() async => raiz.delete(recursive: true));

  Future<File> criar(
    String nome,
    String m,
    String v, {
    bool principal = true,
    String titulo = 'Canção',
    String artista = 'Banda',
    String tom = 'C',
  }) => File('${entrada.path}/$nome.cho').writeAsString(
    [
      '\ufeff{appcifras_schema:2}',
      '{appcifras_id:$m}',
      '{appcifras_version_id:$v}',
      '{appcifras_version_name:$nome}',
      if (principal) '{appcifras_primary:true}',
      '{title:$titulo}',
      '{artist:$artista}',
      '{key:$tom}',
      '{comment: [Refrão]}\n \n[Am7]   [F] [G]\r[C]Canção  ',
    ].join('\r\n'),
  );

  test('simulação sem escrita, cópia com backup e metadados da base', () async {
    final base = await criar('base', 'm', 'v');
    final outra = await criar(
      'outra',
      'n',
      'w',
      titulo: 'Outro',
      artista: 'B',
      tom: 'Ab',
      principal: false,
    );
    final isolada = await criar('isolada', 'o', 'z');
    final bytes = await outra.readAsBytes();
    final plano = await planejarGrupo(
      entrada,
      base: 'base.cho',
      principal: 'outra.cho',
    );
    expect(await raiz.list().length, 1);
    expect(plano.relatorio, contains('instalações anteriores'));
    await plano.gerarCopia(saida);
    expect(await outra.readAsBytes(), bytes);
    expect(
      await File('${saida.path}/Originais/outra.cho').readAsBytes(),
      bytes,
    );
    expect(
      await File('${saida.path}/Originais/base.cho').readAsBytes(),
      await base.readAsBytes(),
    );
    expect(
      await File('${copia.path}/isolada.cho').readAsBytes(),
      await isolada.readAsBytes(),
    );
    final esperado = '{appcifras_primary:true}\r\n${utf8.decode(bytes)}'
        .replaceFirst('id:n}', 'id:m}')
        .replaceFirst('title:Outro}', 'title:Canção}')
        .replaceFirst('artist:B}', 'artist:Banda}');
    expect(await File('${copia.path}/outra.cho').readAsBytes(), [
      239,
      187,
      191,
      ...utf8.encode(esperado),
    ]);
    expect(
      await File('${saida.path}/alteracoes.json').readAsString(),
      plano.relatorio,
    );
    expect((await verificarPasta(copia)).bloqueada, isFalse);
  });

  test('três cópias com mesmo ID preservam o da base e ganham dois UUIDs estáveis na repetição', () async {
    for (final n in ['a', 'b', 'c']) {
      await criar(n, n, 'v');
    }
    final plano = await planejarGrupo(
      entrada,
      base: 'a.cho',
      principal: 'c.cho',
      incluir: ['b.cho'],
    );
    await plano.gerarCopia(saida);
    final ids = <String>{};
    for (final n in ['a', 'b', 'c']) {
      final texto = await File('${copia.path}/$n.cho').readAsString();
      final id = RegExp(r'version_id:([^}]+)').firstMatch(texto)!.group(1)!;
      expect(ids.add(id), isTrue);
      if (n == 'a') {
        expect(id, 'v');
      } else {
        expect(id, matches(RegExp(r'^[a-f0-9-]{36}$')));
      }
      expect(texto, contains('{appcifras_id:a}'));
      expect(texto.contains('{appcifras_primary:true}'), n == 'c');
    }
    expect((await verificarPasta(copia)).bloqueada, isFalse);
    final repetir = await planejarGrupo(
      copia,
      base: 'a.cho',
      principal: 'c.cho',
      incluir: ['b.cho'],
    );
    final segunda = Directory('${saida.path}/segunda');
    await repetir.gerarCopia(segunda);
    expect(await Directory('${segunda.path}/Originais').list().length, 0);
  });

  test(
    'resolve duas principais sem alterar IDs ou outro grupo pendente',
    () async {
      await criar('a', 'm', 'v');
      await criar('b', 'm', 'w');
      await criar('c', 'n', 'z', principal: false);
      final plano = await planejarGrupo(
        entrada,
        base: 'b.cho',
        principal: 'b.cho',
        incluir: ['a.cho'],
      );
      await plano.gerarCopia(saida);
      final texto = await File('${copia.path}/a.cho').readAsString();
      expect(texto, contains('version_id:v}'));
      expect(texto, contains('primary:false}'));
      final r = await verificarPasta(copia);
      expect(r.texto, contains('Erros impeditivos: 1'));
      expect(r.texto, contains('0 principais'));
    },
  );

  test(
    'rejeita grupo parcial, colisão externa e caminho fora da seleção',
    () async {
      await criar('a', 'm', 'v');
      await criar('b', 'm', 'w');
      await criar('c', 'n', 'w');
      for (final nome in ['a.cho', 'b.cho', '../c.cho']) {
        await expectLater(
          planejarGrupo(entrada, base: 'a.cho', principal: nome),
          throwsFormatException,
        );
      }
    },
  );

  test('colisão ambígua e arquivo inválido não produzem saída', () async {
    await criar('a', 'm', 'v');
    await criar('b', 'n', 'w');
    await criar('c', 'o', 'w');
    await expectLater(
      planejarGrupo(
        entrada,
        base: 'a.cho',
        principal: 'b.cho',
        incluir: ['c.cho'],
      ),
      throwsFormatException,
    );
    await criar('d', 'p', 'x', tom: '?');
    await expectLater(
      planejarGrupo(entrada, base: 'd.cho', principal: 'd.cho'),
      throwsFormatException,
    );
    expect(await raiz.list().length, 1);
  });

  test('não sobrescreve destino nem aceita subpasta da origem', () async {
    await criar('a', 'm', 'v');
    final plano = await planejarGrupo(
      entrada,
      base: 'a.cho',
      principal: 'a.cho',
    );
    await saida.create();
    for (final d in [entrada, saida, Directory('${entrada.path}/nova')]) {
      await expectLater(plano.gerarCopia(d), throwsFormatException);
    }
    expect(await saida.list().length, 0);
    expect(await entrada.list().length, 1);
  });
}
