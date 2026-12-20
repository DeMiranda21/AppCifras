import '../../dominio/entidades/lista_culto.dart';
import '../../dominio/objetos_de_valor/id_item_lista_culto.dart';
import '../../dominio/objetos_de_valor/id_musica.dart';
import '../../dominio/objetos_de_valor/id_versao_musica.dart';
import '../../dominio/objetos_de_valor/tom.dart';

class CultoNoHistorico {
  const CultoNoHistorico({
    required this.lista,
    required this.ministrante,
    required this.itens,
  });

  final ListaCulto lista;
  final String? ministrante;
  final List<OcorrenciaNoHistorico> itens;
}

class OcorrenciaNoHistorico {
  const OcorrenciaNoHistorico({
    required this.idItem,
    required this.idMusica,
    required this.titulo,
    required this.artista,
    required this.idVersao,
    required this.versao,
    required this.tom,
  });

  final IdItemListaCulto idItem;
  final IdMusica idMusica;
  final String titulo;
  final String artista;
  final IdVersaoMusica idVersao;
  final String versao;
  final Tom? tom;
}

abstract interface class ConsultaHistoricoCultos {
  Future<List<CultoNoHistorico>> consultar({IdMusica? idMusica});
}
