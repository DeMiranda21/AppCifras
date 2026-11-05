import '../../dominio/objetos_de_valor/id_musica.dart';
import '../../dominio/objetos_de_valor/id_versao_musica.dart';

abstract interface class ConsultaVersoesPrincipais {
  Future<Map<IdMusica, IdVersaoMusica>> consultar(Set<IdMusica> idsMusicas);
}
