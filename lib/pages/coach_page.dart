import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/chat.dart';
import '../models/coach.dart';
import '../providers/workout_store.dart';
import '../theme/app_theme.dart';
import '../widgets/campo_invio.dart';
import '../widgets/chat.dart';
import '../widgets/operazioni.dart';

/// Chat con il Coach AI, aperta dal pulsante accanto al logo. Il coach conosce la scheda e i progressi
/// dell'utente. La conversazione resta solo in questa pagina: uscendo si perde, come dice l'avviso in alto
class CoachPage extends StatefulWidget {
  const CoachPage({super.key});

  @override
  State<CoachPage> createState() => _CoachPageState();
}

class _CoachPageState extends State<CoachPage> {
  /// Dalla più vecchia alla più recente
  final List<MessaggioCoach> _messaggi = [];

  /// true mentre si aspetta la risposta del coach
  bool _inAttesa = false;

  /// Mostro subito la domanda; se il coach non risponde la tolgo e il testo torna nel campo
  Future<bool> _invia(String testo) async {
    final store = context.read<WorkoutStore>();
    setState(() {
      _messaggi.add(MessaggioCoach(MessaggioCoach.utente, testo));
      _inAttesa = true;
    });

    try {
      final risposta = await store.chiediAlCoach(_messaggi);
      if (!mounted) {
        return false;
      }
      setState(() {
        _messaggi.add(MessaggioCoach(MessaggioCoach.coach, risposta));
        _inAttesa = false;
      });
      return true;
    } catch (e) {
      if (!mounted) {
        return false;
      }
      setState(() {
        _messaggi.removeLast();
        _inAttesa = false;
      });
      mostraErrore(context, e);
      return false;
    }
  }

  /// La lista è rovesciata come nelle chat: l'indice 0 è in basso, cioè il messaggio più recente
  /// o, durante l'attesa, la riga "Il coach AI sta scrivendo…"
  Widget _elemento(BuildContext context, int indice) {
    int posizione = indice;
    if (_inAttesa) {
      if (indice == 0) {
        return const CoachStaScrivendo();
      }
      posizione = indice - 1;
    }
    return BollaCoach(messaggio: _messaggi[_messaggi.length - 1 - posizione]);
  }

  @override
  Widget build(BuildContext context) {
    Widget elenco;
    if (_messaggi.isEmpty) {
      elenco = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Chiedimi un consiglio sul tuo allenamento: conosco la tua scheda e i tuoi progressi.',
            style: testoSecondario,
            textAlign: TextAlign.center,
          ),
        ),
      );
    } else {
      int elementi = _messaggi.length;
      if (_inAttesa) {
        elementi++;
      }
      elenco = ListView.builder(
        reverse: true,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        itemCount: elementi,
        itemBuilder: _elemento,
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Coach AI')),
      body: SafeArea(
        child: Column(
          children: [
            const AvvisoCoach(),
            Expanded(child: elenco),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
              child: CampoInvio(
                suggerimento: 'Chiedi un consiglio al coach',
                tooltip: 'Invia domanda',
                lunghezzaMassima: Messaggio.lunghezzaMassima,
                svuotaSubito: true,
                onInvia: _invia,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Riquadro fisso in cima alla chat: la conversazione non viene salvata e i consigli sono generati da AI
class AvvisoCoach extends StatelessWidget {
  const AvvisoCoach({super.key});

  @override
  Widget build(BuildContext context) {
    final colori = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: colori.surfaceContainerHigh, borderRadius: BorderRadius.circular(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 20, color: colori.primary),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Quando esci da questa pagina la conversazione non viene salvata. '
              'I consigli sono generati da un\'AI e non sostituiscono un professionista.',
              style: TextStyle(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
