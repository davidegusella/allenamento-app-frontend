import 'dart:async';
import 'dart:convert';

import 'package:allenamentofrontend/models/coach.dart';
import 'package:allenamentofrontend/models/utente.dart';
import 'package:allenamentofrontend/pages/coach_page.dart';
import 'package:allenamentofrontend/pages/home_page.dart';
import 'package:allenamentofrontend/providers/workout_store.dart';
import 'package:allenamentofrontend/services/api_service.dart';
import 'package:allenamentofrontend/services/archivio_token.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'dati_di_prova.dart';
import 'server_di_prova.dart';

void main() {
  late List<Map<String, dynamic>> richieste;

  setUp(() {
    richieste = [];
  });

  Future<void> scriviEInvia(WidgetTester tester, String testo) async {
    await tester.enterText(find.byType(TextField), testo);
    await tester.pump();
    await tester.tap(find.byTooltip('Invia domanda'));
  }

  testWidgets('The Coach AI button next to the logo opens the chat with the warning', (tester) async {
    telefonoPiccolo(tester);
    final store = storeDiProva({}, richieste);

    await tester.pumpWidget(appDiProva(store, const HomePage()));
    await tester.tap(find.text('Coach AI'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    expect(find.byType(CoachPage), findsOneWidget);
    expect(find.textContaining('Quando esci da questa pagina la conversazione non viene salvata'), findsOneWidget);
    // Il tasto indietro torna alla voce della barra in basso
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(CoachPage), findsNothing);
  });

  testWidgets('Questions show "Il coach AI sta scrivendo…" and the whole conversation is sent', (tester) async {
    telefonoPiccolo(tester);
    final risposte = [Completer<String>(), Completer<String>()];
    int risposteDate = 0;
    final server = MockClient((richiesta) async {
      richieste.add(jsonDecode(richiesta.body));
      final testo = await risposte[risposteDate].future;
      risposteDate++;
      return jsonUtf8({'risposta': testo});
    });
    final store = WorkoutStore(
      api: ApiService(client: server, baseUrl: 'http://localhost/api'),
      archivio: ArchivioTokenInMemoria(),
    );
    store.impostaPerTest(utente: Utente.fromJson(utenteDiProva()));

    await tester.pumpWidget(appDiProva(store, const CoachPage()));
    await scriviEInvia(tester, 'Come miglioro la panca?');
    await tester.pump();

    expect(find.text('Come miglioro la panca?'), findsOneWidget);
    expect(find.text('Il coach AI sta scrivendo…'), findsOneWidget);
    // Il campo si svuota subito, senza aspettare la risposta
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);

    risposte[0].complete('Aggiungi una serie.');
    await tester.pumpAndSettle();
    expect(find.text('Il coach AI sta scrivendo…'), findsNothing);
    expect(find.text('Aggiungi una serie.'), findsOneWidget);

    await scriviEInvia(tester, 'E per le gambe?');
    risposte[1].complete('Squat due volte a settimana.');
    await tester.pumpAndSettle();
    expect(find.text('Squat due volte a settimana.'), findsOneWidget);
    expect(tester.takeException(), isNull);

    expect(richieste.last['messaggi'], [
      {'ruolo': 'utente', 'testo': 'Come miglioro la panca?'},
      {'ruolo': 'coach', 'testo': 'Aggiungi una serie.'},
      {'ruolo': 'utente', 'testo': 'E per le gambe?'},
    ]);
  });

  testWidgets('If the coach cannot answer, the question goes back into the field', (tester) async {
    telefonoPiccolo(tester);
    final store = storeDiProva({
      'POST /api/coach': http.Response(
        jsonEncode({'message': 'Hai raggiunto il limite di 30 domande al giorno al Coach AI. Riprova domani.'}),
        429,
      ),
    }, richieste);

    await tester.pumpWidget(appDiProva(store, const CoachPage()));
    await scriviEInvia(tester, 'Quante serie faccio?');
    await tester.pumpAndSettle();

    expect(find.textContaining('limite di 30 domande'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'Quante serie faccio?');
    expect(find.text('Il coach AI sta scrivendo…'), findsNothing);
    // La domanda non resta nella chat: c'è di nuovo il testo iniziale
    expect(find.textContaining('Chiedimi un consiglio'), findsOneWidget);
  });

  test('Only the last messages are sent, starting with a question', () async {
    final store = storeDiProva({'POST /api/coach': {'risposta': 'Ok'}}, richieste);
    final conversazione = <MessaggioCoach>[];
    for (int i = 0; i < 11; i++) {
      conversazione.add(MessaggioCoach(MessaggioCoach.utente, 'Domanda $i'));
      if (i < 10) {
        conversazione.add(MessaggioCoach(MessaggioCoach.coach, 'Risposta $i'));
      }
    }

    await store.chiediAlCoach(conversazione);

    final inviati = richieste.single['body']['messaggi'] as List;
    expect(inviati.length, 19);
    expect(inviati.first, {'ruolo': 'utente', 'testo': 'Domanda 1'});
    expect(inviati.last, {'ruolo': 'utente', 'testo': 'Domanda 10'});
  });
}
