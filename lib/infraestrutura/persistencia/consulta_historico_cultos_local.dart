import 'package:drift/drift.dart';

import '../../aplicacao/portas/consulta_historico_cultos.dart';
import '../../dominio/entidades/lista_culto.dart';
import '../../dominio/objetos_de_valor/id_item_lista_culto.dart';
import '../../dominio/objetos_de_valor/id_lista_culto.dart';
import '../../dominio/objetos_de_valor/id_ministrante.dart';
import '../../dominio/objetos_de_valor/id_musica.dart';
import '../../dominio/objetos_de_valor/id_versao_musica.dart';
import 'banco_biblioteca.dart';
import 'codec_data_culto_persistencia.dart';
import 'codec_tom_persistencia.dart';

class ConsultaHistoricoCultosLocal implements ConsultaHistoricoCultos {
  const ConsultaHistoricoCultosLocal(this._banco);

  final BancoBiblioteca _banco;

  @override
  Future<List<CultoNoHistorico>> consultar({IdMusica? idMusica}) async {
    final linhas = await _banco
        .customSelect(
          '''
      SELECT l.id, l.nome, l.data, l.id_ministrante, mi.nome AS ministrante,
        i.id AS id_item, i.id_musica, m.titulo, m.artista,
        i.id_versao_musica, v.nome AS versao, i.tom
      FROM listas_culto l
      LEFT JOIN ministrantes mi ON mi.id = l.id_ministrante
      LEFT JOIN itens_lista_culto i ON i.id_lista = l.id
      LEFT JOIN indice_musicas m ON m.id = i.id_musica
      LEFT JOIN versoes_musicas v ON v.id = i.id_versao_musica
      ${idMusica == null ? '' : 'WHERE i.id_musica = ?'}
      ORDER BY l.data DESC, l.criada_em DESC, l.id, i.posicao
      ''',
          variables: [
            if (idMusica != null) Variable.withString(idMusica.valor),
          ],
          readsFrom: {
            _banco.listasCulto,
            _banco.ministrantes,
            _banco.itensListaCulto,
            _banco.indiceMusicas,
            _banco.versoesMusicas,
          },
        )
        .get();
    const codecData = CodecDataCultoPersistencia();
    const codecTom = CodecTomPersistencia();
    final cultos = <IdListaCulto, CultoNoHistorico>{};
    for (final linha in linhas) {
      final id = IdListaCulto(linha.read<String>('id'));
      final culto = cultos.putIfAbsent(id, () {
        final data = linha.readNullable<int>('data');
        final idMinistrante = linha.readNullable<String>('id_ministrante');
        return CultoNoHistorico(
          lista: ListaCulto(
            id: id,
            nome: linha.read<String>('nome'),
            data: data == null ? null : codecData.decodificar(data),
            idMinistrante: idMinistrante == null
                ? null
                : IdMinistrante(idMinistrante),
          ),
          ministrante: linha.readNullable<String>('ministrante'),
          itens: [],
        );
      });
      final idMusica = linha.readNullable<String>('id_musica');
      if (idMusica == null) continue;
      final tom = linha.readNullable<String>('tom');
      culto.itens.add(
        OcorrenciaNoHistorico(
          idItem: IdItemListaCulto(linha.read<String>('id_item')),
          idMusica: IdMusica(idMusica),
          titulo: linha.readNullable<String>('titulo') ?? 'Música indisponível',
          artista: linha.readNullable<String>('artista') ?? '',
          idVersao: IdVersaoMusica(linha.read<String>('id_versao_musica')),
          versao: linha.readNullable<String>('versao') ?? 'Versão indisponível',
          tom: tom == null ? null : codecTom.decodificar(tom),
        ),
      );
    }
    return cultos.values.toList(growable: false);
  }
}
