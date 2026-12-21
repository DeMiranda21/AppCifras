import 'package:flutter/material.dart';

import '../../aplicacao/casos_de_uso/ciclo_vida_versoes_musicas.dart';
import '../../aplicacao/casos_de_uso/editar_versao_musica.dart';
import '../../aplicacao/casos_de_uso/listas_culto.dart';
import '../../aplicacao/portas/consulta_historico_seletor_lista.dart';
import '../../aplicacao/portas/consulta_historico_cultos.dart';
import '../../aplicacao/casos_de_uso/ministrantes.dart';
import '../../aplicacao/casos_de_uso/musicas.dart';
import '../../aplicacao/casos_de_uso/tom_execucao.dart';
import '../../aplicacao/casos_de_uso/versoes_musicas.dart';
import '../../aplicacao/casos_de_uso/classificacao_musica.dart';
import '../../aplicacao/biblioteca/item_biblioteca.dart';
import '../../dominio/entidades/lista_culto.dart';
import '../../dominio/entidades/ministrante.dart';
import '../../dominio/objetos_de_valor/data_culto.dart';
import '../../dominio/objetos_de_valor/id_ministrante.dart';
import '../../dominio/objetos_de_valor/id_item_lista_culto.dart';
import '../../aplicacao/pesquisa/normalizacao_pesquisa.dart';
import '../listas_culto/tela_detalhe_lista_culto.dart';
import '../historico/tela_historico.dart';

class TelaListasCulto extends StatefulWidget {
  const TelaListasCulto({
    super.key,
    required this.listarListasCulto,
    required this.criarListaCulto,
    required this.atualizarContextoListaCulto,
    required this.excluirListaCulto,
    required this.carregarDetalheListaCulto,
    this.consultaHistoricoSeletorLista,
    this.consultaHistoricoCultos,
    required this.adicionarMusicasAListaCulto,
    required this.removerItemListaCulto,
    required this.trocarVersaoItemListaCulto,
    required this.reordenarItensListaCulto,
    required this.atualizarTomItemListaCulto,
    required this.criarMinistrante,
    required this.listarMinistrantes,
    required this.renomearMinistrante,
    required this.arquivarMinistrante,
    required this.restaurarMinistrante,
    required this.listarVersoesMusica,
    required this.listarItensBiblioteca,
    this.listarClassificacoesMusicas,
    required this.obterMusicaPorId,
    required this.atualizarMusica,
    required this.editarVersaoMusica,
    this.definirVersaoPrincipal,
    required this.excluirMusica,
    this.obterUltimoTomExecucao,
    this.salvarUltimoTomExecucao,
    this.removerUltimoTomExecucao,
    this.obterVersaoMusicaPorId,
    this.aoAlterarBiblioteca,
  });

  final ListarListasCulto listarListasCulto;
  final CriarListaCulto criarListaCulto;
  final AtualizarContextoListaCulto atualizarContextoListaCulto;
  final ExcluirListaCulto excluirListaCulto;
  final CarregarDetalheListaCulto carregarDetalheListaCulto;
  final ConsultaHistoricoSeletorLista? consultaHistoricoSeletorLista;
  final ConsultaHistoricoCultos? consultaHistoricoCultos;
  final AdicionarMusicasAListaCulto adicionarMusicasAListaCulto;
  final RemoverItemListaCulto removerItemListaCulto;
  final TrocarVersaoItemListaCulto trocarVersaoItemListaCulto;
  final ListarVersoesMusica listarVersoesMusica;
  final ReordenarItensListaCulto reordenarItensListaCulto;
  final AtualizarTomItemListaCulto atualizarTomItemListaCulto;
  final CriarMinistrante criarMinistrante;
  final ListarMinistrantes listarMinistrantes;
  final RenomearMinistrante renomearMinistrante;
  final ArquivarMinistrante arquivarMinistrante;
  final RestaurarMinistrante restaurarMinistrante;
  final ListarItensBiblioteca listarItensBiblioteca;
  final ListarClassificacoesMusicas? listarClassificacoesMusicas;
  final ObterMusicaPorId obterMusicaPorId;
  final EditarVersaoMusica editarVersaoMusica;
  final DefinirVersaoPrincipal? definirVersaoPrincipal;
  final AtualizarMusica atualizarMusica;
  final ExcluirMusica excluirMusica;
  final ObterUltimoTomExecucao? obterUltimoTomExecucao;
  final SalvarUltimoTomExecucao? salvarUltimoTomExecucao;
  final RemoverUltimoTomExecucao? removerUltimoTomExecucao;
  final ObterVersaoMusicaPorId? obterVersaoMusicaPorId;
  final VoidCallback? aoAlterarBiblioteca;

  Future<void> abrirOrigemHistorico(
    BuildContext context,
    CultoNoHistorico culto,
    IdItemListaCulto? idItem,
  ) async {
    final detalhe = criarDetalhe(culto.lista, culto.ministrante);
    if (idItem != null) {
      await detalhe.abrirCifraPorItem(context, idItem);
    } else {
      await Navigator.of(context)
          .push<void>(MaterialPageRoute<void>(builder: (_) => detalhe));
    }
  }

  @override
  State<TelaListasCulto> createState() => _TelaListasCultoState();

  TelaDetalheListaCulto criarDetalhe(
    ListaCulto lista,
    String? nomeMinistrante,
  ) => TelaDetalheListaCulto(
    lista: lista,
    nomeMinistrante: nomeMinistrante,
    carregarDetalheListaCulto: carregarDetalheListaCulto,
    consultaHistoricoSeletorLista: consultaHistoricoSeletorLista,
    adicionarMusicasAListaCulto: adicionarMusicasAListaCulto,
    removerItemListaCulto: removerItemListaCulto,
    trocarVersaoItemListaCulto: trocarVersaoItemListaCulto,
    listarVersoesMusica: listarVersoesMusica,
    reordenarItensListaCulto: reordenarItensListaCulto,
    atualizarTomItemListaCulto: atualizarTomItemListaCulto,
    listarItensBiblioteca: listarItensBiblioteca,
    listarClassificacoesMusicas: listarClassificacoesMusicas,
    obterMusicaPorId: obterMusicaPorId,
    atualizarMusica: atualizarMusica,
    editarVersaoMusica: editarVersaoMusica,
    definirVersaoPrincipal: definirVersaoPrincipal,
    excluirMusica: excluirMusica,
    obterUltimoTomExecucao: obterUltimoTomExecucao,
    salvarUltimoTomExecucao: salvarUltimoTomExecucao,
    removerUltimoTomExecucao: removerUltimoTomExecucao,
    obterVersaoMusicaPorId: obterVersaoMusicaPorId,
    aoAlterarBiblioteca: aoAlterarBiblioteca,
  );
}

class _TelaListasCultoState extends State<TelaListasCulto> {
  late Future<_DadosListasCulto> _dados;
  var _operacaoEmAndamento = false;

  @override
  void initState() {
    super.initState();
    _dados = _carregarDados();
  }

  Future<_DadosListasCulto> _carregarDados() async {
    final resultados = await Future.wait<Object>([
      widget.listarListasCulto.executar(),
      widget.listarMinistrantes.executar(),
    ]);
    return _DadosListasCulto(
      listas: resultados[0] as List<ListaCulto>,
      ministrantes: resultados[1] as List<Ministrante>,
    );
  }

  void _recarregar() {
    setState(() {
      _dados = _carregarDados();
    });
  }

  Future<void> _criarLista() async {
    final dados = await _dados;
    if (!mounted) return;
    final edicao = await _solicitarDadosLista(
      context,
      titulo: 'Criar lista',
      ministrantes: dados.ministrantes,
    );
    if (edicao == null) return;
    await _executarOperacao(() async {
      await widget.criarListaCulto.executar(
        edicao.nome,
        data: edicao.data,
        idMinistrante: edicao.idMinistrante,
      );
    });
  }

  Future<void> _editarLista(
    ListaCulto lista,
    List<Ministrante> ministrantes,
  ) async {
    final edicao = await _solicitarDadosLista(
      context,
      titulo: 'Editar lista',
      ministrantes: ministrantes,
      lista: lista,
    );
    if (edicao == null) return;
    await _executarOperacao(() async {
      await widget.atualizarContextoListaCulto.executar(
        lista.id,
        nome: edicao.nome,
        data: edicao.data,
        idMinistrante: edicao.idMinistrante,
      );
    });
  }

  Future<void> _gerenciarMinistrantes() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (context) => _TelaMinistrantes(
          listarMinistrantes: widget.listarMinistrantes,
          criarMinistrante: widget.criarMinistrante,
          renomearMinistrante: widget.renomearMinistrante,
          arquivarMinistrante: widget.arquivarMinistrante,
          restaurarMinistrante: widget.restaurarMinistrante,
        ),
      ),
    );
    if (mounted) _recarregar();
  }

  Future<void> _confirmarExclusao(ListaCulto lista) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Excluir "${lista.nome}"?'),
        content: const Text('Esta ação removerá a lista e seus itens.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmar == true) {
      await _executarOperacao(
        () => widget.excluirListaCulto.executar(lista.id),
      );
    }
  }

  Future<void> _executarOperacao(Future<void> Function() operacao) async {
    if (_operacaoEmAndamento) return;
    setState(() {
      _operacaoEmAndamento = true;
    });
    try {
      await operacao();
      if (mounted) _recarregar();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível atualizar a lista.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _operacaoEmAndamento = false;
        });
      }
    }
  }

  Future<void> _abrirLista(ListaCulto lista, String? nomeMinistrante) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => widget.criarDetalhe(lista, nomeMinistrante),
      ),
    );
    if (mounted) _recarregar();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Listas de culto'),
      actions: [
        if (widget.consultaHistoricoCultos case final consulta?)
          IconButton(
            tooltip: 'Histórico',
            icon: const Icon(Icons.history),
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) => TelaHistorico(
                  consulta: consulta,
                  aoAbrirOrigem: widget.abrirOrigemHistorico,
                ),
              ),
            ),
          ),
        IconButton(
          key: const ValueKey('gerenciar-ministrantes'),
          tooltip: 'Gerenciar ministrantes',
          onPressed: _gerenciarMinistrantes,
          icon: const Icon(Icons.people_outline),
        ),
      ],
    ),
    floatingActionButton: FloatingActionButton(
      tooltip: 'Criar lista',
      onPressed: _operacaoEmAndamento ? null : _criarLista,
      child: const Icon(Icons.add),
    ),
    body: FutureBuilder<_DadosListasCulto>(
      future: _dados,
      builder: (context, resultado) {
        if (resultado.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (resultado.hasError) return const _EstadoErroListasCulto();
        final dados = resultado.requireData;
        final listas = dados.listas;
        if (listas.isEmpty) {
          return _EstadoListasCultoVazia(onCriarLista: _criarLista);
        }
        return ListView.separated(
          itemCount: listas.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, indice) {
            final lista = listas[indice];
            return ListTile(
              key: ValueKey('lista-${lista.id.valor}'),
              title: Text(lista.nome),
              subtitle: Text(_descricaoContextoLista(lista, dados.porId)),
              leading: const Icon(Icons.queue_music_outlined),
              onTap: () => _abrirLista(
                lista,
                lista.idMinistrante == null
                    ? null
                    : dados.porId[lista.idMinistrante!]?.nome,
              ),
              trailing: PopupMenuButton<_AcaoLista>(
                tooltip: 'Ações da lista',
                enabled: !_operacaoEmAndamento,
                onSelected: (acao) {
                  switch (acao) {
                    case _AcaoLista.editar:
                      _editarLista(lista, dados.ministrantes);
                    case _AcaoLista.excluir:
                      _confirmarExclusao(lista);
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: _AcaoLista.editar,
                    child: Text('Editar'),
                  ),
                  PopupMenuItem(
                    value: _AcaoLista.excluir,
                    child: Text('Excluir'),
                  ),
                ],
              ),
            );
          },
        );
      },
    ),
  );
}

enum _AcaoLista { editar, excluir }

class _EstadoListasCultoVazia extends StatelessWidget {
  const _EstadoListasCultoVazia({required this.onCriarLista});

  final VoidCallback onCriarLista;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.queue_music_outlined, size: 48),
          const SizedBox(height: 16),
          const Text(
            'Nenhuma lista de culto criada',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          const Text(
            'Crie uma lista para organizar as músicas de um culto.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: onCriarLista,
            icon: const Icon(Icons.add),
            label: const Text('Criar lista'),
          ),
        ],
      ),
    ),
  );
}

class _EstadoErroListasCulto extends StatelessWidget {
  const _EstadoErroListasCulto();

  @override
  Widget build(BuildContext context) => const Center(
    child: Padding(
      padding: EdgeInsets.all(24),
      child: Text('Não foi possível carregar as listas de culto.'),
    ),
  );
}

class _DadosListasCulto {
  _DadosListasCulto({required this.listas, required this.ministrantes})
    : porId = {
        for (final ministrante in ministrantes) ministrante.id: ministrante,
      };

  final List<ListaCulto> listas;
  final List<Ministrante> ministrantes;
  final Map<IdMinistrante, Ministrante> porId;
}

String _descricaoContextoLista(
  ListaCulto lista,
  Map<IdMinistrante, Ministrante> ministrantes,
) {
  final data = lista.data == null
      ? 'Data não informada'
      : _formatarData(lista.data!);
  final ministrante = lista.idMinistrante == null
      ? 'Ministrante não informado'
      : ministrantes[lista.idMinistrante!]?.nome ?? 'Ministrante não informado';
  return '$data · $ministrante';
}

String _formatarData(DataCulto data) =>
    '${data.dia.toString().padLeft(2, '0')}/'
    '${data.mes.toString().padLeft(2, '0')}/${data.ano}';

Future<_EdicaoLista?> _solicitarDadosLista(
  BuildContext context, {
  required String titulo,
  required List<Ministrante> ministrantes,
  ListaCulto? lista,
}) => showDialog<_EdicaoLista>(
  context: context,
  builder: (context) => _DialogoDadosLista(
    titulo: titulo,
    ministrantes: ministrantes,
    lista: lista,
  ),
);

class _EdicaoLista {
  const _EdicaoLista({
    required this.nome,
    required this.data,
    required this.idMinistrante,
  });

  final String nome;
  final DataCulto? data;
  final IdMinistrante? idMinistrante;
}

class _DialogoDadosLista extends StatefulWidget {
  const _DialogoDadosLista({
    required this.titulo,
    required this.ministrantes,
    this.lista,
  });

  final String titulo;
  final List<Ministrante> ministrantes;
  final ListaCulto? lista;

  @override
  State<_DialogoDadosLista> createState() => _DialogoDadosListaState();
}

class _DialogoDadosListaState extends State<_DialogoDadosLista> {
  late final TextEditingController _controlador;
  late DataCulto? _data;
  late IdMinistrante? _idMinistrante;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _controlador = TextEditingController(text: widget.lista?.nome ?? '');
    _data = widget.lista?.data;
    _idMinistrante = widget.lista?.idMinistrante;
  }

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  List<Ministrante> get _opcoesMinistrantes {
    final atual = _idMinistrante;
    final opcoes =
        widget.ministrantes
            .where(
              (ministrante) =>
                  !ministrante.arquivado || ministrante.id == atual,
            )
            .toList()
          ..sort(
            (a, b) =>
                normalizarPesquisa(a.nome)
                    .compareTo(normalizarPesquisa(b.nome)),
          );
    return opcoes;
  }

  Future<void> _escolherData() async {
    final inicial = _data == null
        ? DateTime.now()
        : DateTime(_data!.ano, _data!.mes, _data!.dia);
    final escolhida = await showDatePicker(
      context: context,
      initialDate: inicial,
      firstDate: DateTime(1),
      lastDate: DateTime(9999, 12, 31),
    );
    if (escolhida != null && mounted) {
      setState(() {
        _data = DataCulto(
          ano: escolhida.year,
          mes: escolhida.month,
          dia: escolhida.day,
        );
      });
    }
  }

  void _confirmar() {
    final nome = _controlador.text.trim();
    if (nome.isEmpty) {
      setState(() => _erro = 'Informe o nome da lista.');
      return;
    }
    Navigator.pop(
      context,
      _EdicaoLista(nome: nome, data: _data, idMinistrante: _idMinistrante),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.titulo),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const ValueKey('nome-lista'),
            controller: _controlador,
            autofocus: true,
            decoration: InputDecoration(
              labelText: 'Nome da lista',
              errorText: _erro,
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<IdMinistrante?>(
            key: const ValueKey('ministrante-lista'),
            initialValue: _idMinistrante,
            decoration: const InputDecoration(labelText: 'Ministrante'),
            items: [
              const DropdownMenuItem<IdMinistrante?>(
                value: null,
                child: Text('Ministrante não informado'),
              ),
              for (final ministrante in _opcoesMinistrantes)
                DropdownMenuItem<IdMinistrante?>(
                  value: ministrante.id,
                  child: Text(
                    '${ministrante.nome}${ministrante.arquivado ? ' (arquivado)' : ''}',
                  ),
                ),
            ],
            onChanged: (valor) => setState(() => _idMinistrante = valor),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  _data == null ? 'Data não informada' : _formatarData(_data!),
                  key: const ValueKey('data-lista'),
                ),
              ),
              TextButton(
                onPressed: _escolherData,
                child: const Text('Definir'),
              ),
              if (_data != null)
                TextButton(
                  onPressed: () => setState(() => _data = null),
                  child: const Text('Limpar'),
                ),
            ],
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(onPressed: _confirmar, child: const Text('Salvar')),
    ],
  );
}

class _TelaMinistrantes extends StatefulWidget {
  const _TelaMinistrantes({
    required this.listarMinistrantes,
    required this.criarMinistrante,
    required this.renomearMinistrante,
    required this.arquivarMinistrante,
    required this.restaurarMinistrante,
  });

  final ListarMinistrantes listarMinistrantes;
  final CriarMinistrante criarMinistrante;
  final RenomearMinistrante renomearMinistrante;
  final ArquivarMinistrante arquivarMinistrante;
  final RestaurarMinistrante restaurarMinistrante;

  @override
  State<_TelaMinistrantes> createState() => _TelaMinistrantesState();
}

class _TelaMinistrantesState extends State<_TelaMinistrantes> {
  late Future<List<Ministrante>> _ministrantes;

  @override
  void initState() {
    super.initState();
    _recarregar();
  }

  void _recarregar() {
    _ministrantes = widget.listarMinistrantes.executar();
  }

  Future<void> _criar(List<Ministrante> atuais) async {
    final nome = await _solicitarNomeMinistrante(
      context,
      titulo: 'Novo ministrante',
    );
    if (nome == null || !mounted) return;
    final equivalente = atuais.any(
      (ministrante) =>
          !ministrante.arquivado &&
          normalizarPesquisa(ministrante.nome) == normalizarPesquisa(nome),
    );
    if (equivalente) {
      final confirmar = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Nome já cadastrado'),
          content: const Text(
            'Já existe um ministrante ativo com nome equivalente. Deseja criar outro cadastro?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              key: const ValueKey('confirmar-ministrante-duplicado'),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Criar mesmo assim'),
            ),
          ],
        ),
      );
      if (confirmar != true || !mounted) return;
    }
    await widget.criarMinistrante.executar(nome);
    if (mounted) setState(_recarregar);
  }

  Future<void> _renomear(Ministrante ministrante) async {
    final nome = await _solicitarNomeMinistrante(
      context,
      titulo: 'Renomear ministrante',
      valorInicial: ministrante.nome,
    );
    if (nome == null) return;
    await widget.renomearMinistrante.executar(ministrante.id, nome);
    if (mounted) setState(_recarregar);
  }

  Future<void> _alternarArquivo(Ministrante ministrante) async {
    if (ministrante.arquivado) {
      await widget.restaurarMinistrante.executar(ministrante.id);
    } else {
      await widget.arquivarMinistrante.executar(ministrante.id);
    }
    if (mounted) setState(_recarregar);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Ministrantes')),
    body: FutureBuilder<List<Ministrante>>(
      future: _ministrantes,
      builder: (context, resultado) {
        if (resultado.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (resultado.hasError) {
          return const Center(
            child: Text('Não foi possível carregar os ministrantes.'),
          );
        }
        final ministrantes = List<Ministrante>.from(resultado.requireData)
          ..sort((a, b) {
            final porArquivo = a.arquivado == b.arquivado
                ? 0
                : (a.arquivado ? 1 : -1);
            if (porArquivo != 0) return porArquivo;
            return normalizarPesquisa(a.nome)
                .compareTo(normalizarPesquisa(b.nome));
          });
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const ValueKey('criar-ministrante'),
                  onPressed: () => _criar(ministrantes),
                  icon: const Icon(Icons.person_add_alt_1),
                  label: const Text('Novo ministrante'),
                ),
              ),
            ),
            Expanded(
              child: ministrantes.isEmpty
                  ? const Center(child: Text('Nenhum ministrante cadastrado.'))
                  : ListView.builder(
                      itemCount: ministrantes.length,
                      itemBuilder: (context, indice) {
                        final ministrante = ministrantes[indice];
                        return ListTile(
                          key: ValueKey('ministrante-${ministrante.id.valor}'),
                          title: Text(ministrante.nome),
                          subtitle: ministrante.arquivado
                              ? const Text('Arquivado')
                              : null,
                          trailing: PopupMenuButton<_AcaoMinistrante>(
                            tooltip: 'Ações do ministrante',
                            onSelected: (acao) {
                              switch (acao) {
                                case _AcaoMinistrante.renomear:
                                  _renomear(ministrante);
                                case _AcaoMinistrante.alternarArquivo:
                                  _alternarArquivo(ministrante);
                              }
                            },
                            itemBuilder: (context) => [
                              const PopupMenuItem(
                                value: _AcaoMinistrante.renomear,
                                child: Text('Renomear'),
                              ),
                              PopupMenuItem(
                                value: _AcaoMinistrante.alternarArquivo,
                                child: Text(
                                  ministrante.arquivado
                                      ? 'Restaurar'
                                      : 'Arquivar',
                                ),
                              ),
                            ],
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

enum _AcaoMinistrante { renomear, alternarArquivo }

Future<String?> _solicitarNomeMinistrante(
  BuildContext context, {
  required String titulo,
  String valorInicial = '',
}) => showDialog<String>(
  context: context,
  builder: (context) =>
      _DialogoNomeMinistrante(titulo: titulo, valorInicial: valorInicial),
);

class _DialogoNomeMinistrante extends StatefulWidget {
  const _DialogoNomeMinistrante({
    required this.titulo,
    required this.valorInicial,
  });

  final String titulo;
  final String valorInicial;

  @override
  State<_DialogoNomeMinistrante> createState() =>
      _DialogoNomeMinistranteState();
}

class _DialogoNomeMinistranteState extends State<_DialogoNomeMinistrante> {
  late final TextEditingController _controlador;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _controlador = TextEditingController(text: widget.valorInicial);
  }

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  void _confirmar() {
    final nome = _controlador.text.trim();
    if (nome.isEmpty) {
      setState(() => _erro = 'Informe o nome do ministrante.');
      return;
    }
    Navigator.pop(context, nome);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.titulo),
    content: TextField(
      key: const ValueKey('nome-ministrante'),
      controller: _controlador,
      autofocus: true,
      textInputAction: TextInputAction.done,
      onSubmitted: (_) => _confirmar(),
      decoration: InputDecoration(
        labelText: 'Nome do ministrante',
        errorText: _erro,
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(onPressed: _confirmar, child: const Text('Salvar')),
    ],
  );
}
