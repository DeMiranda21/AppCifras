import 'package:flutter/material.dart';

import '../../aplicacao/pesquisa/normalizacao_pesquisa.dart';
import '../../aplicacao/portas/consulta_historico_cultos.dart';
import '../../dominio/objetos_de_valor/data_culto.dart';
import '../../dominio/objetos_de_valor/id_item_lista_culto.dart';
import '../../dominio/objetos_de_valor/id_ministrante.dart';
import '../../dominio/objetos_de_valor/id_musica.dart';
import '../../dominio/objetos_de_valor/id_versao_musica.dart';
import '../../dominio/objetos_de_valor/tom.dart';

typedef AbrirOrigemHistorico = Future<void> Function(
  BuildContext context,
  CultoNoHistorico culto,
  IdItemListaCulto? idItem,
);

class TelaHistorico extends StatefulWidget {
  const TelaHistorico({
    super.key,
    required this.consulta,
    this.idMusica,
    this.aoAbrirOrigem,
  });

  final ConsultaHistoricoCultos consulta;
  final IdMusica? idMusica;
  final AbrirOrigemHistorico? aoAbrirOrigem;

  @override
  State<TelaHistorico> createState() => _TelaHistoricoState();
}

typedef _Uso = ({CultoNoHistorico culto, OcorrenciaNoHistorico item});

class _TelaHistoricoState extends State<TelaHistorico> {
  late Future<List<CultoNoHistorico>> _dados = _consultar();
  IdMinistrante? _ministrante;
  String _busca = '';
  bool _abrindoOrigem = false;

  Future<List<CultoNoHistorico>> _consultar() =>
      widget.consulta.consultar(idMusica: widget.idMusica);

  Future<void> _abrirOrigem(_Uso uso, {required bool cifra}) async {
    if (_abrindoOrigem) return;
    _abrindoOrigem = true;
    try {
      await widget.aoAbrirOrigem!(
        context,
        uso.culto,
        cifra ? uso.item.idItem : null,
      );
      if (mounted) _recarregar();
    } finally {
      _abrindoOrigem = false;
    }
  }

  void _recarregar() {
    final dados = _consultar();
    setState(() {
      _dados = dados;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.idMusica == null ? 'Histórico' : 'Histórico da música',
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
              onPressed: _recarregar,
              child: const Text('Falha ao carregar. Tentar novamente'),
            ),
          );
        }
        final todos = snapshot.requireData;
        final nomes = <IdMinistrante, String>{
          for (final culto in todos)
            if (culto.itens.isNotEmpty)
              ?culto.lista.idMinistrante:
                  culto.ministrante ?? 'Ministrante indisponível',
        };
        final opcoes = nomes.entries.toList()
          ..sort((a, b) {
            final ordem = normalizarPesquisa(a.value)
                .compareTo(normalizarPesquisa(b.value));
            return ordem == 0 ? a.key.valor.compareTo(b.key.valor) : ordem;
          });
        final ministrante = nomes.containsKey(_ministrante)
            ? _ministrante
            : null;
        final cultos = todos
            .where(
              (culto) =>
                  ministrante == null ||
                  culto.lista.idMinistrante == ministrante,
            )
            .toList();
        return Column(
          children: [
            if (widget.idMusica == null)
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextFormField(
                  initialValue: _busca,
                  decoration: const InputDecoration(
                    labelText: 'Buscar por música ou artista',
                  ),
                  onChanged: (texto) => setState(() => _busca = texto),
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: DropdownButton<IdMinistrante>(
                isExpanded: true,
                value: ministrante,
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
              child:
                  todos.any(
                    (culto) =>
                        culto.lista.data != null && culto.itens.isNotEmpty,
                  )
                  ? _musicas(cultos)
                  : const Center(
                      child: Text(
                        'Ainda não há ocorrências datadas no histórico.',
                      ),
                    ),
            ),
          ],
        );
      },
    ),
  );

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
    final musicas =
        porMusica.values
            .where((usos) => usos.any((uso) => uso.culto.lista.data != null))
            .toList()
          ..sort((a, b) {
            final ordem = normalizarPesquisa(a.first.item.titulo)
                .compareTo(normalizarPesquisa(b.first.item.titulo));
            return ordem == 0
                ? a.first.item.idMusica.valor.compareTo(
                    b.first.item.idMusica.valor,
                  )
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
        final versoes = <IdVersaoMusica, String>{};
        final ultimosTons = <IdVersaoMusica, _Uso>{};
        for (final uso in usos) {
          versoes[uso.item.idVersao] = uso.item.versao;
          if (uso.culto.lista.data != null && uso.item.tom != null) {
            ultimosTons.putIfAbsent(uso.item.idVersao, () => uso);
          }
        }
        return ExpansionTile(
          key: PageStorageKey(musica.idMusica),
          title: Text(musica.titulo),
          subtitle: Text(
            '${musica.artista}\nÚltima utilização: ${_data(usos.first.culto.lista.data)}',
          ),
          initiallyExpanded: widget.idMusica != null,
          children: [
            const ListTile(title: Text('Último tom por versão')),
            for (final versao in versoes.entries)
              _ultimoTom(context, versao.value, ultimosTons[versao.key]),
            const ListTile(title: Text('Ocorrências')),
            for (final uso in usos)
              ListTile(
                title: Text(uso.culto.lista.nome),
                onTap: widget.aoAbrirOrigem == null
                    ? null
                    : () => _abrirOrigem(uso, cifra: false),
                trailing: widget.aoAbrirOrigem == null
                    ? null
                    : IconButton(
                        key: ValueKey(
                          'cifra-historico-${uso.item.idItem.valor}',
                        ),
                        tooltip: 'Abrir cifra',
                        icon: const Icon(Icons.music_note),
                        onPressed: () => _abrirOrigem(uso, cifra: true),
                      ),
                subtitle: Text(
                  '${_contexto(uso.culto)}\n${_versaoETom(uso.item)}',
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _ultimoTom(BuildContext context, String versao, _Uso? uso) => ListTile(
    title: Text(versao),
    subtitle: Text(
      uso == null
          ? 'Sem tom registrado em culto com data'
          : _ministrante == null
          ? _contexto(uso.culto)
          : _data(uso.culto.lista.data),
    ),
    trailing: uso == null
        ? null
        : Text(
            _descricaoTom(uso.item.tom),
            style: Theme.of(context).textTheme.titleMedium,
          ),
  );
}

String _data(DataCulto? data) => data == null
    ? 'Data não informada'
    : '${data.dia.toString().padLeft(2, '0')}/'
          '${data.mes.toString().padLeft(2, '0')}/'
          '${data.ano.toString().padLeft(4, '0')}';

String _contexto(CultoNoHistorico culto) =>
    '${_data(culto.lista.data)} · ${culto.ministrante ?? 'Ministrante não informado'}';

String _descricaoTom(Tom? tom) => tom == null
    ? 'Tom não registrado'
    : 'Tom: ${tom.notaFundamental}${tom.modo == ModoTom.menor ? ' menor' : ''}';

String _versaoETom(OcorrenciaNoHistorico item) =>
    '${item.versao} · ${_descricaoTom(item.tom)}';
