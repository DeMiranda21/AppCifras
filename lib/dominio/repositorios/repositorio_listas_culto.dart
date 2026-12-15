import '../entidades/item_lista_culto.dart';
import '../entidades/lista_culto.dart';
import '../objetos_de_valor/id_item_lista_culto.dart';
import '../objetos_de_valor/id_lista_culto.dart';
import '../objetos_de_valor/data_culto.dart';
import '../objetos_de_valor/id_ministrante.dart';
import '../objetos_de_valor/id_versao_musica.dart';
import '../objetos_de_valor/tom.dart';

abstract interface class RepositorioListasCulto {
  Future<void> salvar(ListaCulto lista);

  Future<ListaCulto?> obterPorId(IdListaCulto id);

  Future<List<ListaCulto>> listar();

  Future<void> renomear(IdListaCulto id, String nome);

  Future<void> atualizarContexto(
    IdListaCulto id, {
    required DataCulto? data,
    required IdMinistrante? idMinistrante,
    String? nome,
  });

  Future<void> excluir(IdListaCulto id);

  Future<List<ItemListaCulto>> listarItens(IdListaCulto idLista);

  Future<void> adicionarItem(ItemListaCulto item);

  Future<void> adicionarItens(List<ItemListaCulto> itens);

  Future<void> removerItem(IdListaCulto idLista, IdItemListaCulto idItem);

  Future<void> atualizarVersaoItem(
    IdListaCulto idLista,
    IdItemListaCulto idItem,
    IdVersaoMusica idVersaoMusica,
  );

  Future<void> atualizarTomItem(
    IdListaCulto idLista,
    IdItemListaCulto idItem,
    Tom tom,
  );

  Future<void> reordenarItens(
    IdListaCulto idLista,
    List<IdItemListaCulto> ordem,
  );
}
