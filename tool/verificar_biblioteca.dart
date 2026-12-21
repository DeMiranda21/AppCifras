import 'dart:convert';
import 'dart:io';

import 'package:appcifras/aplicacao/pesquisa/normalizacao_pesquisa.dart';
import 'package:appcifras/aplicacao/publicacao/manifesto_biblioteca_oficial.dart';
import 'package:appcifras/aplicacao/sincronizacao/modelos_sincronizacao.dart';
import 'package:appcifras/aplicacao/sincronizacao/montar_inventario_sincronizacao.dart';
import 'package:appcifras/dominio/chordpro/documento_chordpro.dart';
import 'package:appcifras/dominio/servicos/parser_documento_chordpro.dart';

const _uso =
    'dart run tool/verificar_biblioteca.dart --entrada <pasta> '
    '[--manifesto <manifest.json anterior>]';

Future<void> main(List<String> args) async {
  if (args.length == 1 && args.first == '--help') {
    stdout.writeln(_uso);
    return;
  }
  if ((args.length != 2 && args.length != 4) ||
      args.first != '--entrada' ||
      (args.length == 4 && args[2] != '--manifesto') ||
      args.any((a) => a.trim().isEmpty)) {
    stderr.writeln(_uso);
    exitCode = 64;
    return;
  }
  try {
    final anterior = args.length == 4
        ? ManifestoBibliotecaOficial.decodificar(
            await File(args.last).readAsString(),
          )
        : null;
    final resultado = await verificarPasta(
      Directory(args[1]),
      anterior: anterior,
    );
    stdout.writeln(resultado.texto);
    if (resultado.bloqueada) exitCode = 1;
  } on FileSystemException catch (e) {
    stderr.writeln('Falha na leitura: $e');
    exitCode = 2;
  } on FormatException catch (e) {
    stderr.writeln('Manifesto inválido: $e');
    exitCode = 2;
  }
}

Future<({bool bloqueada, String texto})> verificarPasta(
  Directory pasta, {
  ManifestoBibliotecaOficial? anterior,
}) async {
  final candidatos = <ArquivoSincronizacaoCandidato>[];
  var ignorados = 0;
  await for (final item in pasta.list(followLinks: false)) {
    if (item is! File || !item.path.toLowerCase().endsWith('.cho')) {
      ignorados++;
      continue;
    }
    final nome = item.uri.pathSegments.last;
    candidatos.add(
      ArquivoSincronizacaoCandidato(
        localizador: nome,
        nomeLegivel: nome,
        bytes: await item.readAsBytes(),
      ),
    );
  }
  final inventario = MontarInventarioSincronizacao().executar(candidatos);
  final erros = <String>{};
  if (candidatos.isEmpty) erros.add('Nenhum .cho diretamente na pasta.');
  for (final invalido in inventario.arquivosInvalidos) {
    final motivos = invalido.erros.map((e) => e.codigo.name).toList();
    if (invalido.erros.any(
      (e) => e.codigo == CodigoErroArquivoSincronizacao.chordProInvalido,
    )) {
      final doc = ParserDocumentoChordPro().interpretar(
        utf8.decode(invalido.candidato.bytes),
      );
      final tons = doc.elementos.whereType<DiretivaTomChordPro>();
      if (tons.length != 1 || tons.single.tom == null) {
        motivos.add('tom ausente, repetido ou inválido');
      }
    }
    erros.add('${invalido.candidato.nomeLegivel}: ${motivos.join(', ')}');
  }

  final validos = inventario.arquivosValidos;
  final porNome = {for (final a in validos) a.candidato.localizador: a};
  for (final grupo in inventario.gruposRejeitados) {
    for (final erro in grupo.erros) {
      final id = porNome[erro.localizadores.first]!.idVersaoMusica.valor;
      final motivo = switch (erro.codigo) {
        CodigoErroGrupoSincronizacao.idVersaoDuplicado =>
          'ID de versão repetido ($id)',
        CodigoErroGrupoSincronizacao.idVersaoAssociadoAMusicasDiferentes =>
          'Mesmo ID de versão em músicas diferentes ($id)',
        CodigoErroGrupoSincronizacao.tituloMusicaDivergente =>
          'Títulos divergentes',
        CodigoErroGrupoSincronizacao.artistaMusicaDivergente =>
          'Artistas divergentes',
      };
      // Uma colisão entre músicas aparece em cada grupo afetado.
      erros.add('$motivo: ${erro.localizadores.join(', ')}');
    }
  }
  for (final grupo in inventario.gruposValidos) {
    if (grupo.avaliacaoCriacao.apta) continue;
    final nomes = grupo.arquivos.where(
      (a) =>
          a.principalDeclarada ||
          grupo.avaliacaoCriacao.quantidadePrincipais == 0,
    );
    erros.add(
      '${grupo.titulo}: ${grupo.avaliacaoCriacao.quantidadePrincipais} '
      'principais (esperada 1) — ${nomes.map((a) => a.candidato.nomeLegivel).join(', ')}',
    );
  }
  final avisos = _avisosEditoriais(validos);
  final texto = StringBuffer()
    ..writeln('P1 — ${pasta.path}')
    ..writeln(
      'Arquivos .cho: ${candidatos.length} | Outros itens ignorados: $ignorados',
    )
    ..writeln(
      'Inválidos individualmente: ${inventario.arquivosInvalidos.length}',
    )
    ..writeln(
      'Grupos aptos no inventário: ${inventario.gruposValidos.where((g) => g.avaliacaoCriacao.apta).length}',
    )
    ..writeln('Erros impeditivos: ${erros.length}');
  for (final erro in erros) {
    texto.writeln('  - $erro');
  }
  texto.writeln('Avisos editoriais: ${avisos.length}');
  for (final aviso in avisos) {
    texto.writeln('  - $aviso');
  }
  if (anterior != null) {
    _comparar(texto, anterior, validos);
  }
  texto.write(
    erros.isEmpty ? 'Sem bloqueios estruturais.' : 'Publicação bloqueada.',
  );
  return (bloqueada: erros.isNotEmpty, texto: texto.toString());
}

List<String> _avisosEditoriais(List<ArquivoSincronizacaoValidado> validos) {
  final avisos = <String>[];
  final porCatalogo = <(String, String), List<ArquivoSincronizacaoValidado>>{};
  final corda = RegExp(r'^[ \t]*[EADGBe]\|');
  for (final a in validos) {
    final chave = (normalizarPesquisa(a.titulo), normalizarPesquisa(a.artista));
    (porCatalogo[chave] ??= []).add(a);
    final linhas = const LineSplitter().convert(a.documento.conteudoOriginal);
    final suspeitas = [
      for (var i = 0; i < linhas.length; i++)
        if (corda.hasMatch(linhas[i])) i + 1,
    ];
    if (suspeitas.isNotEmpty) {
      avisos.add(
        'Possível tablatura em ${a.candidato.nomeLegivel}, linhas ${suspeitas.join(', ')}',
      );
    }
  }
  for (final grupo in porCatalogo.values) {
    if (grupo.map((a) => a.idMusica).toSet().length > 1) {
      avisos.add(
        'Possível duplicidade de título e artista em músicas distintas: '
        '${grupo.map((a) => a.candidato.nomeLegivel).join(', ')}',
      );
    }
  }
  return avisos;
}

void _comparar(
  StringBuffer texto,
  ManifestoBibliotecaOficial anterior,
  List<ArquivoSincronizacaoValidado> arquivos,
) {
  final base = {for (final a in anterior.arquivos) a.idVersaoMusica: a};
  final vistos = arquivos.map((a) => a.idVersaoMusica).toSet();
  var novos = 0;
  var iguais = 0;
  var alterados = 0;
  final vinculos = <String>[];
  for (final a in arquivos) {
    final original = base[a.idVersaoMusica];
    if (original == null) {
      novos++;
    } else if (original.idMusica != a.idMusica) {
      vinculos.add(
        '${a.candidato.nomeLegivel}: ${original.idMusica.valor} → ${a.idMusica.valor}',
      );
    } else if (original.sha256 == a.hashSha256) {
      iguais++;
    } else {
      alterados++;
    }
  }
  texto
    ..writeln('Referência ${anterior.geracao} (${base.length} versões)')
    ..writeln('Por arquivo válido individualmente, incluindo grupos com erro:')
    ..writeln(
      'Novos: $novos | Idênticos: $iguais | Alterados com mesmos IDs: $alterados',
    )
    ..writeln(
      'Vínculo de versão divergente da referência: ${vinculos.length} (risco na atualização incremental)',
    );
  for (final v in vinculos) {
    texto.writeln('  - $v');
  }
  texto.writeln(
    'IDs da referência não vistos neste recorte: '
    '${base.keys.where((id) => !vistos.contains(id)).length} (sem inferir retiradas).',
  );
}
