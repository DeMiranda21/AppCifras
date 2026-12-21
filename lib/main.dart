import 'dart:async';

import 'package:flutter/material.dart';

import 'apresentacao/biblioteca/tela_biblioteca.dart';
import 'composicao/composicao_appcifras.dart';
import 'infraestrutura/plataforma/obter_informacoes_app_plataforma.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    final composicao = await ComposicaoAppCifras.inicializar();
    runApp(MyApp(composicao: composicao));
  } catch (erro) {
    runApp(AppInicializacaoFalhou(erro: erro));
  }
}

class MyApp extends StatefulWidget {
  const MyApp({super.key, required this.composicao});

  final ComposicaoAppCifras composicao;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  var _encerrada = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.detached) {
      unawaited(_encerrar());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_encerrar());
    super.dispose();
  }

  Future<void> _encerrar() async {
    if (_encerrada) {
      return;
    }
    _encerrada = true;
    await widget.composicao.encerrar();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'AppCifras',
    theme: ThemeData(colorScheme: .fromSeed(seedColor: Colors.deepPurple)),
    home: TelaBiblioteca(
      listarMusicas: widget.composicao.listarMusicas,
      listarItensBiblioteca: widget.composicao.listarItensBiblioteca,
      prepararEntradaMusica: widget.composicao.prepararEntradaMusica,
      salvarRascunhoChordPro: widget.composicao.salvarRascunhoChordPro,
      obterMusicaPorId: widget.composicao.obterMusicaPorId,
      atualizarMusica: widget.composicao.atualizarMusica,
      editarVersaoMusica: widget.composicao.editarVersaoMusica,
      definirVersaoPrincipal: widget.composicao.definirVersaoPrincipal,
      organizacaoVersoes: (
        renomear: widget.composicao.renomearVersaoMusica,
        arquivar: widget.composicao.arquivarVersaoMusica,
        restaurar: widget.composicao.restaurarVersaoMusica,
        excluir: widget.composicao.excluirVersaoMusica,
      ),
      excluirMusica: widget.composicao.excluirMusica,
      obterUltimoTomExecucao: widget.composicao.obterUltimoTomExecucao,
      salvarUltimoTomExecucao: widget.composicao.salvarUltimoTomExecucao,
      removerUltimoTomExecucao: widget.composicao.removerUltimoTomExecucao,
      obterVersaoMusicaPorId: widget.composicao.obterVersaoMusicaPorId,
      listarVersoesMusica: widget.composicao.listarVersoesMusica,
      criarVersaoMusica: widget.composicao.criarVersaoMusica,
      obterClassificacaoMusica: widget.composicao.obterClassificacaoMusica,
      listarClassificacoesMusicas:
          widget.composicao.listarClassificacoesMusicas,
      salvarClassificacaoMusica: widget.composicao.salvarClassificacaoMusica,
      listarListasCulto: widget.composicao.listarListasCulto,
      criarListaCulto: widget.composicao.criarListaCulto,
      atualizarContextoListaCulto:
          widget.composicao.atualizarContextoListaCulto,
      excluirListaCulto: widget.composicao.excluirListaCulto,
      carregarDetalheListaCulto: widget.composicao.carregarDetalheListaCulto,
      consultaHistoricoSeletorLista:
          widget.composicao.consultaHistoricoSeletorLista,
      consultaHistoricoCultos: widget.composicao.consultaHistoricoCultos,
      adicionarMusicasAListaCulto:
          widget.composicao.adicionarMusicasAListaCulto,
      removerItemListaCulto: widget.composicao.removerItemListaCulto,
      trocarVersaoItemListaCulto: widget.composicao.trocarVersaoItemListaCulto,
      reordenarItensListaCulto: widget.composicao.reordenarItensListaCulto,
      atualizarTomItemListaCulto: widget.composicao.atualizarTomItemListaCulto,
      criarMinistrante: widget.composicao.criarMinistrante,
      listarMinistrantes: widget.composicao.listarMinistrantes,
      renomearMinistrante: widget.composicao.renomearMinistrante,
      arquivarMinistrante: widget.composicao.arquivarMinistrante,
      restaurarMinistrante: widget.composicao.restaurarMinistrante,
      atualizarBibliotecaOficial:
          widget.composicao.atualizarBibliotecaOficial.executar,
      obterEstadoBibliotecaOficial: widget
          .composicao
          .repositorioEstadoBibliotecaOficial
          .obterEstadoBibliotecaOficial,
      obterInformacoesApp: const ObterInformacoesAppPlataforma(),
    ),
  );
}

class AppInicializacaoFalhou extends StatelessWidget {
  const AppInicializacaoFalhou({super.key, required this.erro});

  final Object erro;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'AppCifras',
    home: Scaffold(
      body: Center(child: Text('Falha ao inicializar o AppCifras: $erro')),
    ),
  );
}
