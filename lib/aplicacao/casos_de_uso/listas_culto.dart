import '../../dominio/entidades/item_lista_culto.dart';
import '../../dominio/entidades/lista_culto.dart';
import '../../dominio/erros/item_lista_culto_nao_encontrado.dart';
import '../../dominio/erros/lista_culto_nao_encontrada.dart';
import '../../dominio/erros/ministrante_nao_encontrado.dart';
import '../../dominio/erros/versao_musica_nao_encontrada.dart';
import '../../dominio/objetos_de_valor/id_item_lista_culto.dart';
import '../../dominio/objetos_de_valor/id_lista_culto.dart';
import '../../dominio/objetos_de_valor/data_culto.dart';
import '../../dominio/objetos_de_valor/id_musica.dart';
import '../../dominio/objetos_de_valor/id_ministrante.dart';
import '../../dominio/objetos_de_valor/id_versao_musica.dart';
import '../../dominio/objetos_de_valor/tom.dart';
import '../../dominio/repositorios/repositorio_listas_culto.dart';
import '../../dominio/repositorios/repositorio_ministrantes.dart';
import '../../dominio/repositorios/repositorio_versoes_musicas.dart';
import '../portas/consulta_detalhe_lista_culto.dart';
import '../portas/gerador_id_item_lista_culto.dart';
import '../portas/gerador_id_lista_culto.dart';
import '../portas/consulta_preferencias_tom_execucao.dart';
import '../portas/consulta_ultimos_tons_historicos.dart';
import '../portas/consulta_versoes_principais.dart';
import '../portas/recorte_historico_lista.dart';

class CriarListaCulto {
  CriarListaCulto(
    this._repositorio,
    this._geradorId, {
    DateTime Function()? agora,
  }) : _agora = agora ?? DateTime.now;

  final RepositorioListasCulto _repositorio;
  final GeradorIdListaCulto _geradorId;
  final DateTime Function() _agora;

  Future<ListaCulto> executar(
    String nome, {
    DataCulto? data,
    IdMinistrante? idMinistrante,
  }) async {
    final lista = ListaCulto(
      id: _geradorId.gerar(),
      nome: nome,
      data: data,
      idMinistrante: idMinistrante,
      criadaEm: _agora().toUtc(),
    );
    await _repositorio.salvar(lista);
    return lista;
  }
}

class ListarListasCulto {
  const ListarListasCulto(this._repositorio);

  final RepositorioListasCulto _repositorio;

  Future<List<ListaCulto>> executar() => _repositorio.listar();
}

class ObterListaCulto {
  const ObterListaCulto(this._repositorio);

  final RepositorioListasCulto _repositorio;

  Future<ListaCulto?> executar(IdListaCulto id) => _repositorio.obterPorId(id);
}

class RenomearListaCulto {
  const RenomearListaCulto(this._repositorio);

  final RepositorioListasCulto _repositorio;

  Future<void> executar(IdListaCulto id, String nome) =>
      _repositorio.renomear(id, nome);
}

class AtualizarContextoListaCulto {
  const AtualizarContextoListaCulto(this._listas, this._ministrantes);

  final RepositorioListasCulto _listas;
  final RepositorioMinistrantes _ministrantes;

  Future<ListaCulto> executar(
    IdListaCulto id, {
    required DataCulto? data,
    required IdMinistrante? idMinistrante,
    String? nome,
  }) async {
    final atual = await _listas.obterPorId(id);
    if (atual == null) throw ListaCultoNaoEncontrada(id);

    if (idMinistrante != null &&
        await _ministrantes.obterPorId(idMinistrante) == null) {
      throw MinistranteNaoEncontrado(idMinistrante);
    }

    final editada = ListaCulto(
      id: atual.id,
      nome: nome ?? atual.nome,
      data: data,
      idMinistrante: idMinistrante,
      criadaEm: atual.criadaEm,
    );
    await _listas.atualizarContexto(
      id,
      data: data,
      idMinistrante: idMinistrante,
      nome: nome == null ? null : editada.nome,
    );
    return editada;
  }
}

class ExcluirListaCulto {
  const ExcluirListaCulto(this._repositorio);

  final RepositorioListasCulto _repositorio;

  Future<void> executar(IdListaCulto id) => _repositorio.excluir(id);
}

class ListarItensListaCulto {
  const ListarItensListaCulto(this._repositorio);

  final RepositorioListasCulto _repositorio;

  Future<List<ItemListaCulto>> executar(IdListaCulto idLista) =>
      _repositorio.listarItens(idLista);
}

class CarregarDetalheListaCulto {
  const CarregarDetalheListaCulto(this._consulta);

  final ConsultaDetalheListaCulto _consulta;

  Future<List<ItemDetalheListaCulto>> executar(IdListaCulto idLista) =>
      _consulta.carregar(idLista);
}

class ResultadoAdicaoMusicasAListaCulto {
  const ResultadoAdicaoMusicasAListaCulto({
    required this.adicionadas,
    required this.ignoradas,
  });

  final List<ItemListaCulto> adicionadas;
  final Set<IdMusica> ignoradas;
}

class AdicionarMusicasAListaCulto {
  const AdicionarMusicasAListaCulto({
    required RepositorioListasCulto repositorioListas,
    required this.geradorId,
    required ConsultaVersoesPrincipais consultaVersoesPrincipais,
    required ConsultaUltimosTonsHistoricos consultaHistorico,
    required ConsultaPreferenciasTomExecucao consultaPreferencias,
    required RepositorioVersoesMusicas repositorioVersoes,
  }) : _listas = repositorioListas,
       _versoesPrincipais = consultaVersoesPrincipais,
       _historico = consultaHistorico,
       _preferencias = consultaPreferencias,
       _versoes = repositorioVersoes;

  final RepositorioListasCulto _listas;
  final GeradorIdItemListaCulto geradorId;
  final ConsultaVersoesPrincipais _versoesPrincipais;
  final ConsultaUltimosTonsHistoricos _historico;
  final ConsultaPreferenciasTomExecucao _preferencias;
  final RepositorioVersoesMusicas _versoes;

  Future<ResultadoAdicaoMusicasAListaCulto> executar(
    IdListaCulto idLista,
    Iterable<IdMusica> idsMusicas, {
    bool ignorarJaPresentes = true,
    DateTime? referenciaHistorico,
  }) async {
    final lista = await _listas.obterPorId(idLista);
    if (lista == null) throw ListaCultoNaoEncontrada(idLista);
    final existentes = await _listas.listarItens(idLista);
    final idsExistentes = existentes.map((item) => item.idMusica).toSet();
    final selecionadas = <IdMusica>[];
    final vistas = <IdMusica>{};
    final ignoradas = <IdMusica>{};
    for (final idMusica in idsMusicas) {
      if (!vistas.add(idMusica)) {
        ignoradas.add(idMusica);
      } else if (ignorarJaPresentes && idsExistentes.contains(idMusica)) {
        ignoradas.add(idMusica);
      } else {
        selecionadas.add(idMusica);
      }
    }
    if (selecionadas.isEmpty) {
      return ResultadoAdicaoMusicasAListaCulto(
        adicionadas: const [],
        ignoradas: Set.unmodifiable(ignoradas),
      );
    }

    final principais = await _versoesPrincipais.consultar(selecionadas.toSet());
    for (final idMusica in selecionadas) {
      if (!principais.containsKey(idMusica)) {
        throw StateError('Música sem versão principal: ${idMusica.valor}.');
      }
    }
    final idsVersoes = principais.values.toSet();
    var historico = const <IdVersaoMusica, Tom>{};
    if (lista.idMinistrante case final idMinistrante?) {
      try {
        historico = await _historico.consultar(
          idMinistrante: idMinistrante,
          idsVersoes: idsVersoes,
          recorte: recorteHistoricoLista(
            lista,
            referenciaHistorico ?? DateTime.now(),
          ),
        );
      } on Exception {
        // Histórico indisponível mantém os fallbacks locais de inclusão.
      }
    }
    final semHistorico = idsVersoes.difference(historico.keys.toSet());
    final preferencias = await _preferencias.consultar(semHistorico);
    final semPreferencia = semHistorico.difference(preferencias.keys.toSet());
    final originais = <IdVersaoMusica, Tom>{};
    await Future.wait(
      semPreferencia.map((idVersao) async {
        final versao = await _versoes.obterVersaoPorId(idVersao);
        if (versao == null) throw VersaoMusicaNaoEncontrada(idVersao);
        originais[idVersao] = versao.tomOriginal;
      }),
    );

    final adicionadas = <ItemListaCulto>[];
    for (var indice = 0; indice < selecionadas.length; indice++) {
      final idMusica = selecionadas[indice];
      final idVersao = principais[idMusica]!;
      adicionadas.add(
        ItemListaCulto(
          id: geradorId.gerar(),
          idLista: idLista,
          idMusica: idMusica,
          idVersaoMusica: idVersao,
          posicao: existentes.length + indice,
          tom:
              historico[idVersao] ??
              preferencias[idVersao] ??
              originais[idVersao],
        ),
      );
    }
    await _listas.adicionarItens(adicionadas);
    return ResultadoAdicaoMusicasAListaCulto(
      adicionadas: List.unmodifiable(adicionadas),
      ignoradas: Set.unmodifiable(ignoradas),
    );
  }
}

class AdicionarMusicaAListaCulto {
  const AdicionarMusicaAListaCulto(this._adicionarEmLote);

  final AdicionarMusicasAListaCulto _adicionarEmLote;

  Future<ItemListaCulto> executar(
    IdListaCulto idLista,
    IdMusica idMusica,
  ) async {
    final resultado = await _adicionarEmLote.executar(idLista, [
      idMusica,
    ], ignorarJaPresentes: false);
    return resultado.adicionadas.single;
  }
}

class AtualizarTomItemListaCulto {
  const AtualizarTomItemListaCulto(this._listas);

  final RepositorioListasCulto _listas;

  Future<ItemListaCulto> executar(
    IdListaCulto idLista,
    IdItemListaCulto idItem,
    Tom tom,
  ) async {
    final itens = await _listas.listarItens(idLista);
    ItemListaCulto? item;
    for (final candidato in itens) {
      if (candidato.id == idItem) item = candidato;
    }
    if (item == null) throw ItemListaCultoNaoEncontrado(idItem);
    await _listas.atualizarTomItem(idLista, idItem, tom);
    return ItemListaCulto(
      id: item.id,
      idLista: item.idLista,
      idMusica: item.idMusica,
      idVersaoMusica: item.idVersaoMusica,
      posicao: item.posicao,
      tom: tom,
    );
  }
}

class RemoverItemListaCulto {
  const RemoverItemListaCulto(this._repositorio);

  final RepositorioListasCulto _repositorio;

  Future<void> executar(IdListaCulto idLista, IdItemListaCulto idItem) =>
      _repositorio.removerItem(idLista, idItem);
}

class TrocarVersaoItemListaCulto {
  const TrocarVersaoItemListaCulto(this._listas, this._versoes);

  final RepositorioListasCulto _listas;
  final RepositorioVersoesMusicas _versoes;

  Future<ItemListaCulto> executar(
    IdListaCulto idLista,
    IdItemListaCulto idItem,
    IdVersaoMusica idVersaoMusica,
  ) async {
    final itens = await _listas.listarItens(idLista);
    ItemListaCulto? item;
    for (final candidato in itens) {
      if (candidato.id == idItem) item = candidato;
    }
    if (item == null) throw ItemListaCultoNaoEncontrado(idItem);

    final versao = await _versoes.obterVersaoPorId(idVersaoMusica);
    if (versao == null) throw VersaoMusicaNaoEncontrada(idVersaoMusica);
    if (versao.idMusica != item.idMusica) {
      throw ArgumentError('A versão deve pertencer à música do item.');
    }
    if (versao.arquivada) {
      throw ArgumentError('Uma versão arquivada não pode ser selecionada.');
    }
    if (item.idVersaoMusica == versao.id) return item;

    await _listas.atualizarVersaoItem(idLista, idItem, versao.id);
    return ItemListaCulto(
      id: item.id,
      idLista: item.idLista,
      idMusica: item.idMusica,
      idVersaoMusica: versao.id,
      posicao: item.posicao,
      tom: item.tom,
    );
  }
}

class ReordenarItensListaCulto {
  const ReordenarItensListaCulto(this._repositorio);

  final RepositorioListasCulto _repositorio;

  Future<void> executar(IdListaCulto idLista, List<IdItemListaCulto> ordem) =>
      _repositorio.reordenarItens(idLista, ordem);
}
