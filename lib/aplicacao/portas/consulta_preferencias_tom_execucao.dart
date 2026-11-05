import '../../dominio/objetos_de_valor/id_versao_musica.dart';
import '../../dominio/objetos_de_valor/tom.dart';

abstract interface class ConsultaPreferenciasTomExecucao {
  Future<Map<IdVersaoMusica, Tom>> consultar(
    Set<IdVersaoMusica> idsVersoes,
  );
}
