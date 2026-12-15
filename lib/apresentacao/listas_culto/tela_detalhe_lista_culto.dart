import 'package:flutter/material.dart';

import '../../aplicacao/diagnostico/medicao_desempenho_visualizacao.dart';

import '../../aplicacao/casos_de_uso/editar_versao_musica.dart';
import '../../aplicacao/casos_de_uso/classificacao_musica.dart';
import '../../aplicacao/casos_de_uso/listas_culto.dart';
import '../../aplicacao/casos_de_uso/musicas.dart';
import '../../aplicacao/casos_de_uso/tom_execucao.dart';
import '../../aplicacao/casos_de_uso/versoes_musicas.dart';
import '../../aplicacao/portas/consulta_detalhe_lista_culto.dart';
import '../../aplicacao/biblioteca/item_biblioteca.dart';
import '../../aplicacao/pesquisa/servico_pesquisa_musicas.dart';
import '../../dominio/objetos_de_valor/energia_musica.dart';
import '../../dominio/objetos_de_valor/tag_musica.dart';
import '../../dominio/entidades/lista_culto.dart';
import '../../dominio/entidades/versao_musica.dart';
import '../../dominio/objetos_de_valor/id_musica.dart';
import '../musica/contexto_navegacao_lista_culto.dart';
import '../musica/tela_visualizacao_musica.dart';

class TelaDetalheListaCulto extends StatefulWidget {
  const TelaDetalheListaCulto({
    super.key,
    required this.lista,
    required this.nomeMinistrante,
    required this.carregarDetalheListaCulto,
    required this.adicionarMusicasAListaCulto,
    required this.removerItemListaCulto,
    required this.trocarVersaoItemListaCulto,
    required this.reordenarItensListaCulto,
    required this.atualizarTomItemListaCulto,
    required this.listarVersoesMusica,
    required this.listarItensBiblioteca,
    this.listarClassificacoesMusicas,
    required this.obterMusicaPorId,
    required this.atualizarMusica,
    required this.editarVersaoMusica,
    required this.excluirMusica,
    this.obterUltimoTomExecucao,
    this.salvarUltimoTomExecucao,
    this.removerUltimoTomExecucao,
    this.obterVersaoMusicaPorId,
    this.aoAlterarBiblioteca,
  });

  final ListaCulto lista;
  final String? nomeMinistrante;
  final CarregarDetalheListaCulto carregarDetalheListaCulto;
  final AdicionarMusicasAListaCulto adicionarMusicasAListaCulto;
  final RemoverItemListaCulto removerItemListaCulto;
  final TrocarVersaoItemListaCulto trocarVersaoItemListaCulto;
  final ListarVersoesMusica listarVersoesMusica;
  final ReordenarItensListaCulto reordenarItensListaCulto;
  final AtualizarTomItemListaCulto atualizarTomItemListaCulto;
  final ListarItensBiblioteca listarItensBiblioteca;
  final ListarClassificacoesMusicas? listarClassificacoesMusicas;
  final ObterMusicaPorId obterMusicaPorId;
  final EditarVersaoMusica editarVersaoMusica;
  final AtualizarMusica atualizarMusica;
  final ExcluirMusica excluirMusica;
  final ObterUltimoTomExecucao? obterUltimoTomExecucao;
  final SalvarUltimoTomExecucao? salvarUltimoTomExecucao;
  final RemoverUltimoTomExecucao? removerUltimoTomExecucao;
  final ObterVersaoMusicaPorId? obterVersaoMusicaPorId;
  final VoidCallback? aoAlterarBiblioteca;

  @override
  State<TelaDetalheListaCulto> createState() => _TelaDetalheListaCultoState();
}

class _TelaDetalheListaCultoState extends State<TelaDetalheListaCulto> {
  late Future<List<ItemDetalheListaCulto>> _itens;
  var _reordenando = false;
  var _removendo = false;

  @override
  void initState() {
    super.initState();
    _itens = _carregarItens();
  }

  Future<List<ItemDetalheListaCulto>> _carregarItens() =>
      widget.carregarDetalheListaCulto.executar(widget.lista.id);

  void _recarregar() {
    setState(() {
      _itens = _carregarItens();
    });
  }

  Future<void> _adicionarMusicas() async {
    final itensAtuais = await _itens;
    if (!mounted) return;
    final selecionadas = await Navigator.of(context).push<List<IdMusica>>(
      MaterialPageRoute<List<IdMusica>>(
        builder: (context) => _TelaSelecionarMusicas(
          listarItensBiblioteca: widget.listarItensBiblioteca,
          listarClassificacoesMusicas: widget.listarClassificacoesMusicas,
          idsMusicasJaAdicionadas: {
            for (final item in itensAtuais) item.item.idMusica,
          },
        ),
      ),
    );
    if (selecionadas == null || selecionadas.isEmpty) return;

    try {
      await widget.adicionarMusicasAListaCulto.executar(
        widget.lista.id,
        selecionadas,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Não foi possível adicionar as músicas.'),
          ),
        );
      }
    } finally {
      if (mounted) _recarregar();
    }
  }

  Future<void> _trocarVersao(ItemDetalheListaCulto item) async {
    final versoes = await widget.listarVersoesMusica.executar(
      item.item.idMusica,
    );
    if (!mounted) return;
    final escolhida = await showDialog<VersaoMusica>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Escolher versão'),
        children: [
          for (final versao in versoes)
            SimpleDialogOption(
              key: ValueKey('escolher-versao-${versao.id.valor}'),
              onPressed: () => Navigator.pop(context, versao),
              child: Row(
                children: [
                  Expanded(child: Text(versao.nome)),
                  if (versao.id == item.item.idVersaoMusica)
                    const Icon(Icons.check),
                ],
              ),
            ),
        ],
      ),
    );
    if (escolhida == null || escolhida.id == item.item.idVersaoMusica) return;
    try {
      await widget.trocarVersaoItemListaCulto.executar(
        widget.lista.id,
        item.item.id,
        escolhida.id,
      );
      if (mounted) _recarregar();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível trocar a versão.')),
        );
      }
    }
  }

  Future<void> _removerItem(ItemDetalheListaCulto item) async {
    if (_removendo) return;
    setState(() {
      _removendo = true;
    });
    try {
      await widget.removerItemListaCulto.executar(
        widget.lista.id,
        item.item.id,
      );
      if (mounted) _recarregar();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível remover a música.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _removendo = false;
        });
      }
    }
  }

  Future<void> _confirmarRemocao(ItemDetalheListaCulto item) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Remover "${item.titulo}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remover'),
          ),
        ],
      ),
    );
    if (confirmar == true) {
      await _removerItem(item);
    }
  }

  Future<void> _reordenar(
    List<ItemDetalheListaCulto> itens,
    int indiceAntigo,
    int indiceNovo,
  ) async {
    if (_reordenando) return;
    final ordemAnterior = List<ItemDetalheListaCulto>.from(itens);
    final novaOrdem = List<ItemDetalheListaCulto>.from(itens);
    final movido = novaOrdem.removeAt(indiceAntigo);
    novaOrdem.insert(indiceNovo, movido);

    setState(() {
      _reordenando = true;
      _itens = Future.value(novaOrdem);
    });
    try {
      await widget.reordenarItensListaCulto.executar(widget.lista.id, [
        for (final item in novaOrdem) item.item.id,
      ]);
      if (mounted) _recarregar();
    } catch (_) {
      if (mounted) {
        setState(() {
          _itens = Future.value(ordemAnterior);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Não foi possível reordenar as músicas.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _reordenando = false;
        });
      }
    }
  }

  Future<void> _abrirMusica(
    List<ItemDetalheListaCulto> itens,
    int indiceAtual,
  ) async {
    final medicao = MedicaoDesempenhoVisualizacao.iniciar(
      origem: OrigemAberturaVisualizacao.listaCulto,
      registrar: debugPrint,
    );
    final contexto = ContextoNavegacaoListaCulto(
      idLista: widget.lista.id,
      itens: [for (final item in itens) item.item],
      indiceAtual: indiceAtual,
    );
    final excluida = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (context) => TelaVisualizacaoMusica(
          idMusica: contexto.itemAtual.idMusica,
          idVersaoMusica: contexto.itemAtual.idVersaoMusica,
          obterVersaoMusicaPorId: widget.obterVersaoMusicaPorId,
          obterMusicaPorId: widget.obterMusicaPorId,
          atualizarMusica: widget.atualizarMusica,
          editarVersaoMusica: widget.editarVersaoMusica,
          excluirMusica: widget.excluirMusica,
          obterUltimoTomExecucao: widget.obterUltimoTomExecucao,
          salvarUltimoTomExecucao: widget.salvarUltimoTomExecucao,
          removerUltimoTomExecucao: widget.removerUltimoTomExecucao,
          contextoListaCulto: contexto,
          atualizarTomItemListaCulto: widget.atualizarTomItemListaCulto,
          aoAlterarBiblioteca: widget.aoAlterarBiblioteca,
          medicaoDesempenho: medicao,
        ),
      ),
    );
    if (excluida == true) widget.aoAlterarBiblioteca?.call();
    if (mounted) _recarregar();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.lista.nome)),
    floatingActionButton: FloatingActionButton.extended(
      tooltip: 'Adicionar músicas',
      onPressed: _removendo || _reordenando ? null : _adicionarMusicas,
      icon: const Icon(Icons.add),
      label: const Text('Adicionar músicas'),
    ),
    body: Column(
      children: [
        _ContextoListaCulto(
          lista: widget.lista,
          nomeMinistrante: widget.nomeMinistrante,
        ),
        const Divider(height: 1),
        Expanded(
          child: FutureBuilder<List<ItemDetalheListaCulto>>(
            future: _itens,
            builder: (context, resultado) {
        if (resultado.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (resultado.hasError) {
          return const Center(
            child: Text('Não foi possível carregar a lista.'),
          );
        }
        final itens = resultado.requireData;
        if (itens.isEmpty) {
          return _EstadoItensVazio(onAdicionar: _adicionarMusicas);
        }
              return ReorderableListView.builder(
          itemCount: itens.length,
          onReorderItem: (antigo, novo) => _reordenar(itens, antigo, novo),
          itemBuilder: (context, indice) {
            final item = itens[indice];
            return ListTile(
              key: ValueKey('item-lista-${item.item.id.valor}'),
              onTap: () => _abrirMusica(itens, indice),
              title: Text(item.titulo),
              subtitle: Text(
                '${item.artista} · ${item.versao?.nome ?? 'Versão indisponível'}',
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Trocar versão',
                    onPressed: _removendo || _reordenando
                        ? null
                        : () => _trocarVersao(item),
                    icon: const Icon(Icons.library_music_outlined),
                  ),
                  IconButton(
                    tooltip: 'Remover da lista',
                    onPressed: _removendo
                        ? null
                        : () => _confirmarRemocao(item),
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  ReorderableDragStartListener(
                    index: indice,
                    child: const Icon(Icons.drag_handle),
                  ),
                ],
              ),
            );
          },
        );
            },
          ),
        ),
      ],
    ),
  );
}

class _ContextoListaCulto extends StatelessWidget {
  const _ContextoListaCulto({
    required this.lista,
    required this.nomeMinistrante,
  });

  final ListaCulto lista;
  final String? nomeMinistrante;

  @override
  Widget build(BuildContext context) {
    final data = lista.data;
    final textoData = data == null
        ? 'Data não informada'
        : '${data.dia.toString().padLeft(2, '0')}/'
              '${data.mes.toString().padLeft(2, '0')}/${data.ano}';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          const Icon(Icons.event_outlined, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '$textoData · ${nomeMinistrante ?? 'Ministrante não informado'}',
            ),
          ),
        ],
      ),
    );
  }
}

class _EstadoItensVazio extends StatelessWidget {
  const _EstadoItensVazio({required this.onAdicionar});

  final VoidCallback onAdicionar;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.music_note_outlined, size: 48),
          const SizedBox(height: 16),
          const Text(
            'Nenhuma música nesta lista',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          const Text(
            'Adicione músicas da Biblioteca para organizar esta lista.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: onAdicionar,
            icon: const Icon(Icons.add),
            label: const Text('Adicionar músicas'),
          ),
        ],
      ),
    ),
  );
}

class _TelaSelecionarMusicas extends StatefulWidget {
  const _TelaSelecionarMusicas({
    required this.listarItensBiblioteca,
    required this.listarClassificacoesMusicas,
    required this.idsMusicasJaAdicionadas,
  });

  final ListarItensBiblioteca listarItensBiblioteca;
  final ListarClassificacoesMusicas? listarClassificacoesMusicas;
  final Set<IdMusica> idsMusicasJaAdicionadas;

  @override
  State<_TelaSelecionarMusicas> createState() => _TelaSelecionarMusicasState();
}

class _TelaSelecionarMusicasState extends State<_TelaSelecionarMusicas> {
  static const _pesquisaMusicas = ServicoPesquisaMusicas();
  late Future<IndicePesquisaMusicas<ItemBiblioteca>> _indice;
  final _pesquisa = TextEditingController();
  final _selecionadas = <IdMusica>[];
  EnergiaMusica? _energia;
  Set<TagMusica> _tags = {};

  @override
  void initState() {
    super.initState();
    _indice = _carregarIndice();
    _pesquisa.addListener(_atualizarPesquisa);
  }

  @override
  void dispose() {
    _pesquisa.removeListener(_atualizarPesquisa);
    _pesquisa.dispose();
    super.dispose();
  }

  void _atualizarPesquisa() => setState(() {});

  void _alterarSelecao(IdMusica idMusica, bool selecionar) {
    setState(() {
      if (selecionar) {
        _selecionadas.add(idMusica);
      } else {
        _selecionadas.remove(idMusica);
      }
    });
  }

  Future<IndicePesquisaMusicas<ItemBiblioteca>> _carregarIndice() async {
    final itens = await widget.listarItensBiblioteca.executar();
    final classificacoes =
        await widget.listarClassificacoesMusicas?.executar() ?? const {};
    return _pesquisaMusicas.criarIndiceBiblioteca(
      itens,
      classificacoes: classificacoes,
    );
  }

  Future<void> _abrirFiltros(
    IndicePesquisaMusicas<ItemBiblioteca> indice,
  ) async {
    var energia = _energia;
    var tags = {..._tags};
    final aplicar = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, atualizar) => AlertDialog(
          title: const Text('Filtros'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('ENERGIA'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Todas'),
                      selected: energia == null,
                      onSelected: (_) => atualizar(() => energia = null),
                    ),
                    for (final opcao in EnergiaMusica.values)
                      ChoiceChip(
                        key: ValueKey('seletor-energia-${opcao.name}'),
                        label: Text(opcao.titulo),
                        selected: energia == opcao,
                        onSelected: (_) => atualizar(() => energia = opcao),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text('TAGS'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final tag in indice.tagsDisponiveis)
                      FilterChip(
                        key: ValueKey(
                          'seletor-tag-${tag.chaveNormalizada}',
                        ),
                        label: Text(tag.valor),
                        selected: tags.contains(tag),
                        onSelected: (selecionada) => atualizar(() {
                          selecionada ? tags.add(tag) : tags.remove(tag);
                        }),
                      ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Aplicar'),
            ),
          ],
        ),
      ),
    );
    if (aplicar == true && mounted) {
      setState(() {
        _energia = energia;
        _tags = tags;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Adicionar músicas')),
    floatingActionButton: _selecionadas.isEmpty
        ? null
        : FloatingActionButton.extended(
            onPressed: () => Navigator.pop(context, _selecionadas),
            icon: const Icon(Icons.add),
            label: Text('Adicionar (${_selecionadas.length})'),
          ),
    body: FutureBuilder<IndicePesquisaMusicas<ItemBiblioteca>>(
      future: _indice,
      builder: (context, resultado) {
        if (resultado.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (resultado.hasError) {
          return const Center(
            child: Text('Não foi possível carregar a Biblioteca.'),
          );
        }
        final indicePesquisa = resultado.requireData;
        final musicas = indicePesquisa.filtrar(
          ConsultaPesquisaMusicas(
            texto: _pesquisa.text,
            energia: _energia,
            tags: _tags,
          ),
        );
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _pesquisa,
                      decoration: InputDecoration(
                        labelText: 'Pesquisar músicas',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _pesquisa.text.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Limpar pesquisa',
                                icon: const Icon(Icons.clear),
                                onPressed: _pesquisa.clear,
                              ),
                      ),
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('abrir-filtros-seletor'),
                    tooltip: 'Filtros',
                    onPressed: () => _abrirFiltros(indicePesquisa),
                    icon: const Icon(Icons.tune),
                  ),
                ],
              ),
            ),
            Expanded(
              child: musicas.isEmpty
                  ? const Center(child: Text('Nenhuma música encontrada.'))
                  : ListView.builder(
                      itemCount: musicas.length,
                      itemBuilder: (context, indice) {
                        final musica = musicas[indice];
                        final jaAdicionada = widget.idsMusicasJaAdicionadas
                            .contains(musica.idMusica);
                        final marcada = _selecionadas.contains(
                          musica.idMusica,
                        );
                        return CheckboxListTile(
                          key: ValueKey(
                            'selecionar-${musica.idMusica.valor}',
                          ),
                          value: jaAdicionada || marcada,
                          onChanged: jaAdicionada
                              ? null
                              : (valor) =>
                                    _alterarSelecao(
                                      musica.idMusica,
                                      valor ?? false,
                                    ),
                          title: Text(musica.titulo),
                          subtitle: Text(
                            jaAdicionada
                                ? '${musica.artista} · Já adicionada'
                                : musica.artista,
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    ),
  );
}
