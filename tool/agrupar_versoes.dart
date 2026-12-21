import 'dart:convert';
import 'dart:io';

import 'package:appcifras/aplicacao/sincronizacao/modelos_sincronizacao.dart';
import 'package:appcifras/aplicacao/sincronizacao/montar_inventario_sincronizacao.dart';
import 'package:crypto/crypto.dart';
import 'package:uuid/uuid.dart';

const _uso = '''
dart run tool/agrupar_versoes.dart --entrada PASTA --base BASE.cho
  --principal PRINCIPAL.cho [--incluir OUTRA.cho ...] [--saida NOVA_PASTA]

Base e principal entram automaticamente no grupo. Use nomes exatos.
A base fornece ID da música, título e artista. Inclua todas as versões
dos grupos envolvidos. Sem --saida, apenas simula. Com --saida, cria
uma pasta irmã com Revisados, Originais e alteracoes.json.
''';

Future<void> main(List<String> args) async {
  if (args.length == 1 && args.single == '--help') {
    stdout.write(_uso);
    return;
  }
  final opcoes = <String, String>{};
  final extras = <String>[];
  try {
    for (var i = 0; i < args.length; i += 2) {
      final chave = args[i];
      if (i + 1 >= args.length ||
          args[i + 1].trim().isEmpty ||
          args[i + 1].startsWith('--')) {
        throw FormatException('Falta valor para $chave');
      }
      if (chave == '--incluir') {
        extras.add(args[i + 1]);
      } else if (const [
            '--entrada',
            '--base',
            '--principal',
            '--saida',
          ].contains(chave) &&
          !opcoes.containsKey(chave)) {
        opcoes[chave] = args[i + 1];
      } else {
        throw FormatException('Opção desconhecida ou repetida: $chave');
      }
    }
    if (!opcoes.keys.toSet().containsAll([
      '--entrada',
      '--base',
      '--principal',
    ])) {
      throw const FormatException(_uso);
    }
    final plano = await planejarGrupo(
      Directory(opcoes['--entrada']!),
      base: opcoes['--base']!,
      principal: opcoes['--principal']!,
      incluir: extras,
    );
    stdout.writeln(plano.relatorio);
    final destino = opcoes['--saida'];
    if (destino == null) {
      stdout.writeln(
        'Simulação. UUIDs novos são provisórios. Nenhuma gravação.',
      );
    } else {
      await plano.gerarCopia(Directory(destino));
      stdout.writeln(
        'Cópia gerada em $destino. Confira a pasta Revisados com a P1.',
      );
    }
  } on FormatException catch (e) {
    stderr.writeln(e.message);
    exitCode = 1;
  } on FileSystemException catch (e) {
    stderr.writeln(e);
    exitCode = 2;
  }
}

typedef _Arquivo = ArquivoSincronizacaoValidado;

Future<PlanoGrupo> planejarGrupo(
  Directory entrada, {
  required String base,
  required String principal,
  Iterable<String> incluir = const [],
}) async {
  final nomes = {base, principal, ...incluir};
  final candidatos = <ArquivoSincronizacaoCandidato>[];
  await for (final item in entrada.list(followLinks: false)) {
    if (item is! File || !item.path.toLowerCase().endsWith('.cho')) continue;
    final nome = item.uri.pathSegments.last;
    candidatos.add(
      ArquivoSincronizacaoCandidato(
        localizador: nome,
        nomeLegivel: nome,
        bytes: await item.readAsBytes(),
      ),
    );
  }
  final montar = MontarInventarioSincronizacao();
  final inventario = montar.executar(candidatos);
  if (inventario.arquivosInvalidos.isNotEmpty) {
    throw FormatException(
      'Corrija os arquivos inválidos antes de conferir IDs: '
      '${inventario.arquivosInvalidos.map((a) => a.candidato.nomeLegivel).join(', ')}',
    );
  }
  final todos = {
    for (final a in inventario.arquivosValidos) a.candidato.nomeLegivel: a,
  };
  final faltando = nomes.difference(todos.keys.toSet());
  if (faltando.isNotEmpty) {
    throw FormatException(
      'Arquivo fora da seleção disponível: ${faltando.join(', ')}',
    );
  }
  final referencia = todos[base]!;
  final grupo = [for (final nome in nomes) todos[nome]!];
  final musicas = grupo.map((a) => a.idMusica).toSet();
  final versoes = grupo.map((a) => a.idVersaoMusica).toSet();
  for (final a in todos.values) {
    if (!nomes.contains(a.candidato.nomeLegivel) &&
        (musicas.contains(a.idMusica) || versoes.contains(a.idVersaoMusica))) {
      throw FormatException(
        'Seleção incompleta. Confira também ${a.candidato.nomeLegivel}.',
      );
    }
  }

  // A base conserva sua identidade. Em colisão sem a base, não escolher
  // arbitrariamente o dono do ID histórico.
  final usados = {for (final a in todos.values) a.idVersaoMusica.valor};
  final vistos = <String>{};
  final resultado = <String, ArquivoSincronizacaoCandidato>{};
  for (final a in grupo) {
    var id = a.idVersaoMusica.valor;
    if (!vistos.add(id)) {
      if (a.idVersaoMusica != referencia.idVersaoMusica) {
        throw FormatException(
          'ID duplicado $id. Escolha como base a versão que deve mantê-lo.',
        );
      }
      do {
        id = const Uuid().v4();
      } while (!usados.add(id));
    }
    final nome = a.candidato.nomeLegivel;
    resultado[nome] = _ajustar(a, referencia, id, nome == principal);
  }
  final novo = montar.executar(resultado.values);
  if (novo.arquivosInvalidos.isNotEmpty ||
      novo.gruposRejeitados.isNotEmpty ||
      novo.gruposValidos.length != 1 ||
      !novo.gruposValidos.single.avaliacaoCriacao.apta ||
      novo.arquivosValidos
              .singleWhere((a) => a.principalDeclarada)
              .candidato
              .nomeLegivel !=
          principal) {
    throw const FormatException(
      'O grupo resultante falhou na validação do publicador.',
    );
  }
  return PlanoGrupo._(
    Directory(await entrada.resolveSymbolicLinks()),
    todos,
    {for (final a in novo.arquivosValidos) a.candidato.nomeLegivel: a},
    base,
    principal,
  );
}

ArquivoSincronizacaoCandidato _ajustar(
  _Arquivo a,
  _Arquivo base,
  String id,
  bool principal,
) {
  final campos = <String, String>{
    if (a.idMusica != base.idMusica) 'appcifras_id': base.idMusica.valor,
    if (a.idVersaoMusica.valor != id) 'appcifras_version_id': id,
    if (a.titulo != base.titulo) 'title': base.titulo,
    if (a.artista != base.artista) 'artist': base.artista,
    if (a.principalDeclarada != principal)
      'appcifras_primary': principal.toString(),
  };
  if (campos.isEmpty) return a.candidato;
  final original = a.documento.conteudoOriginal;
  final quebra = RegExp(r'\r\n|\r|\n').firstMatch(original)!.group(0)!;
  final diretiva = RegExp(r'^\{([A-Za-z_]+):.*\}$');
  // Substituir só linhas de metadados. Conservar inclusive quebras mistas,
  // diretivas desconhecidas, espaços instrumentais e a ausência de LF final.
  var texto = original.replaceAllMapped(RegExp(r'[^\r\n]+'), (linha) {
    final valor = linha.group(0)!;
    final chave = diretiva.firstMatch(valor)?.group(1);
    final novo = campos.remove(chave);
    return novo == null ? valor : '{$chave:$novo}';
  });
  if (campos.remove('appcifras_primary') != null) {
    texto = '{appcifras_primary:true}$quebra$texto';
  }
  if (campos.isNotEmpty) {
    throw const FormatException('Metadados não localizados.');
  }
  final bytes = a.candidato.bytes;
  return ArquivoSincronizacaoCandidato(
    localizador: a.candidato.localizador,
    nomeLegivel: a.candidato.nomeLegivel,
    bytes: [
      if (bytes.length >= 3 &&
          bytes[0] == 239 &&
          bytes[1] == 187 &&
          bytes[2] == 191)
        ...bytes.take(3),
      ...utf8.encode(texto),
    ],
  );
}

class PlanoGrupo {
  PlanoGrupo._(
    this._entrada,
    this._todos,
    this._grupo,
    this.base,
    this.principal,
  );
  final Directory _entrada;
  final Map<String, _Arquivo> _todos;
  final Map<String, _Arquivo> _grupo;
  final String base;
  final String principal;

  Map<String, Object> _dados(_Arquivo a) => {
    'musica': a.idMusica.valor,
    'versao': a.idVersaoMusica.valor,
    'titulo': a.titulo,
    'artista': a.artista,
    'nome': a.nomeVersao,
    'principal': a.principalDeclarada,
    'sha256': a.hashSha256,
  };

  String get relatorio => const JsonEncoder.withIndent('  ').convert({
    'base': base,
    'principal': principal,
    'arquivos': {
      for (final e in _grupo.entries)
        e.key: {'antes': _dados(_todos[e.key]!), 'depois': _dados(e.value)},
    },
    if (_grupo.entries.any((e) => e.value.idMusica != _todos[e.key]!.idMusica))
      'aviso': 'Mudança de vínculo de versão pode conflitar com instalações anteriores.',
  });

  Future<void> gerarCopia(Directory destino) async {
    final pai = _entrada.parent;
    if (await destino.parent.resolveSymbolicLinks() != pai.path ||
        await FileSystemEntity.type(destino.path, followLinks: false) !=
            FileSystemEntityType.notFound) {
      throw const FormatException('Use uma pasta irmã nova, fora da entrada.');
    }
    final temporaria = await pai.createTemp('.p2-');
    try {
      final revisados = await Directory('${temporaria.path}/Revisados')
          .create();
      final originais = await Directory('${temporaria.path}/Originais')
          .create();
      for (final e in _todos.entries) {
        final depois = _grupo[e.key] ?? e.value;
        if (depois.hashSha256 != e.value.hashSha256) {
          await _gravar(originais, e.value);
        }
        await _gravar(revisados, depois);
      }
      await File('${temporaria.path}/alteracoes.json')
          .writeAsString(relatorio, flush: true);
      await temporaria.rename(destino.path);
    } finally {
      if (await temporaria.exists()) await temporaria.delete(recursive: true);
    }
  }

  Future<void> _gravar(Directory pasta, _Arquivo a) async {
    final f = File('${pasta.path}/${a.candidato.nomeLegivel}');
    await f.writeAsBytes(a.candidato.bytes, flush: true);
    if (sha256.convert(await f.readAsBytes()).toString() != a.hashSha256) {
      throw FileSystemException('Falha de integridade', f.path);
    }
  }
}
