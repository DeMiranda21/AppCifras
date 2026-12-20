import '../../aplicacao/portas/consulta_ultimos_tons_historicos.dart';
import '../../aplicacao/portas/recorte_historico_lista.dart';
import '../../dominio/objetos_de_valor/id_ministrante.dart';
import '../../dominio/objetos_de_valor/id_versao_musica.dart';
import '../../dominio/objetos_de_valor/tom.dart';
import 'banco_biblioteca.dart';
import 'codec_data_culto_persistencia.dart';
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
    RecorteHistoricoLista? recorte,
  }) async {
    if (idsVersoes.isEmpty) return const {};
    final registros = await _banco.listarTonsHistoricosOrdenados(
      idMinistrante: idMinistrante.valor,
      idsVersoes: idsVersoes.map((id) => id.valor).toSet(),
      excluirLista: recorte?.excluirLista.valor,
      ate: recorte == null
          ? null
          : const CodecDataCultoPersistencia().codificar(recorte.ate),
    );
    final resultado = <IdVersaoMusica, Tom>{};
    for (final registro in registros) {
      final id = IdVersaoMusica(registro.idVersaoMusica);
      resultado.putIfAbsent(id, () => codecTom.decodificar(registro.tom));
    }
    return Map.unmodifiable(resultado);
  }
}
