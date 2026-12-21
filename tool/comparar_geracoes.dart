import 'dart:convert';
import 'dart:io';

import 'package:appcifras/aplicacao/publicacao/manifesto_biblioteca_oficial.dart';
import 'package:appcifras/dominio/chordpro/documento_chordpro.dart';
import 'package:appcifras/dominio/servicos/parser_documento_chordpro.dart';
import 'package:crypto/crypto.dart';

const _uso = '''
dart run tool/comparar_geracoes.dart --anterior manifest.json
  --controle PASTA_PRIVADA --revisao "Para Revisão"
  --candidata novo/manifest.json [--detalhar]
Para registrar uma única decisão, acrescente à comparação:
  --retirar ID_VERSAO --motivo "justificativa" [--confirmar]
Sem --confirmar a retirada é apenas simulada. Use uma pasta de controle
exclusiva e existente, separada das gerações e das cifras.
''';

Future<void> main(List<String> args) async {
  if (args.length == 1 && args.single == '--help') {
    stdout.write(_uso);
    return;
  }
  final opcoes = <String, String>{};
  for (var i = 0; i < args.length; i++) {
    final chave = args[i];
    final flag = chave == '--confirmar' || chave == '--detalhar';
    if (opcoes.containsKey(chave) ||
        (!flag &&
            (i + 1 >= args.length ||
                args[i + 1].startsWith('--') ||
                args[i + 1].trim().isEmpty))) {
      stderr.write(_uso);
      exitCode = 64;
      return;
    }
    opcoes[chave] = flag ? '' : args[++i];
  }
  final retirar = opcoes.containsKey('--retirar');
  final obrigatorias = {
    '--anterior',
    '--controle',
    '--revisao',
    '--candidata',
    if (retirar) ...['--retirar', '--motivo'],
  };
  final permitidas = {
    ...obrigatorias,
    if (retirar) '--confirmar' else '--detalhar',
  };
  if (!opcoes.keys.toSet().containsAll(obrigatorias) ||
      !permitidas.containsAll(opcoes.keys)) {
    stderr.write(_uso);
    exitCode = 64;
    return;
  }
  try {
    final controle = Directory(opcoes['--controle']!);
    final revisao = Directory(opcoes['--revisao']!);
    final anterior = await lerManifesto(File(opcoes['--anterior']!));
    final candidata = await lerManifesto(File(opcoes['--candidata']!));
    final retiradas = await lerRetiradas(controle);
    final pendentes = await lerRevisao(revisao);
    if (retirar) {
      final registro = prepararRetirada(
        anterior,
        candidata,
        opcoes['--retirar']!,
        opcoes['--motivo']!,
        pendentes,
        retiradas,
      );
      stdout.writeln(registro.json);
      if (opcoes.containsKey('--confirmar')) {
        final destino = await controle.resolveSymbolicLinks();
        for (final pasta in [
          revisao,
          File(opcoes['--anterior']!).parent,
          File(opcoes['--candidata']!).parent,
        ]) {
          final raiz = await pasta.resolveSymbolicLinks();
          final caminho = Directory(raiz).uri;
          if (Directory(destino).uri
              .toString()
              .startsWith(caminho.toString())) {
            throw const FormatException(
              'Escolha uma pasta privada separada das gerações e da revisão.',
            );
          }
        }
        await registro.gravar(controle);
        stdout.writeln('Retirada registrada. Nenhuma cifra foi removida.');
      } else {
        stdout.writeln('Simulação. Use --confirmar para registrar.');
      }
      return;
    }
    final resultado = comparar(anterior, candidata, pendentes, retiradas);
    stdout.write(
      resultado.relatorio(detalhar: opcoes.containsKey('--detalhar')),
    );
    if (resultado.bloqueada) exitCode = 1;
  } on FormatException catch (e) {
    stderr.writeln(e.message);
    exitCode = 2;
  } on FileSystemException catch (e) {
    stderr.writeln(e);
    exitCode = 2;
  }
}

Future<ManifestoBibliotecaOficial> lerManifesto(File arquivo) async =>
    ManifestoBibliotecaOficial.decodificar(await arquivo.readAsString());

// Uma cifra em revisão pode estar musicalmente incompleta. Basta identificar
// a versão com segurança. Não depender do nome físico nem do título.
Future<Set<String>> lerRevisao(Directory pasta) async {
  final ids = <String>{};
  final parser = ParserDocumentoChordPro();
  await for (final item in pasta.list(recursive: true, followLinks: false)) {
    if (item is! File || !item.path.toLowerCase().endsWith('.cho')) continue;
    final doc = parser.interpretar(await item.readAsString());
    final versoes = doc.elementos.whereType<DiretivaIdVersaoAppCifras>();
    if (versoes.length != 1 || versoes.single.id == null) {
      throw FormatException('ID de versão ausente ou ambíguo em ${item.path}.');
    }
    ids.add(versoes.single.id!);
  }
  return ids;
}

class Retirada {
  Retirada._(this.geracao, this.entrada, this.motivo, this.data);
  final String geracao;
  final EntradaManifestoBibliotecaOficial entrada;
  final String motivo;
  final DateTime data;

  String get id => entrada.idVersaoMusica.valor;
  String get nome => '${sha256.convert(utf8.encode(id))}.json';
  String get json => const JsonEncoder.withIndent('  ').convert({
    'schema': 1,
    'geracao': geracao,
    'entrada': entrada.toJson(),
    'motivo': motivo,
    'registradaEm': data.toIso8601String(),
  });

  factory Retirada.ler(String texto) {
    final objeto = jsonDecode(texto);
    if (objeto is! Map<String, dynamic> ||
        objeto['schema'] != 1 ||
        objeto['entrada'] is! Map<String, dynamic> ||
        objeto['geracao'] is! String ||
        objeto['motivo'] is! String ||
        objeto['registradaEm'] is! String) {
      throw const FormatException('Registro de retirada inválido.');
    }
    final entrada = EntradaManifestoBibliotecaOficial.fromJson(
      objeto['entrada'] as Map<String, dynamic>,
    );
    final motivo = (objeto['motivo'] as String).trim();
    final geracao = objeto['geracao'] as String;
    final data = DateTime.parse(objeto['registradaEm'] as String);
    if (motivo.isEmpty || geracao.trim().isEmpty || !data.isUtc) {
      throw const FormatException(
        'Retirada sem motivo, geração ou data UTC válida.',
      );
    }
    return Retirada._(geracao, entrada, motivo, data);
  }

  Future<void> gravar(Directory controle) async {
    final destino = File('${controle.path}/$nome');
    // Nunca substituir outro registro. Uma gravação interrompida bloqueia
    // a leitura do controle até que o registro seja conferido.
    await destino.create(exclusive: true);
    await destino.writeAsString('$json\n', flush: true);
  }
}

Future<Map<String, Retirada>> lerRetiradas(Directory controle) async {
  final registros = <String, Retirada>{};
  await for (final item in controle.list(followLinks: false)) {
    if (item is! File || !item.path.endsWith('.json')) {
      throw FormatException('Item inesperado no controle: ${item.path}');
    }
    try {
      final r = Retirada.ler(await item.readAsString());
      if (item.uri.pathSegments.last != r.nome || registros.containsKey(r.id)) {
        throw const FormatException('Nome incompatível ou versão repetida.');
      }
      registros[r.id] = r;
    } on FormatException catch (e) {
      throw FormatException('${item.path}: ${e.message}');
    }
  }
  return registros;
}

Retirada prepararRetirada(
  ManifestoBibliotecaOficial anterior,
  ManifestoBibliotecaOficial candidata,
  String id,
  String motivo,
  Set<String> revisao,
  Map<String, Retirada> retiradas,
) {
  if (motivo.trim().isEmpty) throw const FormatException('Informe o motivo.');
  if (candidata.arquivos.isEmpty || candidata.geracao == anterior.geracao) {
    throw const FormatException(
      'Informe uma geração candidata distinta e não vazia.',
    );
  }
  if (candidata.arquivos.any((a) => a.idVersaoMusica.valor == id)) {
    throw FormatException('Versão ainda na candidata: $id');
  }
  if (revisao.contains(id)) {
    throw FormatException('Versão ainda em revisão: $id');
  }
  if (retiradas.containsKey(id)) {
    throw FormatException('Retirada já registrada: $id');
  }
  final entrada = anterior.arquivos
      .where((a) => a.idVersaoMusica.valor == id)
      .firstOrNull;
  if (entrada == null) {
    throw FormatException('Versão fora da geração de referência: $id');
  }
  return Retirada._(
    anterior.geracao,
    entrada,
    motivo.trim(),
    DateTime.now().toUtc(),
  );
}

enum Situacao {
  nova('Novas versões'),
  alterada('Alteradas'),
  igual('Inalteradas'),
  movida('Somente caminho alterado'),
  retirada('Retiradas explícitas'),
  revisao('Em revisão'),
  ausente('Ausências sem decisão'),
  conflito('Conflitos');

  const Situacao(this.rotulo);
  final String rotulo;
}

class Comparacao {
  Comparacao(this.anterior, this.candidata);
  final String anterior, candidata;
  final itens = {for (final s in Situacao.values) s: <String>[]};
  final musicasNovas = <String>{};
  bool get bloqueada =>
      itens[Situacao.conflito]!.isNotEmpty ||
      itens[Situacao.ausente]!.isNotEmpty ||
      itens[Situacao.revisao]!.isNotEmpty;

  String relatorio({bool detalhar = false}) {
    final texto = StringBuffer()
      ..writeln('P3 — $anterior → $candidata')
      ..writeln('Novas músicas: ${musicasNovas.length}');
    for (final s in Situacao.values) {
      final linhas = itens[s]!;
      texto.writeln('${s.rotulo}: ${linhas.length}');
      if (detalhar || s == Situacao.conflito || s == Situacao.retirada) {
        for (final linha in linhas) {
          texto.writeln('  $linha');
        }
      }
    }
    texto.writeln(
      bloqueada
          ? 'Comparação bloqueada para substituição integral.'
          : 'Sem pendências na comparação.',
    );
    return texto.toString();
  }
}

Comparacao comparar(
  ManifestoBibliotecaOficial anterior,
  ManifestoBibliotecaOficial candidata,
  Set<String> revisao,
  Map<String, Retirada> retiradas,
) {
  final r = Comparacao(anterior.geracao, candidata.geracao);
  final antes = {for (final a in anterior.arquivos) a.idVersaoMusica.valor: a};
  final depois = {
    for (final a in candidata.arquivos) a.idVersaoMusica.valor: a,
  };
  final musicas = anterior.arquivos.map((a) => a.idMusica).toSet();
  final ids = {...antes.keys, ...depois.keys, ...retiradas.keys}.toList()
    ..sort();
  for (final id in ids) {
    final a = antes[id], b = depois[id], retirada = retiradas[id];
    final pendente = revisao.contains(id);
    final detalhe = '$id (${(b ?? a ?? retirada!.entrada).idMusica.valor})';
    void conflito(String motivo) =>
        r.itens[Situacao.conflito]!.add('$detalhe — $motivo');
    if (pendente && (retirada != null || b != null)) {
      conflito(
        'em revisão e também ${b != null ? "na candidata" : "no controle de retiradas"}',
      );
    } else if (retirada != null) {
      if (b != null) {
        conflito('reintrodução de versão retirada em ${retirada.geracao}');
      } else if (a != null) {
        final origem = retirada.entrada;
        if (a.idMusica != origem.idMusica ||
            a.sha256 != origem.sha256 ||
            a.tamanhoBytes != origem.tamanhoBytes) {
          conflito('retirada registrada para outra identidade ou conteúdo');
        } else {
          r.itens[Situacao.retirada]!.add('$detalhe — ${retirada.motivo}');
        }
      }
    } else if (b == null) {
      r.itens[pendente ? Situacao.revisao : Situacao.ausente]!.add(detalhe);
    } else if (a == null) {
      r.itens[Situacao.nova]!.add(detalhe);
      if (!musicas.contains(b.idMusica)) r.musicasNovas.add(b.idMusica.valor);
    } else if (a.idMusica != b.idMusica) {
      conflito('mudança de música, anteriormente ${a.idMusica.valor}');
    } else if (a.sha256 != b.sha256) {
      r.itens[Situacao.alterada]!.add(detalhe);
    } else if (a.tamanhoBytes != b.tamanhoBytes) {
      conflito('tamanhos diferentes para o mesmo hash');
    } else {
      r.itens[a.caminho == b.caminho ? Situacao.igual : Situacao.movida]!.add(
        detalhe,
      );
    }
  }
  if (depois.isEmpty) r.itens[Situacao.conflito]!.add('Candidata vazia.');
  if (anterior.geracao == candidata.geracao &&
      anterior.codificar() != candidata.codificar()) {
    r.itens[Situacao.conflito]!.add(
      'Identificador de geração reutilizado com dados diferentes.',
    );
  }
  return r;
}
