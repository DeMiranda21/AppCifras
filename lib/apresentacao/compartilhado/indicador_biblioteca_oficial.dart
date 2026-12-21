import 'package:flutter/material.dart';

class IndicadorBibliotecaOficial extends StatelessWidget {
  const IndicadorBibliotecaOficial({super.key});

  @override
  Widget build(BuildContext context) => Tooltip(
    message: 'Biblioteca Oficial',
    child: Icon(
      Icons.verified_outlined,
      size: 20,
      color: Theme.of(context).colorScheme.primary,
    ),
  );
}
