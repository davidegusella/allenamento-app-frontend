import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/workout.dart';
import '../providers/workout_store.dart';
import '../theme/app_theme.dart';
import '../utils/formato.dart';
import '../widgets/elenco_aggiornabile.dart';
import '../widgets/pannelli.dart';
import 'storico_esercizio_page.dart';

/// Progressione di un esercizio del catalogo: solo il carico, giorno per giorno.
/// [esercizi] sono tutte le copie dello stesso esercizio nelle giornate: i loro storici si uniscono
/// e per ogni giorno conta il carico più alto
class ProgressioneEsercizioPage extends StatefulWidget {
  /// Hanno tutti nome, modalità di carico, serie e ripetizioni uguali
  final List<Exercise> esercizi;

  const ProgressioneEsercizioPage({super.key, required this.esercizi});

  @override
  State<ProgressioneEsercizioPage> createState() => _ProgressioneEsercizioPageState();
}

class _ProgressioneEsercizioPageState extends State<ProgressioneEsercizioPage> {
  /// Dalla più recente; null finché non sono caricate
  List<Sessione>? _sessioni;

  Future<void> _carica() async {
    final caricate = await context.read<WorkoutStore>().caricaProgressione(widget.esercizi);
    if (mounted) {
      setState(() => _sessioni = caricate);
    }
  }

  @override
  Widget build(BuildContext context) {
    final exercise = widget.esercizi.first;
    final elenco = _sessioni;
    return Scaffold(
      appBar: AppBar(title: Text('Progressione · ${exercise.name}')),
      body: ElencoAggiornabile(
        carica: _carica,
        costruisci: (caricamento) => [
          if (elenco == null)
            const LinearProgressIndicator()
          else if (elenco.isEmpty)
            const EmptyState('Nessun carico salvato',
                'Salva i valori dell\'esercizio durante l\'allenamento: ogni giorno in cui salvi diventa un punto del grafico.')
          else ...[
            // Con un solo giorno una linea non mostrerebbe nessun andamento
            if (elenco.length >= 2) Panel(child: GraficoProgressi(sessioni: elenco)),
            RiepilogoProgressione(sessioni: elenco, weightMode: exercise.weightMode),
          ],
        ],
      ),
    );
  }
}

/// Il primo carico, l'ultimo, il migliore e di quanto è cambiato dall'inizio,
/// in una griglia 2 × 2 con le linee divisorie solo all'interno, come nel mockup
class RiepilogoProgressione extends StatelessWidget {
  /// Dalla più recente, almeno una
  final List<Sessione> sessioni;
  final String weightMode;

  const RiepilogoProgressione({super.key, required this.sessioni, required this.weightMode});

  /// Per esempio "22,5 kg per lato"
  String _carico(num kg) {
    return '${formattaNumero(kg)} ${etichettaCarico(weightMode)}';
  }

  /// Per esempio "+5 kg", "-2,5 kg" o "0 kg". Arrotondo ai centesimi come il backend,
  /// così una sottrazione tra decimali non mostra cifre in più
  String _differenza(num primo, num ultimo) {
    final differenza = ((ultimo - primo) * 100).round() / 100;
    String segno = '';
    if (differenza > 0) {
      segno = '+';
    }
    return '$segno${formattaNumero(differenza)} kg';
  }

  @override
  Widget build(BuildContext context) {
    final primo = sessioni.last;
    final ultimo = sessioni.first;
    Sessione migliore = ultimo;
    for (final sessione in sessioni) {
      if (sessione.kgMassimo > migliore.kgMassimo) {
        migliore = sessione;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        // Come i titoli dei pannelli del resto dell'app, per esempio quello del grafico
        Text('Riepilogo', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        Table(
          border: const TableBorder.symmetric(inside: BorderSide(color: Colors.white12)),
          children: [
            TableRow(children: [
              CellaRiepilogo(
                  etichetta: 'Primo carico', data: primo.data, child: ValoreRiepilogo(_carico(primo.kgMassimo))),
              CellaRiepilogo(
                  etichetta: 'Ultimo carico', data: ultimo.data, child: ValoreRiepilogo(_carico(ultimo.kgMassimo))),
            ]),
            TableRow(children: [
              CellaRiepilogo(
                  etichetta: 'Migliore', data: migliore.data, child: ValoreRiepilogo(_carico(migliore.kgMassimo))),
              CellaRiepilogo(
                  etichetta: 'Dall\'inizio', child: PillolaDifferenza(_differenza(primo.kgMassimo, ultimo.kgMassimo))),
            ]),
          ],
        ),
      ],
    );
  }
}

/// Una casella del riepilogo: l'etichetta grigia, la data se c'è e sotto il valore
class CellaRiepilogo extends StatelessWidget {
  final String etichetta;

  /// Il giorno a cui si riferisce il valore; null per "Dall'inizio"
  final String? data;
  final Widget child;

  const CellaRiepilogo({super.key, required this.etichetta, this.data, required this.child});

  @override
  Widget build(BuildContext context) {
    final giorno = data;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(etichetta, style: testoSecondario),
          if (giorno != null) Text(giorno, style: testoSecondario),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }
}

/// Il carico di una casella: la stessa grandezza dei titoli dell'app, in grassetto
class ValoreRiepilogo extends StatelessWidget {
  final String testo;

  const ValoreRiepilogo(this.testo, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text(testo, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600));
  }
}

/// La differenza dall'inizio, in lilla dentro una pillola
class PillolaDifferenza extends StatelessWidget {
  final String testo;

  const PillolaDifferenza(this.testo, {super.key});

  @override
  Widget build(BuildContext context) {
    final lilla = Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: lilla.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        testo,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600, color: lilla),
      ),
    );
  }
}
