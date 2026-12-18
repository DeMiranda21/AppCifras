import 'package:flutter/material.dart';

import '../../aplicacao/pesquisa/normalizacao_pesquisa.dart';
import '../../aplicacao/portas/consulta_historico_cultos.dart';
import '../../dominio/objetos_de_valor/data_culto.dart';
import '../../dominio/objetos_de_valor/id_ministrante.dart';
import '../../dominio/objetos_de_valor/id_musica.dart';
import '../../dominio/objetos_de_valor/id_versao_musica.dart';
import '../../dominio/objetos_de_valor/tom.dart';

class TelaHistorico extends StatefulWidget {
  const TelaHistorico({super.key, required this.consulta});

  final ConsultaHistoricoCultos consulta;

  @override
  State<TelaHistorico> createState() => _TelaHistoricoState();
}

typedef _Uso = ({CultoNoHistorico culto, OcorrenciaNoHistorico item});

class _TelaHistoricoState extends State<TelaHistorico> {
  late Future<List<CultoNoHistorico>> _dados = widget.consulta.consultar();
  IdMinistrante? _ministrante;
  String _busca = '';

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Histórico'),
        bottom: const TabBar(
          tabs: [
            Tab(text: 'Cultos'),
            Tab(text: 'Músicas'),
          ],
        ),
      ),
      body: FutureBuilder<List<CultoNoHistorico>>(
        future: _dados,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: OutlinedButton(
                onPressed: () =>
                    setState(() => _dados = widget.consulta.consultar()),
                child: const Text('Falha ao carregar. Tentar novamente'),
              ),
            );
          }
          final todos = snapshot.requireData;
          final nomes = <IdMinistrante, String>{
            for (final culto in todos)
              ?culto.lista.idMinistrante:
                  culto.ministrante ?? 'Ministrante indisponível',
          };
          final opcoes = nomes.entries.toList()
            ..sort((a, b) {
              final ordem = normalizarPesquisa(a.value)
                  .compareTo(normalizarPesquisa(b.value));
              return ordem == 0 ? a.key.valor.compareTo(b.key.valor) : ordem;
            });
          final cultos = todos
              .where(
                (culto) =>
                    _ministrante == null ||
                    culto.lista.idMinistrante == _ministrante,
              )
              .toList();
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: DropdownButton<IdMinistrante>(
                  isExpanded: true,
                  value: _ministrante,
                  hint: const Text('Todos os ministrantes'),
                  items: [
                    const DropdownMenuItem<IdMinistrante>(
                      child: Text('Todos os ministrantes'),
                    ),
                    for (final opcao in opcoes)
                      DropdownMenuItem(
                        value: opcao.key,
                        child: Text(opcao.value),
                      ),
                  ],
                  onChanged: (valor) => setState(() => _ministrante = valor),
                ),
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    _cultos(cultos),
                    Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: TextFormField(
                            initialValue: _busca,
                            decoration: const InputDecoration(
                              labelText: 'Buscar por música ou artista',
                            ),
                            onChanged: (texto) =>
                                setState(() => _busca = texto),
                          ),
                        ),
                        Expanded(child: _musicas(cultos)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    ),
  );

  Widget _cultos(List<CultoNoHistorico> cultos) {
    if (cultos.isEmpty) {
      return const Center(child: Text('Nenhum culto no histórico.'));
    }
    return ListView.builder(
      itemCount: cultos.length,
      itemBuilder: (context, indice) {
        final culto = cultos[indice];
        return ExpansionTile(
          key: PageStorageKey(culto.lista.id),
          title: Text(culto.lista.nome),
          subtitle: Text(_contexto(culto)),
          children: [
            if (culto.itens.isEmpty)
              const ListTile(title: Text('Lista sem músicas')),
            for (final item in culto.itens)
              ListTile(
                title: Text(item.titulo),
                subtitle: Text(_versaoETom(item)),
              ),
          ],
        );
      },
    );
  }

  Widget _musicas(List<CultoNoHistorico> cultos) {
    final porMusica = <IdMusica, List<_Uso>>{};
    final busca = normalizarPesquisa(_busca);
    for (final culto in cultos) {
      for (final item in culto.itens) {
        final texto = normalizarPesquisa('${item.titulo} ${item.artista}');
        if (texto.contains(busca)) {
          porMusica.putIfAbsent(item.idMusica, () => []).add((
            culto: culto,
            item: item,
          ));
        }
      }
    }
    final musicas = porMusica.values.toList()
      ..sort((a, b) {
        final ordem = normalizarPesquisa(a.first.item.titulo)
            .compareTo(normalizarPesquisa(b.first.item.titulo));
        return ordem == 0
            ? a.first.item.idMusica.valor.compareTo(b.first.item.idMusica.valor)
            : ordem;
      });
    if (musicas.isEmpty) {
      return const Center(
        child: Text('Nenhuma música encontrada no histórico.'),
      );
    }
    return ListView.builder(
      itemCount: musicas.length,
      itemBuilder: (context, indice) {
        final usos = musicas[indice];
        final musica = usos.first.item;
        final ultimosTons = <IdVersaoMusica, OcorrenciaNoHistorico>{};
        for (final uso in usos) {
          if (uso.culto.lista.data != null && uso.item.tom != null) {
            ultimosTons.putIfAbsent(uso.item.idVersao, () => uso.item);
          }
        }
        return ExpansionTile(
          key: PageStorageKey(musica.idMusica),
          title: Text(musica.titulo),
          subtitle: Text(
            '${musica.artista}\nÚltima utilização: ${_data(usos.first.culto.lista.data, semData: 'sem registro datado')}',
          ),
          children: [
            for (final ultimo in ultimosTons.values)
              ListTile(title: Text('Último tom — ${_versaoETom(ultimo)}')),
            for (final uso in usos)
              ListTile(
                title: Text(uso.culto.lista.nome),
                subtitle: Text(
                  '${_contexto(uso.culto)}\n${_versaoETom(uso.item)}',
                ),
              ),
          ],
        );
      },
    );
  }
}

String _data(DataCulto? data, {String semData = 'Data não informada'}) =>
    data == null
    ? semData
    : '${data.dia.toString().padLeft(2, '0')}/'
          '${data.mes.toString().padLeft(2, '0')}/'
          '${data.ano.toString().padLeft(4, '0')}';

String _contexto(CultoNoHistorico culto) =>
    '${_data(culto.lista.data)} · ${culto.ministrante ?? 'Ministrante não informado'}';

String _versaoETom(OcorrenciaNoHistorico item) {
  final tom = item.tom;
  final descricao = tom == null
      ? 'Tom não registrado'
      : 'Tom: ${tom.notaFundamental}${tom.modo == ModoTom.menor ? ' menor' : ''}';
  return '${item.versao} · $descricao';
}
