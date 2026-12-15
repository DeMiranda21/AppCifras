import 'dart:io';

import 'package:appcifras/aplicacao/casos_de_uso/musicas.dart';
import 'package:appcifras/aplicacao/casos_de_uso/listas_culto.dart';
import 'package:appcifras/aplicacao/portas/gerador_id_lista_culto.dart';
import 'package:appcifras/dominio/entidades/item_lista_culto.dart';
import 'package:appcifras/dominio/entidades/lista_culto.dart';
import 'package:appcifras/dominio/entidades/musica.dart';
import 'package:appcifras/dominio/entidades/ministrante.dart';
import 'package:appcifras/dominio/erros/item_lista_culto_nao_encontrado.dart';
import 'package:appcifras/dominio/erros/lista_culto_nao_encontrada.dart';
import 'package:appcifras/dominio/erros/musica_em_uso_em_lista.dart';
import 'package:appcifras/dominio/objetos_de_valor/id_item_lista_culto.dart';
import 'package:appcifras/dominio/objetos_de_valor/data_culto.dart';
import 'package:appcifras/dominio/objetos_de_valor/id_lista_culto.dart';
import 'package:appcifras/dominio/objetos_de_valor/id_musica.dart';
import 'package:appcifras/dominio/objetos_de_valor/id_ministrante.dart';
import 'package:appcifras/dominio/objetos_de_valor/id_versao_musica.dart';
import 'package:appcifras/dominio/objetos_de_valor/nota.dart';
import 'package:appcifras/dominio/objetos_de_valor/tom.dart';
import 'package:appcifras/dominio/servicos/parser_documento_chordpro.dart';
import 'package:appcifras/infraestrutura/arquivos/armazenamento_arquivos_chordpro.dart';
import 'package:appcifras/infraestrutura/persistencia/banco_biblioteca.dart';
import 'package:appcifras/infraestrutura/persistencia/repositorio_listas_culto_local.dart';
import 'package:appcifras/infraestrutura/persistencia/repositorio_ministrantes_local.dart';
import 'package:appcifras/infraestrutura/persistencia/repositorio_musicas_local.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late BancoBiblioteca banco;
  late RepositorioListasCultoLocal repositorio;
  var bancoDoSetUpFoiFechado = false;

  Future<void> inserirMusicaIndice(String id) async {
    await banco.inserir(
      id: id,
      titulo: 'Título $id',
      artista: 'Artista',
      arquivo: '$id.cho',
    );
    await banco.inserirVersaoMusica(
      id: id,
      idMusica: id,
      nome: 'Principal',
      arquivo: '$id.cho',
      principal: true,
      arquivada: false,
    );
  }

  ItemListaCulto item({
    required String id,
    required IdListaCulto idLista,
    required String idMusica,
    required int posicao,
  }) => ItemListaCulto(
    id: IdItemListaCulto(id),
    idLista: idLista,
    idMusica: IdMusica(idMusica),
    posicao: posicao,
  );

  setUp(() async {
    bancoDoSetUpFoiFechado = false;
    banco = BancoBiblioteca(NativeDatabase.memory());
    await banco.inicializar();
    repositorio = RepositorioListasCultoLocal(banco);
  });

  tearDown(() async {
    if (!bancoDoSetUpFoiFechado) {
      await banco.close();
    }
  });

  Future<void> fecharBancoDoSetUp() async {
    await banco.close();
    bancoDoSetUpFoiFechado = true;
  }

  test(
    'cria, obtém, lista, renomeia e exclui lista sem alterar músicas',
    () async {
      final lista = ListaCulto(id: IdListaCulto('lista-1'), nome: 'Culto');
      await inserirMusicaIndice('musica-1');

      await repositorio.salvar(lista);
      expect(await repositorio.obterPorId(lista.id), lista);
      expect(await repositorio.listar(), [lista]);

      await repositorio.renomear(lista.id, 'Ensaio');
      expect((await repositorio.obterPorId(lista.id))!.nome, 'Ensaio');

      await repositorio.excluir(lista.id);
      expect(await repositorio.obterPorId(lista.id), isNull);
      expect(await banco.obterPorId('musica-1'), isNotNull);
    },
  );

  test('criação automática persiste e recupera criadaEm exatamente', () async {
    final instante = DateTime.utc(2026, 10, 29, 15, 30, 45);
    final lista = await CriarListaCulto(
      repositorio,
      _GeradorListaCultoFixo(IdListaCulto('lista-criada')),
      agora: () => instante,
    ).executar('Culto');

    final recuperada = await repositorio.obterPorId(lista.id);
    expect(lista.criadaEm, instante);
    expect(recuperada?.criadaEm, instante);

    await repositorio.renomear(lista.id, 'Renomeada');
    expect((await repositorio.obterPorId(lista.id))?.criadaEm, instante);
  });

  test('persiste contexto histórico da lista e tom opcional do item', () async {
    final idMinistrante = IdMinistrante('ministrante-1');
    await RepositorioMinistrantesLocal(banco).salvar(
      Ministrante(id: idMinistrante, nome: 'Ministrante', arquivado: false),
    );
    final lista = ListaCulto(
      id: IdListaCulto('lista-contextual'),
      nome: 'Culto',
      data: DataCulto(ano: 2026, mes: 10, dia: 27),
      idMinistrante: idMinistrante,
      criadaEm: DateTime.utc(2026, 10, 1, 15, 30),
    );
    await repositorio.salvar(lista);
    await inserirMusicaIndice('musica-1');
    const tom = Tom(
      notaFundamental: Nota(
        nome: NomeNota.f,
        alteracao: AlteracaoNota.sustenido,
      ),
      modo: ModoTom.menor,
    );
    await repositorio.adicionarItem(
      ItemListaCulto(
        id: IdItemListaCulto('item-contextual'),
        idLista: lista.id,
        idMusica: IdMusica('musica-1'),
        posicao: 0,
        tom: tom,
      ),
    );

    final recarregada = await repositorio.obterPorId(lista.id);
    final itemRecarregado = (await repositorio.listarItens(lista.id)).single;
    expect(recarregada?.data, lista.data);
    expect(recarregada?.idMinistrante, idMinistrante);
    expect(recarregada?.criadaEm, lista.criadaEm);
    expect(itemRecarregado.tom, tom);

    await repositorio.renomear(lista.id, 'Renomeada');
    final renomeada = await repositorio.obterPorId(lista.id);
    expect(renomeada?.data, lista.data);
    expect(renomeada?.idMinistrante, idMinistrante);
    expect(renomeada?.criadaEm, lista.criadaEm);
  });

  test('atualiza e limpa contexto preservando criação, nome, itens, versões e tons', () async {
    final ministrantes = RepositorioMinistrantesLocal(banco);
    final primeiro = Ministrante(
      id: IdMinistrante('ministrante-1'),
      nome: 'Primeiro',
      arquivado: false,
    );
    final segundo = Ministrante(
      id: IdMinistrante('ministrante-2'),
      nome: 'Segundo',
      arquivado: false,
    );
    await ministrantes.salvar(primeiro);
    await ministrantes.salvar(segundo);
    final criadaEm = DateTime.utc(2026, 10, 1, 15, 30);
    final lista = ListaCulto(
      id: IdListaCulto('lista-contexto-atualizavel'),
      nome: 'Culto',
      criadaEm: criadaEm,
    );
    await repositorio.salvar(lista);
    await inserirMusicaIndice('musica-contexto');
    const tom = Tom(
      notaFundamental: Nota(nome: NomeNota.f),
      modo: ModoTom.menor,
    );
    final itemOriginal = ItemListaCulto(
      id: IdItemListaCulto('item-contexto'),
      idLista: lista.id,
      idMusica: IdMusica('musica-contexto'),
      idVersaoMusica: IdVersaoMusica('musica-contexto'),
      posicao: 0,
      tom: tom,
    );
    await repositorio.adicionarItem(itemOriginal);

    await repositorio.atualizarContexto(
      lista.id,
      data: DataCulto(ano: 2026, mes: 11, dia: 2),
      idMinistrante: primeiro.id,
    );
    await repositorio.atualizarContexto(
      lista.id,
      nome: '  Culto da noite  ',
      data: DataCulto(ano: 2026, mes: 11, dia: 9),
      idMinistrante: segundo.id,
    );
    final alterada = await repositorio.obterPorId(lista.id);
    expect(alterada?.nome, 'Culto da noite');
    expect(alterada?.data, DataCulto(ano: 2026, mes: 11, dia: 9));
    expect(alterada?.idMinistrante, segundo.id);
    expect(alterada?.criadaEm, criadaEm);
    final itemAposAlteracao = (await repositorio.listarItens(lista.id)).single;
    expect(itemAposAlteracao.id, itemOriginal.id);
    expect(itemAposAlteracao.idMusica, itemOriginal.idMusica);
    expect(itemAposAlteracao.idVersaoMusica, itemOriginal.idVersaoMusica);
    expect(itemAposAlteracao.posicao, itemOriginal.posicao);
    expect(itemAposAlteracao.tom, tom);

    await banco.customStatement('''
      CREATE TRIGGER rejeitar_contexto_lista
      BEFORE UPDATE OF id_ministrante ON listas_culto
      WHEN NEW.id_ministrante = 'inexistente'
      BEGIN SELECT RAISE(ABORT, 'Falha simulada no contexto'); END
    ''');
    await expectLater(
      repositorio.atualizarContexto(
        lista.id,
        nome: 'Nome que não pode ser salvo',
        data: null,
        idMinistrante: IdMinistrante('inexistente'),
      ),
      throwsException,
    );
    final aposFalha = await repositorio.obterPorId(lista.id);
    expect(aposFalha?.nome, alterada?.nome);
    expect(aposFalha?.data, alterada?.data);
    expect(aposFalha?.idMinistrante, alterada?.idMinistrante);

    await repositorio.atualizarContexto(
      lista.id,
      data: null,
      idMinistrante: null,
    );
    final limpa = await repositorio.obterPorId(lista.id);
    expect(limpa?.nome, alterada?.nome);
    expect(limpa?.data, isNull);
    expect(limpa?.idMinistrante, isNull);
    expect(limpa?.criadaEm, criadaEm);
    final itemAposLimpeza = (await repositorio.listarItens(lista.id)).single;
    expect(itemAposLimpeza.idVersaoMusica, itemOriginal.idVersaoMusica);
    expect(itemAposLimpeza.tom, tom);
  });

  test(
    'permite repetir música, preserva ordem e normaliza após remoção',
    () async {
      final lista = ListaCulto(id: IdListaCulto('lista-1'), nome: 'Culto');
      await repositorio.salvar(lista);
      await inserirMusicaIndice('musica-a');
      await inserirMusicaIndice('musica-b');
      final primeiro = item(
        id: 'item-1',
        idLista: lista.id,
        idMusica: 'musica-a',
        posicao: 0,
      );
      final segundo = item(
        id: 'item-2',
        idLista: lista.id,
        idMusica: 'musica-b',
        posicao: 1,
      );
      final terceiro = item(
        id: 'item-3',
        idLista: lista.id,
        idMusica: 'musica-a',
        posicao: 2,
      );
      await repositorio.adicionarItem(primeiro);
      await repositorio.adicionarItem(segundo);
      await repositorio.adicionarItem(terceiro);

      expect(
        (await repositorio.listarItens(lista.id))
            .map((item) => item.idMusica.valor),
        ['musica-a', 'musica-b', 'musica-a'],
      );

      await repositorio.reordenarItens(lista.id, [
        terceiro.id,
        primeiro.id,
        segundo.id,
      ]);
      expect(
        (await repositorio.listarItens(lista.id)).map((item) => item.id.valor),
        ['item-3', 'item-1', 'item-2'],
      );

      await repositorio.removerItem(lista.id, primeiro.id);
      final restantes = await repositorio.listarItens(lista.id);
      expect(restantes.map((item) => item.posicao), [0, 1]);
      expect(await banco.obterPorId('musica-a'), isNotNull);
    },
  );

  test('inclusão batch reverte todo o lote se uma inserção falhar', () async {
    final lista = ListaCulto(id: IdListaCulto('lista-batch'), nome: 'Culto');
    await repositorio.salvar(lista);
    await inserirMusicaIndice('musica-a');
    await inserirMusicaIndice('musica-b');
    await repositorio.adicionarItem(
      ItemListaCulto(
        id: IdItemListaCulto('item-existente'),
        idLista: lista.id,
        idMusica: IdMusica('musica-a'),
        idVersaoMusica: IdVersaoMusica('musica-a'),
        posicao: 0,
      ),
    );

    await expectLater(
      repositorio.adicionarItens([
        ItemListaCulto(
          id: IdItemListaCulto('item-a'),
          idLista: lista.id,
          idMusica: IdMusica('musica-a'),
          idVersaoMusica: IdVersaoMusica('musica-a'),
          posicao: 1,
          tom: const Tom(
            notaFundamental: Nota(nome: NomeNota.c),
            modo: ModoTom.maior,
          ),
        ),
        ItemListaCulto(
          id: IdItemListaCulto('item-existente'),
          idLista: lista.id,
          idMusica: IdMusica('musica-b'),
          idVersaoMusica: IdVersaoMusica('musica-b'),
          posicao: 2,
          tom: const Tom(
            notaFundamental: Nota(nome: NomeNota.d),
            modo: ModoTom.maior,
          ),
        ),
      ]),
      throwsA(anything),
    );

    final itens = await repositorio.listarItens(lista.id);
    expect(itens, hasLength(1));
    expect(itens.single.id, IdItemListaCulto('item-existente'));
  });

  test('atualização explícita de tom preserva versão, posição e outros itens', () async {
    final lista = ListaCulto(id: IdListaCulto('lista-tom'), nome: 'Culto');
    await repositorio.salvar(lista);
    await inserirMusicaIndice('musica-a');
    await inserirMusicaIndice('musica-b');
    const tomAnterior = Tom(
      notaFundamental: Nota(nome: NomeNota.c),
      modo: ModoTom.maior,
    );
    const tomNovo = Tom(
      notaFundamental: Nota(nome: NomeNota.e),
      modo: ModoTom.menor,
    );
    final primeiro = ItemListaCulto(
      id: IdItemListaCulto('item-a'),
      idLista: lista.id,
      idMusica: IdMusica('musica-a'),
      idVersaoMusica: IdVersaoMusica('musica-a'),
      posicao: 0,
      tom: tomAnterior,
    );
    final segundo = ItemListaCulto(
      id: IdItemListaCulto('item-b'),
      idLista: lista.id,
      idMusica: IdMusica('musica-b'),
      idVersaoMusica: IdVersaoMusica('musica-b'),
      posicao: 1,
      tom: tomAnterior,
    );
    await repositorio.adicionarItens([primeiro, segundo]);

    await repositorio.atualizarTomItem(lista.id, primeiro.id, tomNovo);

    final itens = await repositorio.listarItens(lista.id);
    expect(itens.first.idVersaoMusica, primeiro.idVersaoMusica);
    expect(itens.first.posicao, 0);
    expect(itens.first.tom, tomNovo);
    expect(itens.last, segundo);
  });

  test(
    'atualiza somente a versão do item preservando música e posição',
    () async {
      final lista = ListaCulto(id: IdListaCulto('lista-1'), nome: 'Culto');
      await repositorio.salvar(lista);
      await inserirMusicaIndice('musica-1');
      await banco.inserirVersaoMusica(
        id: 'alternativa',
        idMusica: 'musica-1',
        nome: 'Alternativa',
        arquivo: 'musica-1.cho',
        principal: false,
        arquivada: false,
      );
      const tom = Tom(
        notaFundamental: Nota(nome: NomeNota.g),
        modo: ModoTom.maior,
      );
      final original = ItemListaCulto(
        id: IdItemListaCulto('item-1'),
        idLista: lista.id,
        idMusica: IdMusica('musica-1'),
        idVersaoMusica: IdVersaoMusica('musica-1'),
        posicao: 0,
        tom: tom,
      );
      await repositorio.adicionarItem(original);

      await repositorio.atualizarVersaoItem(
        lista.id,
        original.id,
        IdVersaoMusica('alternativa'),
      );

      final atualizado = (await repositorio.listarItens(lista.id)).single;
      expect(atualizado.id, original.id);
      expect(atualizado.idMusica, original.idMusica);
      expect(atualizado.posicao, original.posicao);
      expect(atualizado.idVersaoMusica, IdVersaoMusica('alternativa'));
      expect(atualizado.tom, tom);
    },
  );

  test(
    'reordena primeiro para último, último para primeiro e item intermediário',
    () async {
      final lista = ListaCulto(id: IdListaCulto('lista-1'), nome: 'Culto');
      await repositorio.salvar(lista);
      for (var indice = 0; indice < 4; indice++) {
        await inserirMusicaIndice('musica-$indice');
        await repositorio.adicionarItem(
          item(
            id: 'item-$indice',
            idLista: lista.id,
            idMusica: 'musica-$indice',
            posicao: indice,
          ),
        );
      }

      await repositorio.reordenarItens(lista.id, [
        IdItemListaCulto('item-1'),
        IdItemListaCulto('item-2'),
        IdItemListaCulto('item-3'),
        IdItemListaCulto('item-0'),
      ]);
      await repositorio.reordenarItens(lista.id, [
        IdItemListaCulto('item-0'),
        IdItemListaCulto('item-1'),
        IdItemListaCulto('item-3'),
        IdItemListaCulto('item-2'),
      ]);

      final itens = await repositorio.listarItens(lista.id);
      expect(itens.map((item) => item.id.valor), [
        'item-0',
        'item-1',
        'item-3',
        'item-2',
      ]);
      expect(itens.map((item) => item.posicao), [0, 1, 2, 3]);
    },
  );

  test('rejeita lista ou item inexistente', () async {
    final idLista = IdListaCulto('inexistente');

    await expectLater(
      repositorio.listarItens(idLista),
      throwsA(isA<ListaCultoNaoEncontrada>()),
    );
    await repositorio.salvar(ListaCulto(id: idLista, nome: 'Culto'));
    await expectLater(
      repositorio.removerItem(idLista, IdItemListaCulto('inexistente')),
      throwsA(isA<ItemListaCultoNaoEncontrado>()),
    );
  });

  test('excluir lista remove seus itens sem remover músicas', () async {
    final lista = ListaCulto(id: IdListaCulto('lista-1'), nome: 'Culto');
    await repositorio.salvar(lista);
    await inserirMusicaIndice('musica-1');
    await repositorio.adicionarItem(
      item(id: 'item-1', idLista: lista.id, idMusica: 'musica-1', posicao: 0),
    );

    await repositorio.excluir(lista.id);

    expect(await banco.obterItemListaCultoPorId('item-1'), isNull);
    expect(await banco.obterPorId('musica-1'), isNotNull);
  });

  test('ordem sobrevive à reabertura do mesmo SQLite físico', () async {
    await fecharBancoDoSetUp();
    final diretorio = await Directory.systemTemp.createTemp(
      'appcifras_listas_',
    );
    final arquivo = File(
      '${diretorio.path}${Platform.pathSeparator}biblioteca.sqlite',
    );
    final primeiroBanco = BancoBiblioteca(NativeDatabase(arquivo));
    var primeiroBancoFechado = false;
    BancoBiblioteca? segundoBanco;
    var segundoBancoFechado = false;
    addTearDown(() async {
      if (!primeiroBancoFechado) {
        await primeiroBanco.close();
      }
      if (segundoBanco != null && !segundoBancoFechado) {
        await segundoBanco.close();
      }
      if (await diretorio.exists()) {
        await diretorio.delete(recursive: true);
      }
    });
    await primeiroBanco.inicializar();
    final primeiroRepositorio = RepositorioListasCultoLocal(primeiroBanco);
    final lista = ListaCulto(id: IdListaCulto('lista-1'), nome: 'Culto');
    await primeiroRepositorio.salvar(lista);
    for (var indice = 0; indice < 2; indice++) {
      await primeiroBanco.inserir(
        id: 'musica-$indice',
        titulo: 'Título',
        artista: 'Artista',
        arquivo: 'musica-$indice.cho',
      );
      await primeiroBanco.inserirVersaoMusica(
        id: 'musica-$indice',
        idMusica: 'musica-$indice',
        nome: 'Principal',
        arquivo: 'musica-$indice.cho',
        principal: true,
        arquivada: false,
      );
      await primeiroRepositorio.adicionarItem(
        item(
          id: 'item-$indice',
          idLista: lista.id,
          idMusica: 'musica-$indice',
          posicao: indice,
        ),
      );
    }
    await primeiroBanco.close();
    primeiroBancoFechado = true;

    final bancoReaberto = BancoBiblioteca(NativeDatabase(arquivo));
    segundoBanco = bancoReaberto;
    await bancoReaberto.inicializar();
    final itens = await RepositorioListasCultoLocal(bancoReaberto)
        .listarItens(lista.id);

    expect(itens.map((item) => item.id.valor), ['item-0', 'item-1']);
    expect(itens.map((item) => item.posicao), [0, 1]);
    await bancoReaberto.close();
    segundoBancoFechado = true;
  });

  test('bloqueia exclusão física da música usada em Lista', () async {
    final diretorio = await Directory.systemTemp.createTemp(
      'appcifras_exclusao_',
    );
    final arquivos = ArmazenamentoArquivosChordPro(diretorio);
    final repositorioMusicas = RepositorioMusicasLocal(
      banco: banco,
      armazenamentoArquivos: arquivos,
    );
    final parser = ParserDocumentoChordPro();
    final musicaA = Musica(
      id: IdMusica('musica-a'),
      documento: parser.interpretar(
        '{title: A}\n{artist: Artista}\n{key: C}\n[C]Letra',
      ),
    );
    final musicaB = Musica(
      id: IdMusica('musica-b'),
      documento: parser.interpretar(
        '{title: B}\n{artist: Artista}\n{key: C}\n[C]Letra',
      ),
    );
    final lista = ListaCulto(id: IdListaCulto('lista-1'), nome: 'Culto');
    await repositorioMusicas.salvar(musicaA);
    await repositorioMusicas.salvar(musicaB);
    await repositorio.salvar(lista);
    await repositorio.adicionarItem(
      item(
        id: 'item-1',
        idLista: lista.id,
        idMusica: musicaA.id.valor,
        posicao: 0,
      ),
    );
    await repositorio.adicionarItem(
      item(
        id: 'item-2',
        idLista: lista.id,
        idMusica: musicaB.id.valor,
        posicao: 1,
      ),
    );
    await repositorio.adicionarItem(
      item(
        id: 'item-3',
        idLista: lista.id,
        idMusica: musicaA.id.valor,
        posicao: 2,
      ),
    );

    await expectLater(
      ExcluirMusica(repositorioMusicas).executar(musicaA.id, confirmada: true),
      throwsA(isA<MusicaEmUsoEmLista>()),
    );

    final itens = await repositorio.listarItens(lista.id);
    expect(itens.map((item) => item.idMusica), [
      musicaA.id,
      musicaB.id,
      musicaA.id,
    ]);
    expect(await repositorioMusicas.obterPorId(musicaA.id), isNotNull);
    await diretorio.delete(recursive: true);
  });

  test('migra schema 2 preservando músicas e preferências de tom', () async {
    await fecharBancoDoSetUp();
    final diretorio = await Directory.systemTemp.createTemp(
      'appcifras_migracao_',
    );
    final arquivo = File(
      '${diretorio.path}${Platform.pathSeparator}biblioteca.sqlite',
    );
    final legado = NativeDatabase(arquivo);
    var legadoFechado = false;
    BancoBiblioteca? migrado;
    var migradoFechado = false;
    addTearDown(() async {
      if (!legadoFechado) {
        await legado.close();
      }
      if (migrado != null && !migradoFechado) {
        await migrado.close();
      }
      if (await diretorio.exists()) {
        await diretorio.delete(recursive: true);
      }
    });
    await legado.ensureOpen(const _UsuarioExecutorLegado());
    await legado.runCustom(
      'CREATE TABLE indice_musicas (id TEXT NOT NULL PRIMARY KEY, titulo TEXT NOT NULL, artista TEXT NOT NULL, arquivo TEXT NOT NULL)',
      const [],
    );
    await legado.runCustom(
      'CREATE TABLE preferencias_tom_execucao (id_musica TEXT NOT NULL PRIMARY KEY, nome_nota TEXT NOT NULL, alteracao TEXT NOT NULL, modo TEXT NOT NULL)',
      const [],
    );
    await legado.runCustom(
      "INSERT INTO indice_musicas VALUES ('musica-1', 'Título', 'Artista', 'musica-1.cho')",
      const [],
    );
    await legado.runCustom(
      "INSERT INTO preferencias_tom_execucao VALUES ('musica-1', 'c', 'nenhuma', 'maior')",
      const [],
    );
    await legado.runCustom('PRAGMA user_version = 2', const []);
    await legado.close();
    legadoFechado = true;

    final bancoMigrado = BancoBiblioteca(NativeDatabase(arquivo));
    migrado = bancoMigrado;
    await bancoMigrado.inicializar();

    expect(await bancoMigrado.obterPorId('musica-1'), isNotNull);
    expect(await bancoMigrado.obterTomExecucaoPorVersao('musica-1'), isNotNull);
    await RepositorioListasCultoLocal(bancoMigrado)
        .salvar(ListaCulto(id: IdListaCulto('lista-1'), nome: 'Culto'));
    expect(await bancoMigrado.obterListaCultoPorId('lista-1'), isNotNull);
    await bancoMigrado.close();
    migradoFechado = true;
  });
}

class _UsuarioExecutorLegado implements QueryExecutorUser {
  const _UsuarioExecutorLegado();

  @override
  int get schemaVersion => 2;

  @override
  Future<void> beforeOpen(
    QueryExecutor executor,
    OpeningDetails details,
  ) async {}
}

class _GeradorListaCultoFixo implements GeradorIdListaCulto {
  const _GeradorListaCultoFixo(this._id);

  final IdListaCulto _id;

  @override
  IdListaCulto gerar() => _id;
}
