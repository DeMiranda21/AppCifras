import 'package:appcifras/dominio/entidades/item_lista_culto.dart';
import 'package:appcifras/dominio/entidades/lista_culto.dart';
import 'package:appcifras/dominio/entidades/ministrante.dart';
import 'package:appcifras/dominio/objetos_de_valor/data_culto.dart';
import 'package:appcifras/dominio/objetos_de_valor/id_item_lista_culto.dart';
import 'package:appcifras/dominio/objetos_de_valor/id_lista_culto.dart';
import 'package:appcifras/dominio/objetos_de_valor/id_ministrante.dart';
import 'package:appcifras/dominio/objetos_de_valor/id_musica.dart';
import 'package:appcifras/dominio/objetos_de_valor/id_versao_musica.dart';
import 'package:appcifras/dominio/objetos_de_valor/nota.dart';
import 'package:appcifras/dominio/objetos_de_valor/tom.dart';
import 'package:appcifras/infraestrutura/persistencia/banco_biblioteca.dart';
import 'package:appcifras/infraestrutura/persistencia/consulta_ultimos_tons_historicos_local.dart';
import 'package:appcifras/infraestrutura/persistencia/repositorio_listas_culto_local.dart';
import 'package:appcifras/infraestrutura/persistencia/repositorio_ministrantes_local.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

const _tomC = Tom(
  notaFundamental: Nota(nome: NomeNota.c),
  modo: ModoTom.maior,
);
const _tomD = Tom(
  notaFundamental: Nota(nome: NomeNota.d),
  modo: ModoTom.maior,
);
const _tomE = Tom(
  notaFundamental: Nota(nome: NomeNota.e),
  modo: ModoTom.menor,
);

void main() {
  late BancoBiblioteca banco;
  late RepositorioListasCultoLocal listas;
  late ConsultaUltimosTonsHistoricosLocal consulta;

  setUp(() async {
    banco = BancoBiblioteca(NativeDatabase.memory());
    await banco.inicializar();
    listas = RepositorioListasCultoLocal(banco);
    consulta = ConsultaUltimosTonsHistoricosLocal(banco);
    await RepositorioMinistrantesLocal(banco).salvar(
      Ministrante(
        id: IdMinistrante('a'),
        nome: 'Ministrante A',
        arquivado: false,
      ),
    );
    await RepositorioMinistrantesLocal(banco).salvar(
      Ministrante(
        id: IdMinistrante('b'),
        nome: 'Ministrante B',
        arquivado: false,
      ),
    );
    for (final id in ['m1', 'm2']) {
      await banco.inserir(
        id: id,
        titulo: id,
        artista: 'Artista',
        arquivo: '$id.cho',
      );
      await banco.inserirVersaoMusica(
        id: 'v$id',
        idMusica: id,
        nome: 'Principal',
        arquivo: 'v$id.cho',
        principal: true,
        arquivada: false,
      );
    }
  });

  tearDown(() => banco.close());

  Future<void> salvarOcorrencia({
    required String id,
    required String ministrante,
    required DataCulto? data,
    required DateTime? criadaEm,
    required String idMusica,
    required Tom? tom,
  }) async {
    final idLista = IdListaCulto(id);
    await listas.salvar(
      ListaCulto(
        id: idLista,
        nome: id,
        data: data,
        idMinistrante: IdMinistrante(ministrante),
        criadaEm: criadaEm,
      ),
    );
    await listas.adicionarItem(
      ItemListaCulto(
        id: IdItemListaCulto('item-$id'),
        idLista: idLista,
        idMusica: IdMusica(idMusica),
        idVersaoMusica: IdVersaoMusica('v$idMusica'),
        posicao: 0,
        tom: tom,
      ),
    );
  }

  test('retorna último tom por versão usando Data e criadaEm', () async {
    await salvarOcorrencia(
      id: 'antiga',
      ministrante: 'a',
      data: DataCulto(ano: 2026, mes: 10, dia: 1),
      criadaEm: DateTime.utc(2026, 9, 1),
      idMusica: 'm1',
      tom: _tomC,
    );
    await salvarOcorrencia(
      id: 'mesmo-dia-antiga',
      ministrante: 'a',
      data: DataCulto(ano: 2026, mes: 10, dia: 2),
      criadaEm: DateTime.utc(2026, 9, 2),
      idMusica: 'm1',
      tom: _tomD,
    );
    await salvarOcorrencia(
      id: 'mesmo-dia-nova',
      ministrante: 'a',
      data: DataCulto(ano: 2026, mes: 10, dia: 2),
      criadaEm: DateTime.utc(2026, 9, 3),
      idMusica: 'm1',
      tom: _tomE,
    );
    await salvarOcorrencia(
      id: 'segunda-versao',
      ministrante: 'a',
      data: DataCulto(ano: 2026, mes: 10, dia: 3),
      criadaEm: null,
      idMusica: 'm2',
      tom: _tomD,
    );
    await salvarOcorrencia(
      id: 'outro-ministro',
      ministrante: 'b',
      data: DataCulto(ano: 2026, mes: 10, dia: 4),
      criadaEm: DateTime.utc(2026, 10, 4),
      idMusica: 'm1',
      tom: _tomC,
    );
    await salvarOcorrencia(
      id: 'sem-data',
      ministrante: 'a',
      data: null,
      criadaEm: DateTime.utc(2026, 10, 5),
      idMusica: 'm1',
      tom: _tomC,
    );

    final resultado = await consulta.consultar(
      idMinistrante: IdMinistrante('a'),
      idsVersoes: {
        IdVersaoMusica('vm1'),
        IdVersaoMusica('vm2'),
        IdVersaoMusica('sem-historico'),
      },
    );

    expect(resultado, {
      IdVersaoMusica('vm1'): _tomE,
      IdVersaoMusica('vm2'): _tomD,
    });
  });

  test('ignora item sem tom e conjunto vazio', () async {
    await salvarOcorrencia(
      id: 'sem-tom',
      ministrante: 'a',
      data: DataCulto(ano: 2026, mes: 10, dia: 1),
      criadaEm: null,
      idMusica: 'm1',
      tom: null,
    );

    expect(
      await consulta.consultar(
        idMinistrante: IdMinistrante('a'),
        idsVersoes: {IdVersaoMusica('vm1')},
      ),
      isEmpty,
    );
    expect(
      await consulta.consultar(
        idMinistrante: IdMinistrante('a'),
        idsVersoes: const {},
      ),
      isEmpty,
    );
  });
}
