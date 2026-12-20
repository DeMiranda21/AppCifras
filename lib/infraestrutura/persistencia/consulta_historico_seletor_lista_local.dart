import 'package:drift/drift.dart';

import '../../aplicacao/portas/consulta_historico_seletor_lista.dart';
import '../../aplicacao/portas/recorte_historico_lista.dart';
import '../../dominio/objetos_de_valor/data_culto.dart';
import '../../dominio/objetos_de_valor/id_ministrante.dart';
import '../../dominio/objetos_de_valor/id_musica.dart';
import '../../dominio/objetos_de_valor/id_versao_musica.dart';
import '../../dominio/objetos_de_valor/tom.dart';
import 'banco_biblioteca.dart';
import 'codec_data_culto_persistencia.dart';
import 'codec_tom_persistencia.dart';

class ConsultaHistoricoSeletorListaLocal
    implements ConsultaHistoricoSeletorLista {
  const ConsultaHistoricoSeletorListaLocal(this._banco);

  final BancoBiblioteca _banco;

  @override
  Future<HistoricoSeletorLista> consultar(
    IdMinistrante idMinistrante,
    RecorteHistoricoLista recorte,
  ) async {
    const codecData = CodecDataCultoPersistencia();
    final linhas = await _banco
        .customSelect(
          '''
      WITH ocorrencias AS (
        SELECT i.id_musica, i.id_versao_musica, i.tom, l.data, l.criada_em
        FROM listas_culto l
        JOIN itens_lista_culto i ON i.id_lista = l.id
        WHERE l.id_ministrante = ? AND l.id <> ?
          AND (l.data IS NULL OR l.data <= ?)
      ),
      tons_ordenados AS (
        SELECT id_versao_musica, tom,
          ROW_NUMBER() OVER (
            PARTITION BY id_versao_musica ORDER BY data DESC, criada_em DESC
          ) AS ordem
        FROM ocorrencias
        WHERE data IS NOT NULL AND tom IS NOT NULL
      )
      SELECT id_musica, MAX(data) AS data, NULL AS id_versao_musica, NULL AS tom
      FROM ocorrencias GROUP BY id_musica
      UNION ALL
      SELECT NULL, NULL, id_versao_musica, tom
      FROM tons_ordenados WHERE ordem = 1
      ''',
          variables: [
            Variable.withString(idMinistrante.valor),
            Variable.withString(recorte.excluirLista.valor),
            Variable.withInt(codecData.codificar(recorte.ate)),
          ],
          readsFrom: {_banco.listasCulto, _banco.itensListaCulto},
        )
        .get();
    const codecTom = CodecTomPersistencia();
    final utilizacoes = <IdMusica, DataCulto>{};
    final comOcorrencia = <IdMusica>{};
    final tons = <IdVersaoMusica, Tom>{};
    for (final linha in linhas) {
      final idMusica = linha.readNullable<String>('id_musica');
      if (idMusica != null) {
        final id = IdMusica(idMusica);
        comOcorrencia.add(id);
        final data = linha.readNullable<int>('data');
        if (data != null) utilizacoes[id] = codecData.decodificar(data);
      } else {
        tons[IdVersaoMusica(linha.read<String>('id_versao_musica'))] = codecTom
            .decodificar(linha.read<String>('tom'));
      }
    }
    return HistoricoSeletorLista(
      ultimasUtilizacoes: Map.unmodifiable(utilizacoes),
      ultimosTons: Map.unmodifiable(tons),
      musicasComOcorrencia: Set.unmodifiable(comOcorrencia),
    );
  }
}
