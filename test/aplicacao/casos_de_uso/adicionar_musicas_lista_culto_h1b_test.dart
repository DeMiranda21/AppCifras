import 'package:appcifras/aplicacao/casos_de_uso/listas_culto.dart';
import 'package:appcifras/aplicacao/portas/consulta_preferencias_tom_execucao.dart';
import 'package:appcifras/aplicacao/portas/consulta_ultimos_tons_historicos.dart';
import 'package:appcifras/aplicacao/portas/recorte_historico_lista.dart';
import 'package:appcifras/aplicacao/portas/consulta_versoes_principais.dart';
import 'package:appcifras/aplicacao/portas/gerador_id_item_lista_culto.dart';
import 'package:appcifras/dominio/entidades/item_lista_culto.dart';
import 'package:appcifras/dominio/entidades/lista_culto.dart';
import 'package:appcifras/dominio/entidades/versao_musica.dart';
import 'package:appcifras/dominio/erros/item_lista_culto_nao_encontrado.dart';
import 'package:appcifras/dominio/objetos_de_valor/id_item_lista_culto.dart';
import 'package:appcifras/dominio/objetos_de_valor/data_culto.dart';
import 'package:appcifras/dominio/objetos_de_valor/id_lista_culto.dart';
import 'package:appcifras/dominio/objetos_de_valor/id_ministrante.dart';
import 'package:appcifras/dominio/objetos_de_valor/id_musica.dart';
import 'package:appcifras/dominio/objetos_de_valor/id_versao_musica.dart';
import 'package:appcifras/dominio/objetos_de_valor/nota.dart';
import 'package:appcifras/dominio/objetos_de_valor/tom.dart';
import 'package:appcifras/dominio/repositorios/repositorio_listas_culto.dart';
import 'package:appcifras/dominio/repositorios/repositorio_versoes_musicas.dart';
import 'package:appcifras/dominio/servicos/parser_documento_chordpro.dart';
import 'package:flutter_test/flutter_test.dart';

const _tomHistorico = Tom(
  notaFundamental: Nota(nome: NomeNota.d),
  modo: ModoTom.maior,
);
const _tomPreferido = Tom(
  notaFundamental: Nota(nome: NomeNota.e),
  modo: ModoTom.menor,
);
const _tomOriginal = Tom(
  notaFundamental: Nota(nome: NomeNota.f),
  modo: ModoTom.maior,
);

void main() {
  test('resolve lote por histórico, preferência e original sem N+1', () async {
    final lista = ListaCulto(
      id: IdListaCulto('lista'),
      nome: 'Culto',
      idMinistrante: IdMinistrante('ministro'),
    );
    final legado = ItemListaCulto(
      id: IdItemListaCulto('legado'),
      idLista: lista.id,
      idMusica: IdMusica('legada'),
      idVersaoMusica: IdVersaoMusica('v-legada'),
      posicao: 0,
    );
    final listas = _ListasFake(lista, [legado]);
    final principais = _PrincipaisFake({
      IdMusica('a'): IdVersaoMusica('va'),
      IdMusica('b'): IdVersaoMusica('vb'),
      IdMusica('c'): IdVersaoMusica('vc'),
    });
    final historico = _HistoricoFake({IdVersaoMusica('va'): _tomHistorico});
    final preferencias = _PreferenciasFake({
      IdVersaoMusica('vb'): _tomPreferido,
    });
    final versoes = _VersoesFake({
      IdVersaoMusica('vc'): _versao('c', 'vc', 'F'),
    });
    final caso = _caso(
      listas: listas,
      principais: principais,
      historico: historico,
      preferencias: preferencias,
      versoes: versoes,
    );

    final resultado = await caso.executar(lista.id, [
      IdMusica('a'),
      IdMusica('b'),
      IdMusica('c'),
    ]);

    expect(resultado.adicionadas.map((item) => item.tom), [
      _tomHistorico,
      _tomPreferido,
      _tomOriginal,
    ]);
    expect(resultado.adicionadas.map((item) => item.posicao), [1, 2, 3]);
    expect(listas.itens.first, legado);
    expect(listas.itens.first.tom, isNull);
    expect(listas.obtencoesLista, 1);
    expect(listas.listagensItens, 1);
    expect(listas.inclusoesBatch, 1);
    expect(principais.chamadas, 1);
    expect(historico.chamadas, 1);
    expect(preferencias.chamadas, 1);
    expect(versoes.leituras, {IdVersaoMusica('vc'): 1});
  });

  test('Lista sem Ministrante pula histórico e usa preferência', () async {
    final lista = ListaCulto(id: IdListaCulto('lista'), nome: 'Culto');
    final historico = _HistoricoFake({
      IdVersaoMusica('v'): _tomHistorico,
    });
    final caso = _caso(
      listas: _ListasFake(lista),
      principais: _PrincipaisFake({
        IdMusica('m'): IdVersaoMusica('v'),
      }),
      historico: historico,
      preferencias: _PreferenciasFake({
        IdVersaoMusica('v'): _tomPreferido,
      }),
      versoes: _VersoesFake(const {}),
    );

    final resultado = await caso.executar(lista.id, [IdMusica('m')]);

    expect(resultado.adicionadas.single.tom, _tomPreferido);
    expect(historico.chamadas, 0);
  });

  test('deduplica seleção, ignora existentes e mantém 100 posições', () async {
    final lista = ListaCulto(id: IdListaCulto('lista'), nome: 'Culto');
    final existente = ItemListaCulto(
      id: IdItemListaCulto('existente'),
      idLista: lista.id,
      idMusica: IdMusica('m0'),
      idVersaoMusica: IdVersaoMusica('v0'),
      posicao: 0,
      tom: _tomPreferido,
    );
    final listas = _ListasFake(lista, [existente]);
    final ids = [for (var i = 0; i < 100; i++) IdMusica('m$i')];
    final mapa = {
      for (var i = 0; i < 100; i++)
        IdMusica('m$i'): IdVersaoMusica('v$i'),
    };
    final preferencias = {
      for (var i = 0; i < 100; i++) IdVersaoMusica('v$i'): _tomPreferido,
    };
    final caso = _caso(
      listas: listas,
      principais: _PrincipaisFake(mapa),
      historico: _HistoricoFake(const {}),
      preferencias: _PreferenciasFake(preferencias),
      versoes: _VersoesFake(const {}),
    );

    final resultado = await caso.executar(lista.id, [...ids, ids.last]);

    expect(resultado.adicionadas, hasLength(99));
    expect(resultado.ignoradas, {ids.first, ids.last});
    expect(resultado.adicionadas.first.posicao, 1);
    expect(resultado.adicionadas.last.posicao, 99);
    expect(listas.inclusoesBatch, 1);
  });

  test('falha na preparação não persiste lote parcial', () async {
    final lista = ListaCulto(id: IdListaCulto('lista'), nome: 'Culto');
    final listas = _ListasFake(lista);
    final caso = _caso(
      listas: listas,
      principais: _PrincipaisFake({
        IdMusica('a'): IdVersaoMusica('va'),
        IdMusica('b'): IdVersaoMusica('vb'),
      }),
      historico: _HistoricoFake(const {}),
      preferencias: _PreferenciasFake(const {}),
      versoes: _VersoesFake({
        IdVersaoMusica('va'): _versao('a', 'va', 'C'),
      }),
    );

    await expectLater(
      caso.executar(lista.id, [IdMusica('a'), IdMusica('b')]),
      throwsA(anything),
    );
    expect(listas.itens, isEmpty);
    expect(listas.inclusoesBatch, 0);
  });

  test('caso unitário delega ao batch e permite ocorrência repetida', () async {
    final lista = ListaCulto(id: IdListaCulto('lista'), nome: 'Culto');
    final existente = ItemListaCulto(
      id: IdItemListaCulto('existente'),
      idLista: lista.id,
      idMusica: IdMusica('m'),
      idVersaoMusica: IdVersaoMusica('v'),
      posicao: 0,
      tom: _tomPreferido,
    );
    final listas = _ListasFake(lista, [existente]);
    final batch = _caso(
      listas: listas,
      principais: _PrincipaisFake({
        IdMusica('m'): IdVersaoMusica('v'),
      }),
      historico: _HistoricoFake(const {}),
      preferencias: _PreferenciasFake({
        IdVersaoMusica('v'): _tomPreferido,
      }),
      versoes: _VersoesFake(const {}),
    );

    final novo = await AdicionarMusicaAListaCulto(
      batch,
    ).executar(lista.id, IdMusica('m'));

    expect(novo.posicao, 1);
    expect(listas.inclusoesBatch, 1);
  });

  test('troca de Ministrante preserva itens e afeta só nova inclusão', () async {
    final lista = ListaCulto(
      id: IdListaCulto('lista'),
      nome: 'Culto',
      idMinistrante: IdMinistrante('a'),
    );
    final antigo = ItemListaCulto(
      id: IdItemListaCulto('antigo'),
      idLista: lista.id,
      idMusica: IdMusica('antiga'),
      idVersaoMusica: IdVersaoMusica('v-antiga'),
      posicao: 0,
      tom: _tomPreferido,
    );
    final listas = _ListasFake(lista, [antigo]);
    await listas.atualizarContexto(
      lista.id,
      data: null,
      idMinistrante: IdMinistrante('b'),
    );
    final historico = _HistoricoFake({
      IdVersaoMusica('v-nova'): _tomHistorico,
    });

    await _caso(
      listas: listas,
      principais: _PrincipaisFake({
        IdMusica('nova'): IdVersaoMusica('v-nova'),
      }),
      historico: historico,
      preferencias: _PreferenciasFake(const {}),
      versoes: _VersoesFake(const {}),
    ).executar(lista.id, [IdMusica('nova')]);

    expect(listas.itens.first.tom, _tomPreferido);
    expect(listas.itens.last.tom, _tomHistorico);
    expect(historico.ultimoMinistrante, IdMinistrante('b'));
  });

  test('atualiza somente o tom do item e valida a Lista', () async {
    final lista = ListaCulto(id: IdListaCulto('lista'), nome: 'Culto');
    final item = ItemListaCulto(
      id: IdItemListaCulto('item'),
      idLista: lista.id,
      idMusica: IdMusica('m'),
      idVersaoMusica: IdVersaoMusica('v'),
      posicao: 0,
      tom: _tomPreferido,
    );
    final outro = ItemListaCulto(
      id: IdItemListaCulto('outro'),
      idLista: lista.id,
      idMusica: IdMusica('outra'),
      idVersaoMusica: IdVersaoMusica('vo'),
      posicao: 1,
      tom: _tomOriginal,
    );
    final listas = _ListasFake(lista, [item, outro]);

    final atualizado = await AtualizarTomItemListaCulto(
      listas,
    ).executar(lista.id, item.id, _tomHistorico);

    expect(atualizado.idVersaoMusica, item.idVersaoMusica);
    expect(atualizado.posicao, item.posicao);
    expect(atualizado.tom, _tomHistorico);
    expect(listas.itens.last, outro);
    await expectLater(
      AtualizarTomItemListaCulto(listas).executar(
        IdListaCulto('outra-lista'),
        item.id,
        _tomHistorico,
      ),
      throwsA(anyOf(isA<ItemListaCultoNaoEncontrado>(), isA<Error>())),
    );
  });
}

AdicionarMusicasAListaCulto _caso({
  required _ListasFake listas,
  required _PrincipaisFake principais,
  required _HistoricoFake historico,
  required _PreferenciasFake preferencias,
  required _VersoesFake versoes,
}) => AdicionarMusicasAListaCulto(
  repositorioListas: listas,
  geradorId: _GeradorSequencial(),
  consultaVersoesPrincipais: principais,
  consultaHistorico: historico,
  consultaPreferencias: preferencias,
  repositorioVersoes: versoes,
);

VersaoMusica _versao(String idMusica, String idVersao, String tom) =>
    VersaoMusica(
      id: IdVersaoMusica(idVersao),
      idMusica: IdMusica(idMusica),
      nome: 'Principal',
      documento: ParserDocumentoChordPro().interpretar(
        '{title: Música}\n{artist: Artista}\n{key: $tom}\n[C]Letra',
      ),
      principal: true,
      arquivada: false,
    );

class _ListasFake implements RepositorioListasCulto {
  _ListasFake(this.lista, [Iterable<ItemListaCulto> itens = const []])
    : itens = List.of(itens);

  ListaCulto lista;
  final List<ItemListaCulto> itens;
  var obtencoesLista = 0;
  var listagensItens = 0;
  var inclusoesBatch = 0;

  @override
  Future<ListaCulto?> obterPorId(IdListaCulto id) async {
    obtencoesLista++;
    return id == lista.id ? lista : null;
  }

  @override
  Future<List<ItemListaCulto>> listarItens(IdListaCulto idLista) async {
    listagensItens++;
    return idLista == lista.id ? List.of(itens) : const [];
  }

  @override
  Future<void> adicionarItens(List<ItemListaCulto> novos) async {
    inclusoesBatch++;
    itens.addAll(novos);
  }

  @override
  Future<void> atualizarTomItem(
    IdListaCulto idLista,
    IdItemListaCulto idItem,
    Tom tom,
  ) async {
    final indice = itens.indexWhere(
      (item) => item.idLista == idLista && item.id == idItem,
    );
    if (indice < 0) throw ItemListaCultoNaoEncontrado(idItem);
    final item = itens[indice];
    itens[indice] = ItemListaCulto(
      id: item.id,
      idLista: item.idLista,
      idMusica: item.idMusica,
      idVersaoMusica: item.idVersaoMusica,
      posicao: item.posicao,
      tom: tom,
    );
  }

  @override
  Future<void> atualizarContexto(
    IdListaCulto id, {
    required DataCulto? data,
    required IdMinistrante? idMinistrante,
    String? nome,
  }) async {
    lista = ListaCulto(
      id: lista.id,
      nome: nome ?? lista.nome,
      data: data,
      idMinistrante: idMinistrante,
      criadaEm: lista.criadaEm,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _PrincipaisFake implements ConsultaVersoesPrincipais {
  _PrincipaisFake(this.valores);
  final Map<IdMusica, IdVersaoMusica> valores;
  var chamadas = 0;

  @override
  Future<Map<IdMusica, IdVersaoMusica>> consultar(
    Set<IdMusica> idsMusicas,
  ) async {
    chamadas++;
    return {for (final id in idsMusicas) id: ?valores[id]};
  }
}

class _HistoricoFake implements ConsultaUltimosTonsHistoricos {
  _HistoricoFake(this.valores);
  final Map<IdVersaoMusica, Tom> valores;
  var chamadas = 0;
  IdMinistrante? ultimoMinistrante;

  @override
  Future<Map<IdVersaoMusica, Tom>> consultar({
    required IdMinistrante idMinistrante,
    required Set<IdVersaoMusica> idsVersoes,
    RecorteHistoricoLista? recorte,
  }) async {
    chamadas++;
    ultimoMinistrante = idMinistrante;
    return {for (final id in idsVersoes) id: ?valores[id]};
  }
}

class _PreferenciasFake implements ConsultaPreferenciasTomExecucao {
  _PreferenciasFake(this.valores);
  final Map<IdVersaoMusica, Tom> valores;
  var chamadas = 0;

  @override
  Future<Map<IdVersaoMusica, Tom>> consultar(
    Set<IdVersaoMusica> idsVersoes,
  ) async {
    chamadas++;
    return {for (final id in idsVersoes) id: ?valores[id]};
  }
}

class _VersoesFake implements RepositorioVersoesMusicas {
  _VersoesFake(this.versoes);
  final Map<IdVersaoMusica, VersaoMusica> versoes;
  final Map<IdVersaoMusica, int> leituras = {};

  @override
  Future<VersaoMusica?> obterVersaoPorId(IdVersaoMusica id) async {
    leituras[id] = (leituras[id] ?? 0) + 1;
    return versoes[id];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _GeradorSequencial implements GeradorIdItemListaCulto {
  var proximo = 0;

  @override
  IdItemListaCulto gerar() => IdItemListaCulto('novo-${proximo++}');
}
