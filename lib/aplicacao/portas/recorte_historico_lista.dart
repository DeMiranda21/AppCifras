import '../../dominio/entidades/lista_culto.dart';
import '../../dominio/objetos_de_valor/data_culto.dart';
import '../../dominio/objetos_de_valor/id_lista_culto.dart';

typedef RecorteHistoricoLista = ({IdListaCulto excluirLista, DataCulto ate});

RecorteHistoricoLista recorteHistoricoLista(ListaCulto lista, DateTime agora) {
  final local = agora.toLocal();
  return (
    excluirLista: lista.id,
    ate:
        lista.data ??
        DataCulto(ano: local.year, mes: local.month, dia: local.day),
  );
}
