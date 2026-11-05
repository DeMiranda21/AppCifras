import '../../aplicacao/portas/consulta_ultimos_tons_historicos.dart';
import '../../dominio/objetos_de_valor/id_ministrante.dart';
import '../../dominio/objetos_de_valor/id_versao_musica.dart';
import '../../dominio/objetos_de_valor/tom.dart';
import 'banco_biblioteca.dart';
import 'codec_tom_persistencia.dart';

class ConsultaUltimosTonsHistoricosLocal
    implements ConsultaUltimosTonsHistoricos {
  const ConsultaUltimosTonsHistoricosLocal(
    this._banco, {
    this.codecTom = const CodecTomPersistencia(),
  });

  final BancoBiblioteca _banco;
  final CodecTomPersistencia codecTom;

  @override
  Future<Map<IdVersaoMusica, Tom>> consultar({
    required IdMinistrante idMinistrante,
    required Set<IdVersaoMusica> idsVersoes,
  }) async {
    if (idsVersoes.isEmpty) return const {};
    final registros = await _banco.listarTonsHistoricosOrdenados(
      idMinistrante: idMinistrante.valor,
      idsVersoes: idsVersoes.map((id) => id.valor).toSet(),
    );
    final resultado = <IdVersaoMusica, Tom>{};
    for (final registro in registros) {
      final id = IdVersaoMusica(registro.idVersaoMusica);
      resultado.putIfAbsent(id, () => codecTom.decodificar(registro.tom));
    }
    return Map.unmodifiable(resultado);
  }
}
