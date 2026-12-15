import '../../dominio/entidades/item_lista_culto.dart';
import '../../dominio/entidades/lista_culto.dart';
import '../../dominio/erros/item_lista_culto_nao_encontrado.dart';
import '../../dominio/erros/lista_culto_nao_encontrada.dart';
import '../../dominio/erros/musica_nao_encontrada.dart';
import '../../dominio/objetos_de_valor/data_culto.dart';
import '../../dominio/objetos_de_valor/id_item_lista_culto.dart';
import '../../dominio/objetos_de_valor/id_lista_culto.dart';
import '../../dominio/objetos_de_valor/id_ministrante.dart';
import '../../dominio/objetos_de_valor/id_musica.dart';
import '../../dominio/objetos_de_valor/id_versao_musica.dart';
import '../../dominio/objetos_de_valor/tom.dart';
import '../../dominio/repositorios/repositorio_listas_culto.dart';
import 'banco_biblioteca.dart';
import 'codec_data_culto_persistencia.dart';
import 'codec_tom_persistencia.dart';

class RepositorioListasCultoLocal implements RepositorioListasCulto {
  const RepositorioListasCultoLocal(
    this._banco, {
    this._codecData = const CodecDataCultoPersistencia(),
    this._codecTom = const CodecTomPersistencia(),
  });

  final BancoBiblioteca _banco;
  final CodecDataCultoPersistencia _codecData;
  final CodecTomPersistencia _codecTom;

  @override
  Future<void> salvar(ListaCulto lista) => _banco.inserirListaCulto(
    id: lista.id.valor,
    nome: lista.nome,
    data: lista.data == null ? null : _codecData.codificar(lista.data!),
    idMinistrante: lista.idMinistrante?.valor,
    criadaEm: lista.criadaEm,
  );

  @override
  Future<ListaCulto?> obterPorId(IdListaCulto id) async {
    final lista = await _banco.obterListaCultoPorId(id.valor);
    if (lista == null) {
      return null;
    }
    return _mapearLista(lista);
  }

  @override
  Future<List<ListaCulto>> listar() async {
    final listas = await _banco.listarListasCulto();
    return listas.map(_mapearLista).toList(growable: false);
  }

  @override
  Future<void> renomear(IdListaCulto id, String nome) async {
    final lista = ListaCulto(id: id, nome: nome);
    final linhasAtualizadas = await _banco.renomearListaCulto(
      id: lista.id.valor,
      nome: lista.nome,
    );
    if (linhasAtualizadas != 1) {
      throw ListaCultoNaoEncontrada(id);
    }
  }

  @override
  Future<void> atualizarContexto(
    IdListaCulto id, {
    required DataCulto? data,
    required IdMinistrante? idMinistrante,
    String? nome,
  }) async {
    final nomeValidado = nome == null
        ? null
        : ListaCulto(id: id, nome: nome).nome;
    final linhasAtualizadas = await _banco.atualizarContextoListaCulto(
      id: id.valor,
      data: data == null ? null : _codecData.codificar(data),
      idMinistrante: idMinistrante?.valor,
      nome: nomeValidado,
    );
    if (linhasAtualizadas != 1) throw ListaCultoNaoEncontrada(id);
  }

  @override
  Future<void> excluir(IdListaCulto id) async {
    final linhasExcluidas = await _banco.excluirListaCulto(id.valor);
    if (linhasExcluidas != 1) {
      throw ListaCultoNaoEncontrada(id);
    }
  }

  @override
  Future<List<ItemListaCulto>> listarItens(IdListaCulto idLista) async {
    await _exigirLista(idLista);
    final itens = await _banco.listarItensListaCulto(idLista.valor);
    return itens
        .map(
          (item) => ItemListaCulto(
            id: IdItemListaCulto(item.id),
            idLista: IdListaCulto(item.idLista),
            idMusica: IdMusica(item.idMusica),
            idVersaoMusica: IdVersaoMusica(item.idVersaoMusica),
            posicao: item.posicao,
            tom: item.tom == null ? null : _codecTom.decodificar(item.tom!),
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<void> adicionarItem(ItemListaCulto item) => adicionarItens([item]);

  @override
  Future<void> adicionarItens(List<ItemListaCulto> itens) async {
    if (itens.isEmpty) return;
    final idLista = itens.first.idLista;
    await _banco.executarEmTransacao(() async {
      await _exigirLista(idLista);
      final existentes = await _banco.listarItensListaCulto(idLista.valor);
      final idsItens = <IdItemListaCulto>{};
      for (var indice = 0; indice < itens.length; indice++) {
        final item = itens[indice];
        if (item.idLista != idLista) {
          throw ArgumentError('Todos os itens devem pertencer à mesma Lista.');
        }
        if (!idsItens.add(item.id)) {
          throw ArgumentError('O lote contém IDs de item repetidos.');
        }
        final posicaoEsperada = existentes.length + indice;
        if (item.posicao != posicaoEsperada) {
          throw ArgumentError.value(
            item.posicao,
            'item.posicao',
            'Novos itens devem ser adicionados ao final da lista.',
          );
        }
      }
      final idsMusicas = itens.map((item) => item.idMusica).toSet();
      final musicas = await _banco.listarMusicasPorIds(
        idsMusicas.map((id) => id.valor),
      );
      final idsEncontrados = musicas.map((musica) => musica.id).toSet();
      for (final idMusica in idsMusicas) {
        if (!idsEncontrados.contains(idMusica.valor)) {
          throw MusicaNaoEncontrada(idMusica);
        }
      }
      for (final item in itens) {
        await _banco.inserirItemListaCulto(
          id: item.id.valor,
          idLista: item.idLista.valor,
          idMusica: item.idMusica.valor,
          idVersaoMusica: item.idVersaoMusica.valor,
          posicao: item.posicao,
          tom: item.tom == null ? null : _codecTom.codificar(item.tom!),
        );
      }
    });
  }

  @override
  Future<void> removerItem(
    IdListaCulto idLista,
    IdItemListaCulto idItem,
  ) async {
    await _exigirLista(idLista);
    final removidos = await _banco.removerItemListaCulto(
      idLista: idLista.valor,
      idItem: idItem.valor,
    );
    if (removidos != 1) {
      throw ItemListaCultoNaoEncontrado(idItem);
    }
  }

  @override
  Future<void> atualizarVersaoItem(
    IdListaCulto idLista,
    IdItemListaCulto idItem,
    IdVersaoMusica idVersaoMusica,
  ) async {
    await _exigirLista(idLista);
    final atualizados = await _banco.atualizarVersaoItemListaCulto(
      idLista: idLista.valor,
      idItem: idItem.valor,
      idVersaoMusica: idVersaoMusica.valor,
    );
    if (atualizados != 1) throw ItemListaCultoNaoEncontrado(idItem);
  }

  @override
  Future<void> atualizarTomItem(
    IdListaCulto idLista,
    IdItemListaCulto idItem,
    Tom tom,
  ) async {
    await _exigirLista(idLista);
    final atualizados = await _banco.atualizarTomItemListaCulto(
      idLista: idLista.valor,
      idItem: idItem.valor,
      tom: _codecTom.codificar(tom),
    );
    if (atualizados != 1) throw ItemListaCultoNaoEncontrado(idItem);
  }

  @override
  Future<void> reordenarItens(
    IdListaCulto idLista,
    List<IdItemListaCulto> ordem,
  ) async {
    await _exigirLista(idLista);
    final itens = await _banco.listarItensListaCulto(idLista.valor);
    final idsAtuais = itens.map((item) => item.id).toSet();
    final idsInformados = ordem.map((id) => id.valor).toSet();
    if (ordem.length != itens.length ||
        idsInformados.length != ordem.length ||
        !idsInformados.containsAll(idsAtuais) ||
        !idsAtuais.containsAll(idsInformados)) {
      throw ArgumentError.value(
        ordem,
        'ordem',
        'A ordem deve conter exatamente todos os itens da lista, sem repetição.',
      );
    }
    await _banco.reordenarItensListaCulto(
      idLista: idLista.valor,
      idsNaOrdem: ordem.map((id) => id.valor).toList(growable: false),
    );
  }

  Future<void> _exigirLista(IdListaCulto id) async {
    if (await _banco.obterListaCultoPorId(id.valor) == null) {
      throw ListaCultoNaoEncontrada(id);
    }
  }

  ListaCulto _mapearLista(ListasCultoData lista) => ListaCulto(
    id: IdListaCulto(lista.id),
    nome: lista.nome,
    data: lista.data == null ? null : _codecData.decodificar(lista.data!),
    idMinistrante: lista.idMinistrante == null
        ? null
        : IdMinistrante(lista.idMinistrante!),
    criadaEm: lista.criadaEm,
  );
}
