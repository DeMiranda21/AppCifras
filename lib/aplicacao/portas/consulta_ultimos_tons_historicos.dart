import '../../dominio/objetos_de_valor/id_ministrante.dart';
import '../../dominio/objetos_de_valor/id_versao_musica.dart';
import '../../dominio/objetos_de_valor/tom.dart';
import 'recorte_historico_lista.dart';

abstract interface class ConsultaUltimosTonsHistoricos {
  Future<Map<IdVersaoMusica, Tom>> consultar({
    required IdMinistrante idMinistrante,
    required Set<IdVersaoMusica> idsVersoes,
    RecorteHistoricoLista? recorte,
  });
}
