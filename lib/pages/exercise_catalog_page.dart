import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/workout.dart';
import '../providers/workout_store.dart';
import '../theme/app_theme.dart';
import '../utils/formato.dart';
import '../widgets/operazioni.dart';
import '../widgets/pannelli.dart';
import 'progressione_esercizio_page.dart';

/// Scheda "Esercizi" di "Le mie": in sola lettura gli esercizi delle giornate di tutte le schede,
/// senza ripetizioni e in ordine alfabetico. Si gestiscono dalle giornate;
/// toccandone uno si apre il grafico della progressione del suo carico
class ExerciseCatalogPage extends StatelessWidget {
  const ExerciseCatalogPage({super.key});

  /// Due esercizi sono lo stesso se hanno uguali nome (senza distinguere maiuscole e minuscole),
  /// modalità di carico, numero di serie e ripetizioni; per esempio "panca|PER_SIDE|3|8|10"
  String _chiave(Exercise exercise) {
    final nome = exercise.name.trim().toLowerCase();
    return '$nome|${exercise.weightMode}|${exercise.sets.length}|${exercise.repsMin}|${exercise.repsMax}';
  }

  /// Raggruppo gli esercizi uguali: ogni gruppo è una riga del catalogo e contiene tutte le copie
  /// dell'esercizio nelle giornate, perché ognuna ha il proprio storico
  List<List<Exercise>> _gruppi(List<Plan> plans) {
    final perChiave = <String, List<Exercise>>{};
    for (final plan in plans) {
      for (final day in plan.days) {
        for (final exercise in day.exercises) {
          perChiave.putIfAbsent(_chiave(exercise), () => []).add(exercise);
        }
      }
    }
    final gruppi = perChiave.values.toList();
    gruppi.sort((primo, secondo) => primo.first.name.toLowerCase().compareTo(secondo.first.name.toLowerCase()));
    return gruppi;
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<WorkoutStore>();
    final gruppi = _gruppi(store.plans);
    return ListView(
      padding: marginePagina,
      children: [
        if (gruppi.isEmpty)
          const EmptyState('Nessun esercizio', 'Gli esercizi aggiunti alle giornate delle schede compaiono qui.'),
        for (final gruppo in gruppi)
          Panel(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(gruppo.first.name),
              subtitle: Text('${gruppo.first.prescription} · ${etichettaCarico(gruppo.first.weightMode)}'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => apriPagina(context, ProgressioneEsercizioPage(esercizi: gruppo)),
            ),
          ),
      ],
    );
  }
}
