// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String homeGreeting(String timeOfDay) {
    return '$timeOfDay, Sanny';
  }

  @override
  String get homeTimeOfDayMorning => 'Buongiorno';

  @override
  String get homeTimeOfDayAfternoon => 'Buon pomeriggio';

  @override
  String get homeTimeOfDayEvening => 'Buonasera';

  @override
  String get homeSubtitle => 'Sembra un ottimo momento per allenarsi';

  @override
  String reps(int count) {
    return '$count rip.';
  }

  @override
  String get trainingHistoryTitle => 'Cronologia allenamenti';

  @override
  String get noLogsFound => 'Nessun registro negli ultimi 30 giorni.';

  @override
  String setsCount(int count) {
    return '$count serie';
  }

  @override
  String get dateLabel => 'Data';

  @override
  String get addSetButton => '+ Serie';

  @override
  String addSetTo(String exercise) {
    return 'Aggiungi serie a $exercise';
  }

  @override
  String setAddedTo(int n, String exercise) {
    return 'Serie $n aggiunta a $exercise';
  }

  @override
  String removeSetN(int n) {
    return 'Rimuovi serie $n';
  }

  @override
  String setRemovedFrom(int n, String exercise) {
    return 'Serie $n rimossa da $exercise';
  }

  @override
  String get undoAction => 'Annulla';

  @override
  String get kgUnit => 'kg';

  @override
  String get repsUnit => 'rip.';

  @override
  String get save => 'Salva';

  @override
  String get cancel => 'Annulla';

  @override
  String get myGoalsTitle => 'I miei obiettivi';

  @override
  String get noGoalsSetYet => 'Nessun obiettivo';

  @override
  String goalSubtitle(double kgs, int reps) {
    final intl.NumberFormat kgsNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kgsString = kgsNumberFormat.format(kgs);

    return '$kgsString kg × $reps rip.';
  }

  @override
  String goalSubtitleFreeWeight(int reps) {
    return 'Peso libero × $reps rip.';
  }

  @override
  String get addGoalTitle => 'Aggiungi obiettivo';

  @override
  String get editGoalTitle => 'Modifica obiettivo';

  @override
  String get confirmDeleteGoalTitle => 'Eliminare l\'obiettivo?';

  @override
  String get confirmDeleteGoalMessage =>
      'Questo obiettivo verrà rimosso. L\'operazione non può essere annullata.';

  @override
  String get exerciseLabel => 'Esercizio';

  @override
  String get targetRepsLabel => 'Ripetizioni obiettivo';

  @override
  String get targetKgsLabel => 'Peso obiettivo (kg)';

  @override
  String get loading => 'Caricamento...';

  @override
  String get updateTrainingTitle => 'Modifica allenamento';

  @override
  String get noTrainingsAvailable =>
      'Aggiungine uno per registrare le tue serie.';

  @override
  String get addTraining => 'Aggiungi allenamento';

  @override
  String get exerciseNameLabel => 'Nome esercizio';

  @override
  String get titleLabel => 'Titolo';

  @override
  String get descriptionLabel => 'Descrizione';

  @override
  String get addExercise => 'Aggiungi esercizio';

  @override
  String get chooseTrainingHint => 'Scegli un allenamento';

  @override
  String setLabel(int count) {
    return 'serie $count';
  }

  @override
  String get kgsLabel => 'Peso (kg)';

  @override
  String get repsLabel => 'Rip.';

  @override
  String errorPrefix(String message) {
    return 'Errore: $message';
  }

  @override
  String get deletedBackupFailed =>
      'Allenamento eliminato, ma il backup non è riuscito.';

  @override
  String get deleteTrainingTitle => 'Eliminare l\'allenamento?';

  @override
  String deleteTrainingMessage(String title) {
    return '\"$title\" e la sua cronologia degli allenamenti verranno eliminati in modo permanente. Operazione irreversibile.';
  }

  @override
  String get exerciseSavedBackupFailed =>
      'Esercizio salvato, ma il backup non è riuscito.';

  @override
  String get homeTooltip => 'Home';

  @override
  String get trainingTooltip => 'Allenamento';

  @override
  String get logTooltip => 'Registro';

  @override
  String get startLogTooltip => 'Avvia registro';

  @override
  String get goalsTooltip => 'Obiettivi';

  @override
  String get pleaseChooseTraining => 'Scegli prima un allenamento';

  @override
  String get goalTypeLabel => 'Tipo di obiettivo';

  @override
  String get goalTypeReps => 'Ripetizioni';

  @override
  String get goalTypeWeight => 'Peso';

  @override
  String get setsLabel => 'Serie';

  @override
  String get reorderExerciseTooltip => 'Riordina esercizio';

  @override
  String get deleteExerciseTitle => 'Eliminare l\'esercizio?';

  @override
  String get deleteExerciseMessage =>
      'Questo esercizio verrà rimosso dall\'allenamento.';

  @override
  String get calendarTooltip => 'Calendario';

  @override
  String get calendarTitle => 'Calendario delle prestazioni';

  @override
  String get previousMonthTooltip => 'Mese precedente';

  @override
  String get nextMonthTooltip => 'Mese successivo';

  @override
  String monthlyWorkouts(int count) {
    return 'Allenamenti questo mese: $count';
  }

  @override
  String get volumeChartTitle => 'Volume giornaliero';

  @override
  String totalVolume(double volume) {
    final intl.NumberFormat volumeNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String volumeString = volumeNumberFormat.format(volume);

    return 'Volume totale: $volumeString kg';
  }

  @override
  String dailyVolume(double volume) {
    final intl.NumberFormat volumeNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String volumeString = volumeNumberFormat.format(volume);

    return 'Volume del giorno selezionato: $volumeString kg';
  }

  @override
  String get dailyDetails => 'Dettagli giornalieri';

  @override
  String get exerciseProgressDetails => 'Dettagli della progressione';

  @override
  String get selectExercise => 'Scegli un esercizio';

  @override
  String startingWeight(double weight) {
    final intl.NumberFormat weightNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String weightString = weightNumberFormat.format(weight);

    return 'Peso iniziale: $weightString kg';
  }

  @override
  String latestWeight(double weight) {
    final intl.NumberFormat weightNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String weightString = weightNumberFormat.format(weight);

    return 'Ultimo peso: $weightString kg';
  }

  @override
  String weightChange(double change, double percent) {
    final intl.NumberFormat changeNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String changeString = changeNumberFormat.format(change);
    final intl.NumberFormat percentNumberFormat =
        intl.NumberFormat.decimalPatternDigits(
          locale: localeName,
          decimalDigits: 1,
        );
    final String percentString = percentNumberFormat.format(percent);

    return 'Variazione: $changeString kg ($percentString%)';
  }

  @override
  String get noExerciseHistory =>
      'Nessuna prestazione salvata per questo esercizio.';

  @override
  String get noExerciseSessionsThisMonth =>
      'Nessuna sessione per questo esercizio questo mese.';

  @override
  String get noWorkoutsThisMonth => 'Nessun allenamento questo mese.';

  @override
  String get noWorkoutsOnDay => 'Nessun allenamento in questo giorno.';

  @override
  String get unknownTraining => 'Allenamento';

  @override
  String goalProgress(double current, double target) {
    final intl.NumberFormat currentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String currentString = currentNumberFormat.format(current);
    final intl.NumberFormat targetNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String targetString = targetNumberFormat.format(target);

    return '$currentString di $targetString kg';
  }

  @override
  String goalProgressReps(int current, int target) {
    return '$current di $target rip.';
  }

  @override
  String weightValue(double weight) {
    final intl.NumberFormat weightNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String weightString = weightNumberFormat.format(weight);

    return '$weightString kg';
  }

  @override
  String get noLogsTitle => 'Nessun registro';

  @override
  String get newLogTooltip => 'Nuovo registro';

  @override
  String get setColumn => 'Serie';

  @override
  String get noGoalsHint =>
      'Imposta un peso o delle ripetizioni per un esercizio.';

  @override
  String get noTrainingsTitle => 'Nessun allenamento';

  @override
  String exercisesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count esercizi',
      one: '$count esercizio',
    );
    return '$_temp0';
  }

  @override
  String workoutsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count allenamenti',
      one: '$count allenamento',
    );
    return '$_temp0';
  }

  @override
  String exerciseNumber(int count) {
    return 'Esercizio $count';
  }

  @override
  String get newExerciseTitle => 'Nuovo esercizio';

  @override
  String get create => 'Crea';

  @override
  String get noExercisesFound => 'Nessun esercizio trovato';

  @override
  String get noTrainingsFound => 'Nessun allenamento trovato';

  @override
  String get unknownExercise => 'Esercizio sconosciuto';

  @override
  String get invalidNumber => 'Inserisci un numero valido';

  @override
  String get titleRequired => 'Inserisci un titolo';

  @override
  String get increaseTooltip => 'Aumenta';

  @override
  String get decreaseTooltip => 'Diminuisci';

  @override
  String get edit => 'Modifica';

  @override
  String get delete => 'Elimina';

  @override
  String logSavedBackupFailed(String message) {
    return 'Registro salvato, ma il backup non è riuscito: $message';
  }

  @override
  String get deleteGoal => 'Elimina obiettivo';

  @override
  String get goalWeightError =>
      'Inserisci un peso di almeno 0 kg. Usa 0 kg per il peso libero.';

  @override
  String get goalRepsError => 'Inserisci le ripetizioni come numero intero.';

  @override
  String get goalProgressLabel => 'Avanzamento';

  @override
  String goalTargetLine(String target) {
    return 'Obiettivo: $target';
  }

  @override
  String goalLastLogged(String value, String date) {
    return 'Ultimo allenamento registrato: $value il $date';
  }

  @override
  String goalLastLoggedNoDate(String value) {
    return 'Ultimo allenamento registrato: $value';
  }

  @override
  String get goalNotLoggedYet => 'Non ancora registrato';

  @override
  String get goalNotLoggedHint =>
      'Registra questo esercizio per vedere qui i tuoi progressi.';

  @override
  String goalDeltaWeightUp(double kgs) {
    final intl.NumberFormat kgsNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kgsString = kgsNumberFormat.format(kgs);

    return '+$kgsString kg rispetto all\'ultima volta';
  }

  @override
  String goalDeltaWeightDown(double kgs) {
    final intl.NumberFormat kgsNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kgsString = kgsNumberFormat.format(kgs);

    return '−$kgsString kg rispetto all\'ultima volta';
  }

  @override
  String get goalDeltaWeightSame => 'Stesso peso dell\'ultima volta';

  @override
  String goalDeltaRepsUp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count rip. rispetto all\'ultima volta',
      one: '+$count rip. rispetto all\'ultima volta',
    );
    return '$_temp0';
  }

  @override
  String goalDeltaRepsDown(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '−$count rip. rispetto all\'ultima volta',
      one: '−$count rip. rispetto all\'ultima volta',
    );
    return '$_temp0';
  }

  @override
  String get goalDeltaRepsSame => 'Stesse ripetizioni dell\'ultima volta';

  @override
  String get profileTitle => 'Profilo';

  @override
  String get profileGoalsLabel => 'Obiettivi';

  @override
  String get settingsTitle => 'Impostazioni';

  @override
  String get languageLabel => 'Lingua';

  @override
  String get exportData => 'Esporta dati';

  @override
  String get exportDataHint => 'Salva una copia del tuo database';

  @override
  String get exportSaved => 'Esportazione del database salvata';

  @override
  String get exportFailed => 'Esportazione non riuscita. Riprova.';

  @override
  String get homeUpNext => 'Prossimo';

  @override
  String homeLastDone(String date) {
    return 'ultima volta il $date';
  }

  @override
  String get homeNotDoneYet => 'mai fatto';

  @override
  String homeExercisePreview(String names, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'altri $count',
      one: 'un altro',
    );
    return '$names e $_temp0';
  }

  @override
  String get homeChooseAnotherTraining => 'Scegli un altro allenamento';

  @override
  String get homeSinceLastTime => 'Dall\'ultima volta';

  @override
  String homeVolumeLabel(String training, String date) {
    return 'Volume · $training, $date';
  }

  @override
  String homeHeaviestSetLabel(String exercise) {
    return 'Serie più pesante · $exercise';
  }

  @override
  String homeDeltaVsLastTime(String delta) {
    return '$delta kg rispetto all\'ultima volta';
  }

  @override
  String get homeDeltaSameAsLastTime => 'Come l\'ultima volta';

  @override
  String get homeGoalsTitle => 'Obiettivi';

  @override
  String get homeSeeAll => 'Mostra tutti';

  @override
  String homeGoalDeltaKg(String delta) {
    return '$delta kg in 30 giorni';
  }

  @override
  String homeGoalDeltaReps(String delta) {
    return '$delta rip. in 30 giorni';
  }

  @override
  String get homeGoalDeltaSame => 'Come 30 giorni fa';

  @override
  String setsLoggedProgress(int logged, int total) {
    return '$logged di $total serie registrate';
  }

  @override
  String get logSet => 'Registra serie';

  @override
  String setLoggedLabel(int count) {
    return 'Serie $count registrata';
  }

  @override
  String get markSetNotLogged => 'Segna come non registrata';

  @override
  String get searchExercisesHint => 'Cerca esercizi';

  @override
  String get recentExercises => 'Recenti';

  @override
  String get allExercises => 'Tutti gli esercizi';

  @override
  String get createExercise => 'Crea esercizio';

  @override
  String lastTimeReps(int reps, String date) {
    return 'Ultima volta $reps ripetizioni · $date';
  }

  @override
  String lastTimeSet(String kgs, int reps, String date) {
    return 'Ultima volta $kgs kg × $reps ripetizioni · $date';
  }

  @override
  String logSetN(int n) {
    return 'Registra serie $n';
  }

  @override
  String updateSetN(int n) {
    return 'Aggiorna serie $n';
  }

  @override
  String allSetsLogged(int total) {
    return 'Tutte le $total serie registrate';
  }

  @override
  String get saveLog => 'Salva registro';

  @override
  String dockSetTitle(String exercise, int index, int total) {
    return '$exercise · serie $index di $total';
  }

  @override
  String get discardLogTitle => 'Scartare questo registro?';

  @override
  String discardLogBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count serie registrate andranno perse. Continua a registrare per riprendere da dove eri rimasto.',
      one:
          '$count serie registrata andrà persa. Continua a registrare per riprendere da dove eri rimasto.',
    );
    return '$_temp0';
  }

  @override
  String get keepLogging => 'Continua a registrare';

  @override
  String get discardLog => 'Scarta';

  @override
  String captionAlsoSet(String sets, String what) {
    return 'Anche serie $sets → $what';
  }

  @override
  String captionAlsoChanged(String sets) {
    return 'Cambiate anche le serie $sets';
  }

  @override
  String captionWeight(double kgs) {
    final intl.NumberFormat kgsNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kgsString = kgsNumberFormat.format(kgs);

    return '$kgsString kg';
  }

  @override
  String captionReps(int reps) {
    return '$reps ripetizioni';
  }

  @override
  String captionWeightReps(double kgs, int reps) {
    final intl.NumberFormat kgsNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kgsString = kgsNumberFormat.format(kgs);

    return '$kgsString kg × $reps';
  }

  @override
  String setsRangeSpoken(int from, int to) {
    return 'da $from a $to';
  }

  @override
  String announceSetLogged(int n, double kgs, int reps) {
    final intl.NumberFormat kgsNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kgsString = kgsNumberFormat.format(kgs);

    return 'Serie $n registrata, $kgsString chili, $reps ripetizioni.';
  }

  @override
  String announceAlsoSet(String sets, String what) {
    return 'Anche serie $sets ora $what.';
  }

  @override
  String announceAlsoChanged(String sets) {
    return 'Cambiate anche le serie $sets.';
  }

  @override
  String announceNextSet(String exercise, int n, double kgs, int reps) {
    final intl.NumberFormat kgsNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kgsString = kgsNumberFormat.format(kgs);

    return 'Prossima: $exercise, serie $n, $kgsString chili, $reps ripetizioni.';
  }

  @override
  String get announceAllSetsLogged =>
      'Tutte le serie registrate. Salva il registro.';
}
