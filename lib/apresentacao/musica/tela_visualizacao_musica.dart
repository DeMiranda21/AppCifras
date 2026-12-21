import 'dart:async';

import 'package:flutter/material.dart';

import '../../aplicacao/casos_de_uso/classificacao_musica.dart';
import '../../aplicacao/casos_de_uso/ciclo_vida_versoes_musicas.dart';
import '../../aplicacao/casos_de_uso/editar_versao_musica.dart';
import '../../aplicacao/casos_de_uso/listas_culto.dart';
import '../../aplicacao/portas/consulta_historico_cultos.dart';
import '../../aplicacao/casos_de_uso/musicas.dart';
import '../../aplicacao/casos_de_uso/tom_execucao.dart';
import '../../aplicacao/casos_de_uso/versoes_musicas.dart';
import '../../aplicacao/diagnostico/medicao_desempenho_visualizacao.dart';
import '../../aplicacao/visualizacao/alterar_tom_execucao.dart';
import '../../aplicacao/visualizacao/projetar_musica_para_visualizacao.dart';
import '../../dominio/chordpro/documento_chordpro.dart';
import '../../dominio/entidades/musica.dart';
import '../../dominio/entidades/versao_musica.dart';
import '../../dominio/erros/operacao_versao_musica_nao_permitida.dart';
import '../../dominio/erros/musica_em_uso_em_lista.dart';
import '../../dominio/erros/musica_nao_encontrada.dart';
import '../../dominio/objetos_de_valor/id_item_lista_culto.dart';
import '../../dominio/objetos_de_valor/id_musica.dart';
import '../../dominio/objetos_de_valor/id_versao_musica.dart';
import '../../dominio/objetos_de_valor/tom.dart';
import '../../dominio/servicos/parser_acorde.dart';
import '../compartilhado/indicador_biblioteca_oficial.dart';
import 'contexto_navegacao_lista_culto.dart';
import '../historico/tela_historico.dart';
import 'controle_tela_ativa.dart';
import 'escala_visualizacao_cifra.dart';
import 'seletor_versoes.dart';
import 'tela_edicao_musica.dart';

class TelaVisualizacaoMusica extends StatefulWidget {
  const TelaVisualizacaoMusica({
    super.key,
    required this.idMusica,
    this.idVersaoMusica,
    this.consultaHistoricoCultos,
    this.aoAbrirOrigemHistorico,
    required this.obterMusicaPorId,
    this.obterVersaoMusicaPorId,
    this.listarVersoesMusica,
    this.criarVersaoMusica,
    required this.atualizarMusica,
    required this.editarVersaoMusica,
    this.definirVersaoPrincipal,
    this.organizacaoVersoes,
    required this.excluirMusica,
    this.projetarMusicaParaVisualizacao,
    this.alterarTomExecucao,
    this.obterUltimoTomExecucao,
    this.salvarUltimoTomExecucao,
    this.removerUltimoTomExecucao,
    this.obterClassificacaoMusica,
    this.salvarClassificacaoMusica,
    this.aoAlterarBiblioteca,
    this.contextoListaCulto,
    this.atualizarTomItemListaCulto,
    this.medicaoDesempenho,
    this.controleTelaAtiva = const ControleTelaAtivaWakelockPlus(),
  });

  final IdMusica idMusica;
  final IdVersaoMusica? idVersaoMusica;
  final ConsultaHistoricoCultos? consultaHistoricoCultos;
  final AbrirOrigemHistorico? aoAbrirOrigemHistorico;
  final ObterMusicaPorId obterMusicaPorId;
  final ObterVersaoMusicaPorId? obterVersaoMusicaPorId;
  final ListarVersoesMusica? listarVersoesMusica;
  final CriarVersaoMusica? criarVersaoMusica;
  final EditarVersaoMusica editarVersaoMusica;
  final DefinirVersaoPrincipal? definirVersaoPrincipal;
  final OrganizacaoVersoes? organizacaoVersoes;
  final AtualizarMusica atualizarMusica;
  final ObterClassificacaoMusica? obterClassificacaoMusica;
  final SalvarClassificacaoMusica? salvarClassificacaoMusica;
  final VoidCallback? aoAlterarBiblioteca;
  final ExcluirMusica excluirMusica;
  final ProjetarMusicaParaVisualizacao? projetarMusicaParaVisualizacao;
  final AlterarTomExecucao? alterarTomExecucao;
  final ObterUltimoTomExecucao? obterUltimoTomExecucao;
  final SalvarUltimoTomExecucao? salvarUltimoTomExecucao;
  final RemoverUltimoTomExecucao? removerUltimoTomExecucao;
  final ContextoNavegacaoListaCulto? contextoListaCulto;
  final AtualizarTomItemListaCulto? atualizarTomItemListaCulto;
  final MedicaoDesempenhoVisualizacao? medicaoDesempenho;
  final ControleTelaAtiva controleTelaAtiva;

  @override
  State<TelaVisualizacaoMusica> createState() => _TelaVisualizacaoMusicaState();
}

class _TelaVisualizacaoMusicaState extends State<TelaVisualizacaoMusica> {
  static const _distanciaMinimaDoSwipe = 72.0;
  static const _proporcaoMinimaHorizontalDoSwipe = 1.5;

  late Future<_DadosVisualizacaoMusica?> _dadosVisualizacao;
  late final ProjetarMusicaParaVisualizacao _projetarMusica;
  late final AlterarTomExecucao _alterarTomExecucao;
  late IdMusica _idMusicaAtual;
  late IdVersaoMusica _idVersaoMusicaAtual;
  ContextoNavegacaoListaCulto? _contextoListaCulto;
  final _tonsEmGravacao = <IdItemListaCulto>{};
  final _rolagem = ScrollController();
  final _ponteirosDoZoom = <int, Offset>{};
  Tom? _tomExecucao;
  ProjecaoMusicaVisualizacao? _projecaoEmCache;
  IdVersaoMusica? _idVersaoDaProjecaoEmCache;
  Tom? _tomDaProjecaoEmCache;
  List<AcordeNaoTransponivelVisualizacao>? _problemasEmCache;
  var _escalaCifra = EscalaVisualizacaoCifra.padrao;
  EscalaVisualizacaoCifra? _escalaNoInicioDoZoom;
  double? _distanciaInicialDoZoom;
  int? _ponteiroDoSwipe;
  Offset? _inicioDoSwipe;
  var _gestoPossuiMultiplosPonteiros = false;
  var _excluindo = false;
  var _alterandoVersao = false;
  String? _erroExclusao;
  var _conclusaoMedicaoAgendada = false;

  @override
  void initState() {
    super.initState();
    _contextoListaCulto = widget.contextoListaCulto;
    _idMusicaAtual = _contextoListaCulto?.itemAtual.idMusica ?? widget.idMusica;
    _idVersaoMusicaAtual =
        _contextoListaCulto?.itemAtual.idVersaoMusica ??
        widget.idVersaoMusica ??
        IdVersaoMusica(_idMusicaAtual.valor);
    _dadosVisualizacao = _carregarDadosVisualizacao();
    _projetarMusica =
        widget.projetarMusicaParaVisualizacao ??
        ProjetarMusicaParaVisualizacao();
    _alterarTomExecucao = widget.alterarTomExecucao ?? AlterarTomExecucao();
    unawaited(_ativarTelaAtiva());
  }

  @override
  void dispose() {
    unawaited(_desativarTelaAtiva());
    _rolagem.dispose();
    super.dispose();
  }

  Future<void> _ativarTelaAtiva() async {
    try {
      await widget.controleTelaAtiva.ativar();
    } catch (_) {
      // O wake lock é auxiliar e não pode impedir a leitura da cifra.
    }
  }

  Future<void> _desativarTelaAtiva() async {
    try {
      await widget.controleTelaAtiva.desativar();
    } catch (_) {
      // O wake lock é auxiliar e não pode impedir a leitura da cifra.
    }
  }

  Future<void> _abrirEdicao(
    Musica musica, {
    String? textoParaLocalizacao,
    required VersaoMusica versao,
  }) async {
    IdVersaoMusica? idSalvo;
    unawaited(_desativarTelaAtiva());
    final alterada = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (context) => TelaEdicaoMusica(
          musica: musica,
          versao: versao,
          aoSalvarVersao: (salva) => idSalvo = salva.id,
          editarVersaoMusica: widget.editarVersaoMusica,
          definirVersaoPrincipal: widget.definirVersaoPrincipal,
          obterClassificacaoMusica: widget.obterClassificacaoMusica,
          salvarClassificacaoMusica: widget.salvarClassificacaoMusica,
          textoParaLocalizacao: textoParaLocalizacao,
        ),
      ),
    );
    if (mounted) {
      unawaited(_ativarTelaAtiva());
    }
    if (alterada == true && mounted) {
      widget.aoAlterarBiblioteca?.call();
      setState(() {
        if (_contextoListaCulto == null && idSalvo != null) {
          _idVersaoMusicaAtual = idSalvo!;
        }
        _tomExecucao = null;
        _limparCacheDaVisualizacao();
        _dadosVisualizacao = _carregarDadosVisualizacao();
      });
    }
  }

  Future<void> _alterarTom(Musica musica, Tom tomInicial, int semitons) async {
    if (_gravandoTomDoItemAtual) return;
    final tomAtual = _tomExecucao ?? tomInicial;
    final novoTom = _alterarTomExecucao.executar(tomAtual, semitons);
    final resultado = _projetarMusica.executar(musica, novoTom);
    if (resultado is TransposicaoVisualizacaoIndisponivel) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Não foi possível alterar o tom. Revise os acordes destacados na cifra.',
          ),
        ),
      );
      return;
    }

    final contextoLista = _contextoListaCulto;
    if (contextoLista != null) {
      final atualizarTomItem = widget.atualizarTomItemListaCulto;
      if (atualizarTomItem == null) {
        setState(() => _tomExecucao = novoTom);
        return;
      }
      final idItem = contextoLista.itemAtual.id;
      setState(() => _tonsEmGravacao.add(idItem));
      try {
        final itemAtualizado = await atualizarTomItem.executar(
          contextoLista.idLista,
          idItem,
          novoTom,
        );
        if (!mounted) return;
        setState(() {
          final contextoAtual = _contextoListaCulto!;
          _contextoListaCulto = contextoAtual.substituirItem(itemAtualizado);
          if (contextoAtual.itemAtual.id == idItem) {
            _tomExecucao = itemAtualizado.tom;
          }
        });
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Não foi possível salvar o tom neste item.'),
            ),
          );
        }
      } finally {
        if (mounted) setState(() => _tonsEmGravacao.remove(idItem));
      }
      return;
    }

    setState(() => _tomExecucao = novoTom);
    try {
      if (novoTom == musica.tomOriginal) {
        await widget.removerUltimoTomExecucao?.executar(_idVersaoMusicaAtual);
      } else {
        await widget.salvarUltimoTomExecucao?.executar(
          _idVersaoMusicaAtual,
          novoTom,
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'O tom foi alterado, mas não foi possível lembrá-lo para a próxima abertura.',
            ),
          ),
        );
      }
    }
  }

  void _navegarNaLista(int deslocamento) {
    final contexto = _contextoListaCulto;
    if (contexto == null) return;
    final novoIndice = contexto.indiceAtual + deslocamento;
    if (novoIndice < 0 || novoIndice >= contexto.itens.length) return;
    setState(() {
      _contextoListaCulto = contexto.comIndice(novoIndice);
      _idMusicaAtual = _contextoListaCulto!.itemAtual.idMusica;
      _idVersaoMusicaAtual = _contextoListaCulto!.itemAtual.idVersaoMusica;
      _tomExecucao = null;
      _limparCacheDaVisualizacao();
      _dadosVisualizacao = _carregarDadosVisualizacao();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_rolagem.hasClients) {
        _rolagem.jumpTo(0);
      }
    });
  }

  bool get _gravandoTomDoItemAtual =>
      _tonsEmGravacao.contains(_contextoListaCulto?.itemAtual.id);

  void _iniciarPonteiroDoZoom(PointerDownEvent evento) {
    _ponteirosDoZoom[evento.pointer] = evento.position;
    if (_ponteirosDoZoom.length == 1) {
      _ponteiroDoSwipe = evento.pointer;
      _inicioDoSwipe = evento.position;
      _gestoPossuiMultiplosPonteiros = false;
    } else {
      _gestoPossuiMultiplosPonteiros = true;
      _ponteiroDoSwipe = null;
      _inicioDoSwipe = null;
    }
    if (_ponteirosDoZoom.length == 2) {
      _escalaNoInicioDoZoom = _escalaCifra;
      _distanciaInicialDoZoom = _distanciaEntrePonteiros;
    }
  }

  void _atualizarPonteiroDoZoom(PointerMoveEvent evento) {
    if (!_ponteirosDoZoom.containsKey(evento.pointer)) {
      return;
    }
    _ponteirosDoZoom[evento.pointer] = evento.position;
    final escalaInicial = _escalaNoInicioDoZoom;
    final distanciaInicial = _distanciaInicialDoZoom;
    final distanciaAtual = _distanciaEntrePonteiros;
    if (escalaInicial == null ||
        distanciaInicial == null ||
        distanciaAtual == null ||
        distanciaInicial == 0) {
      return;
    }
    final novaEscala = escalaInicial.aplicarFator(
      distanciaAtual / distanciaInicial,
    );
    if (novaEscala == _escalaCifra) {
      return;
    }
    setState(() => _escalaCifra = novaEscala);
  }

  void _encerrarPonteiroDoZoom(PointerEvent evento) {
    _ponteirosDoZoom.remove(evento.pointer);
    if (_ponteirosDoZoom.length < 2) {
      _escalaNoInicioDoZoom = null;
      _distanciaInicialDoZoom = null;
    }
    if (_ponteirosDoZoom.isEmpty) {
      _gestoPossuiMultiplosPonteiros = false;
    }
  }

  void _encerrarPonteiro(PointerUpEvent evento) {
    _reconhecerSwipe(evento);
    _encerrarPonteiroDoZoom(evento);
  }

  void _cancelarPonteiro(PointerCancelEvent evento) {
    _encerrarPonteiroDoZoom(evento);
  }

  void _reconhecerSwipe(PointerUpEvent evento) {
    final inicio = _inicioDoSwipe;
    if (_contextoListaCulto == null ||
        _gestoPossuiMultiplosPonteiros ||
        _ponteiroDoSwipe != evento.pointer ||
        inicio == null) {
      return;
    }
    final deslocamento = evento.position - inicio;
    final distanciaHorizontal = deslocamento.dx.abs();
    final distanciaVertical = deslocamento.dy.abs();
    if (distanciaHorizontal < _distanciaMinimaDoSwipe ||
        distanciaHorizontal <
            distanciaVertical * _proporcaoMinimaHorizontalDoSwipe) {
      return;
    }
    _navegarNaLista(deslocamento.dx < 0 ? 1 : -1);
  }

  double? get _distanciaEntrePonteiros {
    if (_ponteirosDoZoom.length != 2) {
      return null;
    }
    final posicoes = _ponteirosDoZoom.values.toList(growable: false);
    return (posicoes[0] - posicoes[1]).distance;
  }

  void _redefinirEscalaDaCifra() {
    if (_escalaCifra == EscalaVisualizacaoCifra.padrao) {
      return;
    }
    setState(() => _escalaCifra = EscalaVisualizacaoCifra.padrao);
  }

  void _limparCacheDaVisualizacao() {
    _projecaoEmCache = null;
    _idVersaoDaProjecaoEmCache = null;
    _tomDaProjecaoEmCache = null;
    _problemasEmCache = null;
  }

  Future<void> _abrirSeletorVersoes(VersaoMusica versaoAtual) async {
    final listarVersoes = widget.listarVersoesMusica;
    if (listarVersoes == null || _contextoListaCulto != null) {
      return;
    }
    final List<OpcaoVersao> versoes;
    try {
      versoes = await listarVersoes.paraSeletor(_idMusicaAtual);
    } catch (_) {
      if (mounted) _avisarVersao('Não foi possível carregar as versões.');
      return;
    }
    if (!mounted) return;
    final resultado = await showModalBottomSheet<EscolhaVersao>(
      context: context,
      builder: (_) => SeletorVersoes(
        versoes: versoes,
        atual: versaoAtual.id,
        podeCriar: widget.criarVersaoMusica != null,
        podeOrganizar: widget.organizacaoVersoes != null,
        podeDefinirPrincipal: widget.definirVersaoPrincipal != null,
      ),
    );
    if (!mounted || resultado == null) return;
    final (:acao, :versao) = resultado;
    if (acao == AcaoVersao.abrir) {
      _selecionarVersao(versao.id);
      return;
    }
    if (acao == AcaoVersao.criar) {
      await _criarVersao(versaoAtual);
      return;
    }
    final nome = acao == AcaoVersao.renomear
        ? await pedirNomeVersao(context, versao.nome)
        : null;
    if (!mounted || (acao == AcaoVersao.renomear && nome == null)) return;
    if (acao == AcaoVersao.excluir &&
        !await confirmarExclusaoVersao(context, versao.nome)) {
      return;
    }
    if (!mounted) return;
    final organizar = widget.organizacaoVersoes;
    setState(() => _alterandoVersao = true);
    try {
      switch (acao) {
        case AcaoVersao.principal:
          await widget.definirVersaoPrincipal!.executar(versao.id);
        case AcaoVersao.renomear:
          await organizar!.renomear.executar(versao.id, nome!);
        case AcaoVersao.arquivar:
          await organizar!.arquivar.executar(versao.id);
        case AcaoVersao.restaurar:
          await organizar!.restaurar.executar(versao.id);
        case AcaoVersao.excluir:
          await organizar!.excluir.executar(versao.id);
        case AcaoVersao.abrir:
        case AcaoVersao.criar:
          return;
      }
      if (!mounted) return;
      widget.aoAlterarBiblioteca?.call();
      final atual = versao.id == versaoAtual.id;
      if (atual &&
          (acao == AcaoVersao.arquivar || acao == AcaoVersao.excluir)) {
        _selecionarVersao(versoes.singleWhere((v) => v.principal).id);
      } else if (atual) {
        setState(() => _dadosVisualizacao = _carregarDadosVisualizacao());
      } else if (acao == AcaoVersao.principal) {
        _selecionarVersao(versao.id);
      }
      if (acao != AcaoVersao.principal) _avisarVersao(acao.sucesso);
    } on VersaoMusicaEmUsoEmLista {
      if (mounted) {
        _avisarVersao('A versão está em uma Lista e não pode ser excluída.');
      }
    } catch (_) {
      if (mounted) {
        _avisarVersao('Não foi possível alterar a versão. Tente novamente.');
      }
    } finally {
      if (mounted) setState(() => _alterandoVersao = false);
    }
  }

  void _avisarVersao(String mensagem) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(mensagem)));
  }

  void _selecionarVersao(IdVersaoMusica idVersao) {
    if (idVersao == _idVersaoMusicaAtual) {
      return;
    }
    setState(() {
      _idVersaoMusicaAtual = idVersao;
      _tomExecucao = null;
      _limparCacheDaVisualizacao();
      _dadosVisualizacao = _carregarDadosVisualizacao();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_rolagem.hasClients) {
        _rolagem.jumpTo(0);
      }
    });
  }

  Future<void> _criarVersao(VersaoMusica origem) async {
    final criarVersao = widget.criarVersaoMusica;
    if (criarVersao == null) {
      return;
    }
    var nomeDigitado = '';
    final nome = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Criar nova versão'),
        content: TextField(
          autofocus: true,
          onChanged: (valor) => nomeDigitado = valor,
          decoration: const InputDecoration(labelText: 'Nome da versão'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(nomeDigitado),
            child: const Text('Criar'),
          ),
        ],
      ),
    );
    if (nome == null || !mounted) {
      return;
    }
    try {
      final novaVersao = await criarVersao.executar(origem: origem, nome: nome);
      if (!mounted) {
        return;
      }
      _selecionarVersao(novaVersao.id);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Versão "${novaVersao.nome}" criada.')),
      );
    } on ArgumentError {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Informe um nome para a versão.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível criar a versão.')),
        );
      }
    }
  }

  Future<void> _excluir(Musica musica) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Excluir "${musica.titulo}"?'),
        content: const Text('Esta ação removerá a música da biblioteca.'),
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
    if (confirmar != true || !mounted || _excluindo) return;
    setState(() {
      _excluindo = true;
      _erroExclusao = null;
    });
    try {
      await widget.excluirMusica.executar(musica.id, confirmada: true);
      if (mounted) Navigator.of(context).pop(true);
    } on MusicaNaoEncontrada {
      if (mounted) {
        setState(() {
          _excluindo = false;
          _erroExclusao = 'A música não foi encontrada na biblioteca.';
        });
      }
    } on MusicaEmUsoEmLista {
      if (mounted) {
        setState(() {
          _excluindo = false;
          _erroExclusao =
              'Não é possível excluir uma música usada em Lista de Culto.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _excluindo = false;
          _erroExclusao = 'Não foi possível excluir a música. Tente novamente.';
        });
      }
    }
  }

  @override
  Widget build(
    BuildContext context,
  ) => FutureBuilder<_DadosVisualizacaoMusica?>(
    future: _dadosVisualizacao,
    builder: (context, resultado) {
      final dadosVisualizacao = resultado.data;
      final musica = dadosVisualizacao?.musica;
      Widget construirTela() => Scaffold(
        appBar: AppBar(
          title: const Text('Cifra'),
          actions: [
            if (resultado.connectionState == ConnectionState.done &&
                musica != null)
              IconButton(
                tooltip: 'Redefinir tamanho da cifra',
                icon: const Icon(Icons.restart_alt),
                onPressed: _escalaCifra == EscalaVisualizacaoCifra.padrao
                    ? null
                    : _redefinirEscalaDaCifra,
              ),
            if (resultado.connectionState == ConnectionState.done &&
                !resultado.hasError &&
                musica != null)
              IconButton(
                tooltip: 'Editar música',
                icon: const Icon(Icons.edit_outlined),
                onPressed: _excluindo
                    ? null
                    : () => _abrirEdicao(
                        musica,
                        versao: dadosVisualizacao!.versao,
                      ),
              ),
            if (resultado.connectionState == ConnectionState.done &&
                musica != null)
              PopupMenuButton<String>(
                enabled: !_excluindo,
                onSelected: (acao) {
                  if (acao == 'historico') {
                    final consulta = widget.consultaHistoricoCultos!;
                    Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) => TelaHistorico(
                          consulta: consulta,
                          idMusica: musica.id,
                          aoAbrirOrigem: widget.aoAbrirOrigemHistorico,
                        ),
                      ),
                    );
                  } else {
                    _excluir(musica);
                  }
                },
                itemBuilder: (context) => [
                  if (widget.consultaHistoricoCultos != null)
                    const PopupMenuItem(
                      value: 'historico',
                      child: Text('Histórico da música'),
                    ),
                  const PopupMenuItem(value: 'excluir', child: Text('Excluir')),
                ],
              ),
          ],
        ),
        body: switch (resultado.connectionState) {
          ConnectionState.done when resultado.hasError || musica == null =>
            const _EstadoErroMusica(),
          ConnectionState.done => Column(
            children: [
              if (_excluindo) const LinearProgressIndicator(),
              if (_erroExclusao != null)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    _erroExclusao!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              Expanded(
                child: _ConteudoMusica(
                  projecao: _projecaoAtual(
                    musica!,
                    dadosVisualizacao!.tomInicial,
                  ),
                  problemasTransposicao: _problemasTransposicaoAtuais(musica),
                  aoRevisarProblema: (problema) => _abrirEdicao(
                    musica,
                    versao: dadosVisualizacao.versao,
                    textoParaLocalizacao: problema.textoOriginal,
                  ),
                  nomeVersao: dadosVisualizacao.versao.nome,
                  versaoOficial: dadosVisualizacao.versaoOficial,
                  versaoPrincipal: dadosVisualizacao.versao.principal,
                  aoAbrirSeletorVersoes:
                      _contextoListaCulto == null &&
                          widget.listarVersoesMusica != null
                      ? () => _abrirSeletorVersoes(dadosVisualizacao.versao)
                      : null,
                  aoDiminuirTom: _excluindo || _gravandoTomDoItemAtual
                      ? null
                      : () => _alterarTom(
                          musica,
                          dadosVisualizacao.tomInicial,
                          -1,
                        ),
                  aoAumentarTom: _excluindo || _gravandoTomDoItemAtual
                      ? null
                      : () => _alterarTom(
                          musica,
                          dadosVisualizacao.tomInicial,
                          1,
                        ),
                  controladorRolagem: _rolagem,
                  escalaCifra: _escalaCifra,
                  aoIniciarPonteiroDoZoom: _iniciarPonteiroDoZoom,
                  aoAtualizarPonteiroDoZoom: _atualizarPonteiroDoZoom,
                  aoEncerrarPonteiro: _encerrarPonteiro,
                  aoCancelarPonteiro: _cancelarPonteiro,
                ),
              ),
            ],
          ),
          _ => const Center(child: CircularProgressIndicator()),
        },
        bottomNavigationBar: _contextoListaCulto == null
            ? null
            : _BarraNavegacaoListaCulto(contexto: _contextoListaCulto!),
      );
      final medicao = widget.medicaoDesempenho;
      final tela = medicao == null
          ? construirTela()
          : medicao.medirConstrucaoInterface(construirTela);
      if (resultado.connectionState == ConnectionState.done) {
        _agendarConclusaoMedicao(
          sucesso: !resultado.hasError && musica != null,
        );
      }
      return PopScope<bool>(
        canPop: !_alterandoVersao,
        child: AbsorbPointer(absorbing: _alterandoVersao, child: tela),
      );
    },
  );

  void _agendarConclusaoMedicao({required bool sucesso}) {
    if (_conclusaoMedicaoAgendada || widget.medicaoDesempenho == null) return;
    _conclusaoMedicaoAgendada = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.medicaoDesempenho?.concluirApresentacao(sucesso: sucesso);
    });
  }

  Future<_DadosVisualizacaoMusica?> _carregarDadosVisualizacao() {
    final medicao = widget.medicaoDesempenho;
    return medicao == null
        ? _executarCarregamentoDadosVisualizacao()
        : medicao.executarNoContexto(_executarCarregamentoDadosVisualizacao);
  }

  Future<_DadosVisualizacaoMusica?>
  _executarCarregamentoDadosVisualizacao() async {
    final medicao = widget.medicaoDesempenho;
    final idMusica = _idMusicaAtual;
    final idVersao = _idVersaoMusicaAtual;
    final tomDoItem = _contextoListaCulto?.itemAtual.tom;
    final catalogo = medicao == null
        ? await widget.obterMusicaPorId.executar(idMusica)
        : await medicao.medirCarregamentoCatalogo(
            () => widget.obterMusicaPorId.executar(idMusica),
          );
    if (catalogo == null) {
      medicao?.marcarDadosProntos();
      return null;
    }
    Future<VersaoMusica> carregarVersao() async =>
        await widget.obterVersaoMusicaPorId?.executar(idVersao) ??
        catalogo.versaoPrincipal;
    final versao = medicao == null
        ? await carregarVersao()
        : await medicao.medirCarregamentoVersao(carregarVersao);
    if (versao.idMusica != catalogo.id) {
      medicao?.marcarDadosProntos();
      return null;
    }
    final versaoParaProjecao = versao.principal
        ? versao
        : VersaoMusica(
            id: versao.id,
            idMusica: versao.idMusica,
            nome: versao.nome,
            documento: versao.documento,
            principal: true,
            arquivada: false,
          );
    final musica = Musica(
      id: catalogo.id,
      titulo: catalogo.titulo,
      artista: catalogo.artista,
      versaoPrincipal: versaoParaProjecao,
    );
    final ultimoTom = tomDoItem != null
        ? null
        : await widget.obterUltimoTomExecucao?.executar(versao.id);
    final dados = _DadosVisualizacaoMusica(
      musica: musica,
      versao: versao,
      versaoOficial: await widget.editarVersaoMusica.avaliarPolitica.ehOficial(
        versao.id,
      ),
      tomInicial: tomDoItem ?? ultimoTom ?? musica.tomOriginal,
    );
    medicao?.marcarDadosProntos();
    return dados;
  }

  ProjecaoMusicaVisualizacao _projecaoAtual(Musica musica, Tom tomInicial) {
    final tomExecucao = _tomExecucao ?? tomInicial;
    final projecaoEmCache = _projecaoEmCache;
    if (projecaoEmCache != null &&
        _idVersaoDaProjecaoEmCache == _idVersaoMusicaAtual &&
        _tomDaProjecaoEmCache == tomExecucao) {
      return projecaoEmCache;
    }
    final medicao = widget.medicaoDesempenho;
    final resultado = medicao == null
        ? _projetarMusica.executar(musica, tomExecucao)
        : medicao.medirProcessamentoMusical(
            () => _projetarMusica.executar(musica, tomExecucao),
          );
    final projecao = resultado is ProjecaoMusicaVisualizacao
        ? resultado
        : (resultado as TransposicaoVisualizacaoIndisponivel)
              .projecaoNoTomOriginal;
    _projecaoEmCache = projecao;
    _idVersaoDaProjecaoEmCache = _idVersaoMusicaAtual;
    _tomDaProjecaoEmCache = tomExecucao;
    return projecao;
  }

  List<AcordeNaoTransponivelVisualizacao> _problemasTransposicaoAtuais(
    Musica musica,
  ) {
    final problemasEmCache = _problemasEmCache;
    if (problemasEmCache != null &&
        _idVersaoDaProjecaoEmCache == _idVersaoMusicaAtual) {
      return problemasEmCache;
    }
    final medicao = widget.medicaoDesempenho;
    final problemas = medicao == null
        ? _projetarMusica.problemasDeTransposicao(musica)
        : medicao.medirProcessamentoMusical(
            () => _projetarMusica.problemasDeTransposicao(musica),
          );
    _problemasEmCache = problemas;
    return problemas;
  }
}

class _DadosVisualizacaoMusica {
  const _DadosVisualizacaoMusica({
    required this.musica,
    required this.versao,
    required this.versaoOficial,
    required this.tomInicial,
  });

  final Musica musica;
  final VersaoMusica versao;
  final bool versaoOficial;
  final Tom tomInicial;
}

class _ConteudoMusica extends StatelessWidget {
  const _ConteudoMusica({
    required this.projecao,
    required this.aoDiminuirTom,
    required this.aoAumentarTom,
    required this.controladorRolagem,
    required this.problemasTransposicao,
    required this.aoRevisarProblema,
    required this.escalaCifra,
    required this.aoIniciarPonteiroDoZoom,
    required this.aoAtualizarPonteiroDoZoom,
    required this.aoEncerrarPonteiro,
    required this.aoCancelarPonteiro,
    required this.nomeVersao,
    required this.versaoPrincipal,
    required this.versaoOficial,
    this.aoAbrirSeletorVersoes,
  });

  final ProjecaoMusicaVisualizacao projecao;
  final VoidCallback? aoDiminuirTom;
  final VoidCallback? aoAumentarTom;
  final ScrollController controladorRolagem;
  final List<AcordeNaoTransponivelVisualizacao> problemasTransposicao;
  final ValueChanged<AcordeNaoTransponivelVisualizacao> aoRevisarProblema;
  final EscalaVisualizacaoCifra escalaCifra;
  final PointerDownEventListener aoIniciarPonteiroDoZoom;
  final PointerMoveEventListener aoAtualizarPonteiroDoZoom;
  final PointerUpEventListener aoEncerrarPonteiro;
  final PointerCancelEventListener aoCancelarPonteiro;
  final String nomeVersao;
  final bool versaoPrincipal;
  final bool versaoOficial;
  final VoidCallback? aoAbrirSeletorVersoes;

  @override
  Widget build(BuildContext context) {
    final rotuloVersao = Text(
      'Versão: $nomeVersao${versaoPrincipal ? ' (Principal)' : ''}',
    );
    final linhas = <Widget>[];
    var emRefrao = false;
    var indiceLinha = 0;
    var ultimaLinhaRenderizadaVazia = false;
    var houveDiretivaInvisivelDesdeUltimaLinha = false;

    for (final elemento in projecao.elementos) {
      if (elemento is InicioRefraoChordPro) {
        emRefrao = true;
        houveDiretivaInvisivelDesdeUltimaLinha = true;
        continue;
      }
      if (elemento is FimRefraoChordPro) {
        emRefrao = false;
        houveDiretivaInvisivelDesdeUltimaLinha = true;
        continue;
      }
      if (elemento is LinhaChordPro ||
          elemento is LinhaNaoInterpretadaChordPro) {
        final linhaVisualmenteVazia =
            elemento is LinhaChordPro &&
            elemento.conteudoOriginal.trim().isEmpty;
        if (linhaVisualmenteVazia &&
            ultimaLinhaRenderizadaVazia &&
            houveDiretivaInvisivelDesdeUltimaLinha) {
          houveDiretivaInvisivelDesdeUltimaLinha = false;
          continue;
        }
        linhas.add(
          _LinhaDaMusica(
            key: ValueKey('linha-$indiceLinha'),
            elemento: elemento,
            emRefrao: emRefrao,
            escalaCifra: escalaCifra,
          ),
        );
        indiceLinha += 1;
        ultimaLinhaRenderizadaVazia = linhaVisualmenteVazia;
        houveDiretivaInvisivelDesdeUltimaLinha = false;
        continue;
      }
      houveDiretivaInvisivelDesdeUltimaLinha = true;
    }

    return Listener(
      key: const ValueKey('conteudo-cifra'),
      onPointerDown: aoIniciarPonteiroDoZoom,
      onPointerMove: aoAtualizarPonteiroDoZoom,
      onPointerUp: aoEncerrarPonteiro,
      onPointerCancel: aoCancelarPonteiro,
      child: ListView(
        controller: controladorRolagem,
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            projecao.titulo,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 4),
          Text(
            projecao.artista,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (aoAbrirSeletorVersoes == null)
            Row(
              children: [
                if (versaoOficial) ...[
                  const IndicadorBibliotecaOficial(),
                  const SizedBox(width: 6),
                ],
                Flexible(child: rotuloVersao),
              ],
            )
          else
            TextButton.icon(
              key: const ValueKey('seletor-versoes-musica'),
              onPressed: aoAbrirSeletorVersoes,
              icon: versaoOficial
                  ? const IndicadorBibliotecaOficial()
                  : const Icon(Icons.library_music_outlined),
              label: rotuloVersao,
            ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                tooltip: 'Diminuir tom',
                icon: const Icon(Icons.remove),
                onPressed: aoDiminuirTom,
              ),
              Text(
                'Tom: ${_formatarTom(projecao.tomExecucao)}',
                key: const ValueKey('tom-execucao'),
              ),
              IconButton(
                tooltip: 'Aumentar tom',
                icon: const Icon(Icons.add),
                onPressed: aoAumentarTom,
              ),
            ],
          ),
          if (projecao.tomExecucao != projecao.tomOriginal)
            Text('Original: ${_formatarTom(projecao.tomOriginal)}'),
          if (problemasTransposicao.isNotEmpty) ...[
            const SizedBox(height: 12),
            _AvisoProblemasTransposicao(
              problemas: problemasTransposicao,
              aoRevisar: aoRevisarProblema,
            ),
          ],
          const SizedBox(height: 24),
          ...linhas,
        ],
      ),
    );
  }

  String _formatarTom(Tom tom) =>
      '${tom.notaFundamental}${tom.modo == ModoTom.menor ? ' menor' : ''}';
}

class _AvisoProblemasTransposicao extends StatelessWidget {
  const _AvisoProblemasTransposicao({
    required this.problemas,
    required this.aoRevisar,
  });

  final List<AcordeNaoTransponivelVisualizacao> problemas;
  final ValueChanged<AcordeNaoTransponivelVisualizacao> aoRevisar;

  @override
  Widget build(BuildContext context) {
    final quantidade = problemas.length;
    return Card(
      color: Theme.of(context).colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            const Icon(Icons.warning_amber_outlined),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '$quantidade ${quantidade == 1 ? 'trecho impede' : 'trechos impedem'} a transposição.',
              ),
            ),
            TextButton(
              key: const ValueKey('revisar-problema-transposicao'),
              onPressed: () => aoRevisar(problemas.first),
              child: const Text('Revisar'),
            ),
          ],
        ),
      ),
    );
  }
}

class _BarraNavegacaoListaCulto extends StatelessWidget {
  const _BarraNavegacaoListaCulto({required this.contexto});

  final ContextoNavegacaoListaCulto contexto;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Material(
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Center(
          heightFactor: 1,
          child: Text(
            '${contexto.indiceAtual + 1} de ${contexto.itens.length}',
            key: const ValueKey('navegacao-lista-posicao'),
          ),
        ),
      ),
    ),
  );
}

class _LinhaDaMusica extends StatelessWidget {
  const _LinhaDaMusica({
    super.key,
    required this.elemento,
    required this.emRefrao,
    required this.escalaCifra,
  });

  final ElementoDocumentoChordPro elemento;
  final bool emRefrao;
  final EscalaVisualizacaoCifra escalaCifra;

  @override
  Widget build(BuildContext context) {
    final estiloBase = Theme.of(context).textTheme.bodyLarge;
    final estiloLetra = estiloBase?.copyWith(
      fontFamily: 'monospace',
      fontSize: (estiloBase.fontSize ?? 16) * escalaCifra.valor,
    );
    final conteudo = switch (elemento) {
      LinhaChordPro linha when linha.conteudoOriginal.trim().isEmpty =>
        SizedBox(
          key: const ValueKey('linha-vazia'),
          height: 16 * escalaCifra.valor,
        ),
      LinhaChordPro linha => _LinhaInterpretada(
        linha: linha,
        estiloLetra: estiloLetra,
      ),
      LinhaNaoInterpretadaChordPro linha => Text(
        linha.conteudoOriginal,
        style: estiloLetra,
      ),
      _ => const SizedBox.shrink(),
    };

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: emRefrao ? const EdgeInsets.symmetric(horizontal: 8) : null,
      color: emRefrao
          ? Theme.of(context).colorScheme.secondaryContainer
                .withValues(alpha: 0.35)
          : null,
      child: conteudo,
    );
  }
}

class _LinhaInterpretada extends StatelessWidget {
  const _LinhaInterpretada({required this.linha, required this.estiloLetra});

  final LinhaChordPro linha;
  final TextStyle? estiloLetra;

  @override
  Widget build(BuildContext context) {
    final unidades = _criarUnidades(linha);
    return LayoutBuilder(
      builder: (context, constraints) {
        final estiloAcorde = estiloLetra?.copyWith(
          color: Theme.of(context).colorScheme.primary,
          fontWeight: FontWeight.bold,
        );
        final segmentos = _CompositorLinhaMusical(
          estiloLetra: estiloLetra,
          estiloAcorde: estiloAcorde,
          direcaoTexto: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        ).compor(unidades, constraints.maxWidth);
        return Column(
          key: const ValueKey('linha-musical-responsiva'),
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var indice = 0; indice < segmentos.length; indice += 1)
              _SegmentoLinhaMusical(
                key: ValueKey('fragmento-$indice'),
                unidades: segmentos[indice],
                estiloLetra: estiloLetra,
                estiloAcorde: estiloAcorde,
              ),
          ],
        );
      },
    );
  }

  List<_UnidadeDaLinha> _criarUnidades(LinhaChordPro linha) {
    final unidades = <_UnidadeDaLinha>[];
    for (final elemento in linha.elementos) {
      switch (elemento) {
        case TextoLinhaChordPro texto:
          if (unidades.isNotEmpty && unidades.last.acorde != null) {
            unidades.last = unidades.last.comTexto(
              '${unidades.last.texto}${texto.conteudoOriginal}',
            );
          } else {
            unidades.add(_UnidadeDaLinha(texto: texto.conteudoOriginal));
          }
        case AcordeLinhaChordPro acorde:
          unidades.add(
            _UnidadeDaLinha(
              acorde: acorde.conteudoOriginal,
              acordeNaoInterpretavel:
                  acorde.resultado is AcordeNaoInterpretavel,
            ),
          );
      }
    }
    return unidades;
  }
}

class _UnidadeDaLinha {
  const _UnidadeDaLinha({
    this.acorde,
    this.texto = '',
    this.acordeNaoInterpretavel = false,
  });

  final String? acorde;
  final String texto;
  final bool acordeNaoInterpretavel;

  _UnidadeDaLinha comTexto(String novoTexto) => _UnidadeDaLinha(
    acorde: acorde,
    texto: novoTexto,
    acordeNaoInterpretavel: acordeNaoInterpretavel,
  );
}

class _UnidadeMusical extends StatelessWidget {
  const _UnidadeMusical({
    required this.unidade,
    required this.estiloLetra,
    required this.estiloAcorde,
  });

  final _UnidadeDaLinha unidade;
  final TextStyle? estiloLetra;
  final TextStyle? estiloAcorde;

  @override
  Widget build(BuildContext context) {
    final estiloDoAcorde = unidade.acordeNaoInterpretavel
        ? estiloAcorde?.copyWith(color: Theme.of(context).colorScheme.error)
        : estiloAcorde;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (unidade.acorde != null)
          Text(
            unidade.acorde!,
            style: estiloDoAcorde,
            softWrap: false,
            maxLines: 1,
          )
        else
          Text('', style: estiloLetra),
        if (unidade.acorde == null || unidade.texto.trim().isNotEmpty)
          Text(unidade.texto, style: estiloLetra),
      ],
    );
  }
}

class _SegmentoLinhaMusical extends StatelessWidget {
  const _SegmentoLinhaMusical({
    super.key,
    required this.unidades,
    required this.estiloLetra,
    required this.estiloAcorde,
  });

  final List<_UnidadeComLargura> unidades;
  final TextStyle? estiloLetra;
  final TextStyle? estiloAcorde;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (var indice = 0; indice < unidades.length; indice += 1) ...[
        if (indice > 0) const SizedBox(width: _CompositorLinhaMusical.espaco),
        SizedBox(
          width: unidades[indice].largura,
          child: _UnidadeMusical(
            unidade: unidades[indice].unidade,
            estiloLetra: estiloLetra,
            estiloAcorde: estiloAcorde,
          ),
        ),
      ],
    ],
  );
}

class _UnidadeComLargura {
  const _UnidadeComLargura({
    required this.unidade,
    required this.larguraDesejada,
    required this.largura,
  });

  final _UnidadeDaLinha unidade;
  final double larguraDesejada;
  final double largura;
}

class _CompositorLinhaMusical {
  const _CompositorLinhaMusical({
    required this.estiloLetra,
    required this.estiloAcorde,
    required this.direcaoTexto,
    required this.textScaler,
  });

  static const espaco = 8.0;
  final TextStyle? estiloLetra;
  final TextStyle? estiloAcorde;
  final TextDirection direcaoTexto;
  final TextScaler textScaler;

  List<List<_UnidadeComLargura>> compor(
    List<_UnidadeDaLinha> unidades,
    double larguraDisponivel,
  ) {
    final medidas = unidades.map((unidade) {
      final larguras = _medir(unidade);
      final desejada = larguras.desejada;
      return _UnidadeComLargura(
        unidade: unidade,
        larguraDesejada: desejada,
        largura: desejada <= larguraDisponivel
            ? desejada
            : larguras.minima <= larguraDisponivel
            ? larguraDisponivel
            // Conteúdo atômico maior que a viewport: mantém o limite físico
            // do segmento; o renderer não fragmenta acorde ou palavra.
            : larguraDisponivel,
      );
    }).toList();
    final segmentos = <List<_UnidadeComLargura>>[];
    var atual = <_UnidadeComLargura>[];
    var larguraAtual = 0.0;

    for (final medida in medidas) {
      final larguraComEspaco = atual.isEmpty
          ? medida.larguraDesejada
          : larguraAtual + espaco + medida.larguraDesejada;
      if (atual.isNotEmpty && larguraComEspaco > larguraDisponivel) {
        if (medida.unidade.texto.isEmpty && atual.length > 1) {
          final ultima = atual.last;
          if (ultima.larguraDesejada + espaco + medida.larguraDesejada <=
              larguraDisponivel) {
            atual.removeLast();
            segmentos.add(atual);
            atual = [ultima, medida];
            larguraAtual =
                ultima.larguraDesejada + espaco + medida.larguraDesejada;
            continue;
          }
        }
        segmentos.add(atual);
        atual = [];
        larguraAtual = 0;
      }
      larguraAtual = atual.isEmpty
          ? medida.larguraDesejada
          : larguraAtual + espaco + medida.larguraDesejada;
      atual.add(medida);
    }
    if (atual.isNotEmpty) {
      segmentos.add(atual);
    }
    return segmentos;
  }

  _LargurasUnidade _medir(_UnidadeDaLinha unidade) {
    final larguraAcorde = unidade.acorde == null
        ? 0.0
        : _medirTexto(unidade.acorde!, estiloAcorde);
    final larguraTexto = _medirTexto(unidade.texto, estiloLetra);
    final larguraMaiorPalavra = unidade.texto
        .split(RegExp(r'\s+'))
        .map((palavra) => _medirTexto(palavra, estiloLetra))
        .fold(0.0, (maior, largura) => maior > largura ? maior : largura);
    return _LargurasUnidade(
      minima: larguraAcorde > larguraMaiorPalavra
          ? larguraAcorde
          : larguraMaiorPalavra,
      desejada: larguraAcorde > larguraTexto ? larguraAcorde : larguraTexto,
    );
  }

  double _medirTexto(String texto, TextStyle? estilo) {
    if (texto.isEmpty) {
      return 0;
    }
    final painter = TextPainter(
      text: TextSpan(text: texto, style: estilo),
      textDirection: direcaoTexto,
      textScaler: textScaler,
    )..layout();
    return painter.width;
  }
}

class _LargurasUnidade {
  const _LargurasUnidade({required this.minima, required this.desejada});

  final double minima;
  final double desejada;
}

class _EstadoErroMusica extends StatelessWidget {
  const _EstadoErroMusica();

  @override
  Widget build(BuildContext context) => const Center(
    child: Padding(
      padding: EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline, size: 48),
          SizedBox(height: 16),
          Text(
            'Não foi possível carregar a música',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 8),
          Text('Tente novamente mais tarde.', textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}
