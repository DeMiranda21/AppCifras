import 'package:appcifras/dominio/entidades/item_lista_culto.dart';
import 'package:appcifras/aplicacao/portas/consulta_historico_cultos.dart';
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
import 'package:appcifras/infraestrutura/persistencia/consulta_historico_cultos_local.dart';
import 'package:appcifras/apresentacao/historico/tela_historico.dart';
import 'package:appcifras/infraestrutura/persistencia/consulta_historico_seletor_lista_local.dart';
import 'package:appcifras/infraestrutura/persistencia/consulta_ultimos_tons_historicos_local.dart';
import 'package:appcifras/infraestrutura/persistencia/repositorio_listas_culto_local.dart';
import 'package:appcifras/infraestrutura/persistencia/repositorio_ministrantes_local.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';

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
    String? idVersao,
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
        idVersaoMusica: IdVersaoMusica(idVersao ?? 'v$idMusica'),
        posicao: 0,
        tom: tom,
      ),
    );
  }

  testWidgets('H3 abre por música e mostra versões e ocorrências', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await banco.inserirVersaoMusica(
        id: 'alternativa-h3',
        idMusica: 'm1',
        nome: 'Acústica',
        arquivo: 'alternativa-h3.cho',
        principal: false,
        arquivada: false,
      );
      await salvarOcorrencia(
        id: 'Culto datado',
        ministrante: 'a',
        data: DataCulto(ano: 2026, mes: 10, dia: 3),
        criadaEm: DateTime.utc(2026, 9, 1),
        idMusica: 'm1',
        tom: _tomC,
      );
      await salvarOcorrencia(
        id: 'Culto alternativo',
        ministrante: 'a',
        data: DataCulto(ano: 2026, mes: 10, dia: 4),
        criadaEm: null,
        idMusica: 'm1',
        idVersao: 'alternativa-h3',
        tom: null,
      );
      await salvarOcorrencia(
        id: 'Culto sem data',
        ministrante: 'b',
        data: null,
        criadaEm: null,
        idMusica: 'm2',
        tom: null,
      );
      await salvarOcorrencia(
        id: 'Outro tom',
        ministrante: 'a',
        data: DataCulto(ano: 2026, mes: 10, dia: 5),
        criadaEm: null,
        idMusica: 'm1',
        tom: _tomD,
      );
      await salvarOcorrencia(
        id: 'M1 sem data com B',
        ministrante: 'b',
        data: null,
        criadaEm: null,
        idMusica: 'm1',
        tom: _tomE,
      );
    });
    final dados = await tester.runAsync(
      ConsultaHistoricoCultosLocal(banco).consultar,
    );
    final consulta = _ConsultaCultosMemoria(dados!);
    expect(dados.first.lista.nome, 'Outro tom');
    final somenteM2 = await tester.runAsync(
      () =>
          ConsultaHistoricoCultosLocal(banco)
              .consultar(idMusica: IdMusica('m2')),
    );
    expect(somenteM2!.map((culto) => culto.lista.nome), ['Culto sem data']);
    await tester.pumpWidget(
      MaterialApp(home: TelaHistorico(consulta: consulta)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(TabBar), findsNothing);
    expect(find.text('Buscar por música ou artista'), findsOneWidget);
    expect(find.text('m2'), findsNothing);
    await tester.tap(find.byType(DropdownButton<IdMinistrante>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ministrante B').last);
    await tester.pumpAndSettle();
    expect(find.text('m1'), findsNothing);
    expect(find.text('m2'), findsNothing);
    await tester.tap(find.byType(DropdownButton<IdMinistrante>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ministrante A').last);
    await tester.pumpAndSettle();
    expect(find.text('m2'), findsNothing);
    await tester.enterText(find.byType(TextFormField), 'M1');
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Última utilização: 05/10/2026'),
      findsOneWidget,
    );
    await tester.tap(find.text('m1'));
    await tester.pumpAndSettle();
    expect(find.text('Último tom por versão'), findsOneWidget);
    expect(find.text('Tom: D'), findsOneWidget);
    expect(find.text('Tom: C'), findsNothing);
    expect(find.textContaining('Principal · Tom: C'), findsOneWidget);
    expect(find.textContaining('Principal · Tom: D'), findsOneWidget);
    expect(find.text('Sem tom registrado em culto com data'), findsOneWidget);
    expect(find.text('Ocorrências'), findsOneWidget);
    expect(find.text('Culto alternativo'), findsOneWidget);
    expect(
      find.textContaining('Acústica · Tom não registrado'),
      findsOneWidget,
    );
    expect(consulta.chamadas, 1);
  });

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

  test(
    'H4 usa o mesmo recorte do tom inicial e conserva ocorrências sem data',
    () async {
      await banco.inserirVersaoMusica(
        id: 'alternativa',
        idMusica: 'm1',
        nome: 'Alternativa',
        arquivo: 'alternativa.cho',
        principal: false,
        arquivada: false,
      );
      DataCulto data(int dia) => DataCulto(ano: 2026, mes: 10, dia: dia);
      for (final (id, ministro, dia, criacao, versao, tom) in [
        ('antiga', 'a', 1, 1, 'vm1', _tomC),
        ('desempate', 'a', 1, 2, 'vm1', _tomE),
        ('alternativa', 'a', 2, 3, 'alternativa', _tomD),
        ('sem-tom', 'a', 3, 4, 'vm1', null),
        ('outro-ministro', 'b', 4, 5, 'vm1', _tomC),
        ('sem-data', 'a', null, 6, 'vm1', _tomC),
        ('lista-alvo', 'a', 3, 7, 'vm1', _tomC),
        ('futuro', 'a', 5, 8, 'vm1', _tomC),
      ]) {
        await salvarOcorrencia(
          id: id,
          ministrante: ministro,
          data: dia == null ? null : data(dia),
          criadaEm: DateTime.utc(2026, 9, criacao),
          idMusica: 'm1',
          idVersao: versao,
          tom: tom,
        );
      }
      await salvarOcorrencia(
        id: 'segunda-sem-data',
        ministrante: 'a',
        data: null,
        criadaEm: null,
        idMusica: 'm2',
        tom: _tomD,
      );
      final h2 = ConsultaHistoricoSeletorListaLocal(banco);
      final recorte = (excluirLista: IdListaCulto('lista-alvo'), ate: data(3));
      final resultado = await h2.consultar(IdMinistrante('a'), recorte);
      expect(resultado.ultimasUtilizacoes, {IdMusica('m1'): data(3)});
      expect(resultado.musicasComOcorrencia, {IdMusica('m1'), IdMusica('m2')});
      expect(resultado.ultimosTons, {
        IdVersaoMusica('vm1'): _tomE,
        IdVersaoMusica('alternativa'): _tomD,
      });
      expect(
        await consulta.consultar(
          idMinistrante: IdMinistrante('a'),
          idsVersoes: {
            IdVersaoMusica('vm1'),
            IdVersaoMusica('vm2'),
            IdVersaoMusica('alternativa'),
          },
          recorte: recorte,
        ),
        resultado.ultimosTons,
      );
      final vazio = await h2.consultar(IdMinistrante('b'), recorte);
      expect(vazio.ultimasUtilizacoes, isEmpty);
      expect(vazio.ultimosTons, isEmpty);
      expect(vazio.musicasComOcorrencia, isEmpty);
    },
  );
}

class _ConsultaCultosMemoria implements ConsultaHistoricoCultos {
  _ConsultaCultosMemoria(this.cultos);

  final List<CultoNoHistorico> cultos;
  int chamadas = 0;

  @override
  Future<List<CultoNoHistorico>> consultar({IdMusica? idMusica}) async {
    chamadas++;
    return cultos;
  }
}
