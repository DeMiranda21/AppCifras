import '../../dominio/objetos_de_valor/data_culto.dart';
import '../../dominio/objetos_de_valor/id_ministrante.dart';
import '../../dominio/objetos_de_valor/id_musica.dart';
import '../../dominio/objetos_de_valor/id_versao_musica.dart';
import '../../dominio/objetos_de_valor/tom.dart';

class HistoricoSeletorLista {
  const HistoricoSeletorLista({
    required this.ultimasUtilizacoes,
    required this.ultimosTons,
  });

  final Map<IdMusica, DataCulto> ultimasUtilizacoes;
  final Map<IdVersaoMusica, Tom> ultimosTons;
}

abstract interface class ConsultaHistoricoSeletorLista {
  Future<HistoricoSeletorLista> consultar(IdMinistrante idMinistrante);
}
