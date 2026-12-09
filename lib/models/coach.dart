import 'workout.dart';

/// Messaggio della conversazione con il Coach AI (MessaggioCoachDto nel backend).
/// La conversazione resta solo nella pagina: il server non la salva
class MessaggioCoach {
  static const utente = 'utente';
  static const coach = 'coach';

  /// Come CoachRequestDto.MESSAGGI_MASSIMI nel backend: i messaggi più vecchi non vengono inviati
  static const messaggiMassimi = 20;

  /// [utente] per le domande, [coach] per le risposte
  final String ruolo;
  final String testo;

  const MessaggioCoach(this.ruolo, this.testo);

  bool get dellUtente {
    return ruolo == utente;
  }

  Json toJson() {
    return {'ruolo': ruolo, 'testo': testo};
  }
}
