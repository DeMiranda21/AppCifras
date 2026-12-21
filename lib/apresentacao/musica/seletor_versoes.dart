import 'package:flutter/material.dart';

import '../../aplicacao/casos_de_uso/versoes_musicas.dart';
import '../../dominio/objetos_de_valor/id_versao_musica.dart';

enum AcaoVersao {
  abrir('Abrir'),
  criar('Criar versão a partir desta'),
  principal('Definir como principal'),
  renomear('Renomear', 'Versão renomeada.'),
  arquivar('Arquivar', 'Versão arquivada.'),
  restaurar('Restaurar', 'Versão restaurada.'),
  excluir('Excluir versão', 'Versão excluída.');

  const AcaoVersao(this.rotulo, [this.sucesso = '']);
  final String rotulo;
  final String sucesso;
}

typedef EscolhaVersao = ({AcaoVersao acao, OpcaoVersao versao});

class SeletorVersoes extends StatelessWidget {
  const SeletorVersoes({
    super.key,
    required this.versoes,
    required this.atual,
    required this.podeCriar,
    required this.podeOrganizar,
    required this.podeDefinirPrincipal,
  });

  final List<OpcaoVersao> versoes;
  final IdVersaoMusica atual;
  final bool podeCriar;
  final bool podeOrganizar;
  final bool podeDefinirPrincipal;

  @override
  Widget build(BuildContext context) {
    final arquivadas = versoes.where((v) => v.arquivada);
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          for (final v in versoes)
            if (!v.arquivada) _item(context, v),
          if (podeCriar)
            ListTile(
              key: const ValueKey('criar-versao-musica'),
              leading: const Icon(Icons.add),
              title: Text(AcaoVersao.criar.rotulo),
              onTap: () => Navigator.pop(context, (
                acao: AcaoVersao.criar,
                versao: versoes.singleWhere((v) => v.id == atual),
              )),
            ),
          if (podeOrganizar && arquivadas.isNotEmpty)
            ExpansionTile(
              title: const Text('Versões arquivadas'),
              leading: const Icon(Icons.archive_outlined),
              children: [for (final v in arquivadas) _item(context, v)],
            ),
        ],
      ),
    );
  }

  Widget _item(BuildContext context, OpcaoVersao v) {
    final acoes = [
      if (podeDefinirPrincipal && !v.principal && !v.arquivada)
        AcaoVersao.principal,
      if (podeOrganizar) ...[
        if (!v.oficial) AcaoVersao.renomear,
        if (!v.principal)
          v.arquivada ? AcaoVersao.restaurar : AcaoVersao.arquivar,
        if (!v.oficial && !v.principal && !v.usadaEmLista) AcaoVersao.excluir,
      ],
    ];
    void escolher(AcaoVersao acao) =>
        Navigator.pop(context, (acao: acao, versao: v));
    return ListTile(
      key: ValueKey(
        '${v.arquivada ? "arquivada" : "selecionar"}-versao-${v.id.valor}',
      ),
      title: Text(v.nome),
      subtitle: Text(
        [
          v.oficial ? 'Biblioteca Oficial' : 'Pessoal',
          if (v.principal) 'Principal',
          if (v.usadaEmLista) 'Em Lista',
        ].join(' · '),
      ),
      leading: v.id == atual ? const Icon(Icons.check) : null,
      selected: v.id == atual,
      onTap: v.arquivada ? null : () => escolher(AcaoVersao.abrir),
      trailing: acoes.isEmpty
          ? null
          : PopupMenuButton<AcaoVersao>(
              key: ValueKey('acoes-versao-${v.id.valor}'),
              tooltip: 'Opções de ${v.nome}',
              onSelected: escolher,
              itemBuilder: (_) => [
                for (final acao in acoes)
                  PopupMenuItem(value: acao, child: Text(acao.rotulo)),
              ],
            ),
    );
  }
}

Future<String?> pedirNomeVersao(BuildContext context, String inicial) {
  var nome = inicial;
  return showDialog<String>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, atualizar) => AlertDialog(
        title: const Text('Renomear versão'),
        content: TextFormField(
          initialValue: inicial,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Nome da versão'),
          onChanged: (valor) => atualizar(() => nome = valor.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: nome.isEmpty || nome == inicial
                ? null
                : () => Navigator.pop(context, nome),
            child: const Text('Salvar'),
          ),
        ],
      ),
    ),
  );
}

Future<bool> confirmarExclusaoVersao(BuildContext context, String nome) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir versão?'),
        content: Text(
          'A versão “$nome” será excluída definitivamente. As outras versões serão mantidas.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    ) ??
    false;
