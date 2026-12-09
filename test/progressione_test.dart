import 'package:allenamentofrontend/models/workout.dart';
import 'package:allenamentofrontend/pages/exercise_catalog_page.dart';
import 'package:allenamentofrontend/pages/progressione_esercizio_page.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'dati_di_prova.dart';
import 'server_di_prova.dart';

/// Sessione dello storico come la invia il backend: [serie] sono coppie [ripetizioni, kg]
Map<String, dynamic> sessione(String data, List<List<num>> serie) {
  return {
    'date': data,
    'sets': [
      for (final valori in serie) {'reps': valori[0], 'weight': valori[1]}
    ],
  };
}

/// La progressione di un esercizio del catalogo unisce gli storici delle sue copie nelle giornate
void main() {
  final pancaGiorno1 = Exercise.fromJson(esercizioDiProva(7, 'Panca', weightMode: 'PER_SIDE'));
  final pancaGiorno2 = Exercise.fromJson(esercizioDiProva(8, 'Panca', weightMode: 'PER_SIDE'));

  test('Merging histories keeps one session per day, the heaviest, newest first', () {
    final primo = Sessione.listaDaJson([
      sessione('2026-11-25', [
        [8, 22.5]
      ]),
      sessione('2026-11-18', [
        [8, 20]
      ]),
    ]);
    final secondo = Sessione.listaDaJson([
      sessione('2026-11-25', [
        [6, 25]
      ]),
      sessione('2026-11-20', [
        [8, 21]
      ]),
    ]);

    final unite = Sessione.unisci([primo, secondo]);

    expect([for (final giorno in unite) giorno.data], ['25/11/2026', '20/11/2026', '18/11/2026']);
    expect([for (final giorno in unite) giorno.kgMassimo], [25, 21, 20]);
  });

  testWidgets('The progression asks the history of every copy and shows chart and summary', (tester) async {
    telefonoPiccolo(tester);
    final richieste = <Map<String, dynamic>>[];
    final store = storeDiProva({
      'GET /api/exercises/7/history': [
        sessione('2026-11-25', [
          [8, 22.5]
        ]),
        sessione('2026-11-04', [
          [8, 20]
        ]),
      ],
      'GET /api/exercises/8/history': [
        sessione('2026-11-18', [
          [6, 27.5]
        ]),
      ],
    }, richieste);

    await tester.pumpWidget(appDiProva(store, ProgressioneEsercizioPage(esercizi: [pancaGiorno1, pancaGiorno2])));
    await tester.pumpAndSettle();

    expect(chiavi(richieste), unorderedEquals(['GET /api/exercises/7/history', 'GET /api/exercises/8/history']));
    expect(find.text('Progressione · Panca'), findsOneWidget);
    expect(find.byType(LineChart), findsOneWidget);
    // Ogni casella del riepilogo ha etichetta, data e valore
    expect(find.text('Primo carico'), findsOneWidget);
    expect(find.text('Ultimo carico'), findsOneWidget);
    expect(find.text('Migliore'), findsOneWidget);
    expect(find.text('18/11/2026'), findsOneWidget);
    expect(find.text('20 kg per lato'), findsOneWidget);
    expect(find.text('22,5 kg per lato'), findsOneWidget);
    expect(find.text('27,5 kg per lato'), findsOneWidget);
    expect(find.descendant(of: find.byType(PillolaDifferenza), matching: find.text('+2,5 kg')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('With one day there is the summary but no chart', (tester) async {
    final store = storeDiProva({
      'GET /api/exercises/7/history': [
        sessione('2026-11-25', [
          [8, 22.5]
        ]),
      ],
    }, []);

    await tester.pumpWidget(appDiProva(store, ProgressioneEsercizioPage(esercizi: [pancaGiorno1])));
    await tester.pumpAndSettle();

    expect(find.byType(LineChart), findsNothing);
    expect(find.text('Riepilogo'), findsOneWidget);
    expect(find.text('0 kg'), findsOneWidget);
  });

  testWidgets('Without saved loads the progression explains how to get them', (tester) async {
    final store = storeDiProva({'GET /api/exercises/7/history': []}, []);

    await tester.pumpWidget(appDiProva(store, ProgressioneEsercizioPage(esercizi: [pancaGiorno1])));
    await tester.pumpAndSettle();

    expect(find.text('Nessun carico salvato'), findsOneWidget);
    expect(find.byType(LineChart), findsNothing);
  });

  testWidgets('Tapping an exercise of the catalog opens the progression of all its copies', (tester) async {
    final richieste = <Map<String, dynamic>>[];
    final store = storeDiProva({
      'GET /api/exercises/1/history': [],
      'GET /api/exercises/3/history': [],
    }, richieste);
    store.impostaPerTest(
        plans: Plan.listaDaJson([
      schedaDiProva(1, 'Forza', [
        [esercizioDiProva(1, 'Squat'), esercizioDiProva(2, 'Panca')],
        [esercizioDiProva(3, 'squat')],
      ]),
    ]));

    await tester.pumpWidget(appDiProva(store, const Scaffold(body: ExerciseCatalogPage())));
    await tester.tap(find.text('Squat'));
    await tester.pumpAndSettle();

    expect(find.byType(ProgressioneEsercizioPage), findsOneWidget);
    expect(chiavi(richieste), unorderedEquals(['GET /api/exercises/1/history', 'GET /api/exercises/3/history']));
  });
}
