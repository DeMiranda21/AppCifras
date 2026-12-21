import '../../dominio/entidades/versao_musica.dart';
import '../../dominio/objetos_de_valor/id_versao_musica.dart';
import '../../dominio/repositorios/repositorio_versoes_musicas.dart';
import '../portas/repositorio_sincronizacao.dart';
import '../versoes/politica_edicao_versao.dart';

class AvaliarPoliticaEdicaoVersao {
  const AvaliarPoliticaEdicaoVersao(
    this._repositorio, {
    this.repositorioOrigens,
    this.politica = const PoliticaEdicaoVersao(),
  });
  final RepositorioVersoesMusicas _repositorio;
  final RepositorioOrigensSincronizadas? repositorioOrigens;
  final PoliticaEdicaoVersao politica;

  Future<bool> ehOficial(IdVersaoMusica id) async =>
      await repositorioOrigens?.obterPorVersao(id) != null;

  Future<DecisaoEdicaoVersao> executar(VersaoMusica versao) async {
    final oficial = await ehOficial(versao.id);
    return politica.decidir(
      versao: versao,
      usadaEmLista: await _repositorio.estaUsadaEmLista(versao.id),
      sincronizada: oficial,
    );
  }
}

class RenomearVersaoMusica {
  const RenomearVersaoMusica(this._repositorio, {this.origens});
  final RepositorioOrigensSincronizadas? origens;
  final RepositorioVersoesMusicas _repositorio;
  Future<void> executar(IdVersaoMusica id, String nome) async {
    if (await origens?.obterPorVersao(id) != null) {
      throw StateError('A versão oficial não pode ser renomeada.');
    }
    await _repositorio.renomear(id, nome);
  }
}

class DefinirVersaoPrincipal {
  const DefinirVersaoPrincipal(this._repositorio);
  final RepositorioVersoesMusicas _repositorio;
  Future<void> executar(IdVersaoMusica id) =>
      _repositorio.definirComoPrincipal(id);
}

class ArquivarVersaoMusica {
  const ArquivarVersaoMusica(this._repositorio);
  final RepositorioVersoesMusicas _repositorio;
  Future<void> executar(IdVersaoMusica id) => _repositorio.arquivar(id);
}

class RestaurarVersaoMusica {
  const RestaurarVersaoMusica(this._repositorio);
  final RepositorioVersoesMusicas _repositorio;
  Future<void> executar(IdVersaoMusica id) => _repositorio.restaurar(id);
}

class ExcluirVersaoMusica {
  const ExcluirVersaoMusica(this._repositorio, {this.origens});
  final RepositorioOrigensSincronizadas? origens;
  final RepositorioVersoesMusicas _repositorio;
  Future<void> executar(IdVersaoMusica id) async {
    if (await origens?.obterPorVersao(id) != null) {
      throw StateError('A versão oficial não pode ser excluída.');
    }
    await _repositorio.excluirVersao(id);
  }
}

typedef OrganizacaoVersoes = ({
  RenomearVersaoMusica renomear,
  ArquivarVersaoMusica arquivar,
  RestaurarVersaoMusica restaurar,
  ExcluirVersaoMusica excluir,
});
