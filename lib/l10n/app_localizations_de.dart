// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String homeGreeting(String timeOfDay) {
    return 'Guten $timeOfDay, Sanny';
  }

  @override
  String get homeTimeOfDayMorning => 'Morgen';

  @override
  String get homeTimeOfDayAfternoon => 'Nachmittag';

  @override
  String get homeTimeOfDayEvening => 'Abend';

  @override
  String get homeSubtitle =>
      'Sieht nach einem guten Moment für ein Training aus';

  @override
  String reps(int count) {
    return '$count Wdh.';
  }

  @override
  String get trainingHistoryTitle => 'Trainingsverlauf';

  @override
  String get noLogsFound => 'Keine Einträge in den letzten 30 Tagen.';

  @override
  String setsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Sätze',
      one: '$count Satz',
    );
    return '$_temp0';
  }

  @override
  String get dateLabel => 'Datum';

  @override
  String get addSetButton => '+ Satz';

  @override
  String addSetTo(String exercise) {
    return 'Satz zu $exercise hinzufügen';
  }

  @override
  String setAddedTo(int n, String exercise) {
    return 'Satz $n zu $exercise hinzugefügt';
  }

  @override
  String removeSetN(int n) {
    return 'Satz $n entfernen';
  }

  @override
  String setRemovedFrom(int n, String exercise) {
    return 'Satz $n aus $exercise entfernt';
  }

  @override
  String get undoAction => 'Rückgängig';

  @override
  String get kgUnit => 'kg';

  @override
  String get repsUnit => 'Wdh.';

  @override
  String get save => 'Speichern';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get myGoalsTitle => 'Meine Ziele';

  @override
  String get noGoalsSetYet => 'Noch keine Ziele';

  @override
  String goalSubtitle(double kgs, int reps) {
    final intl.NumberFormat kgsNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kgsString = kgsNumberFormat.format(kgs);

    return '$kgsString kg × $reps Wdh.';
  }

  @override
  String goalSubtitleFreeWeight(int reps) {
    return 'Freies Gewicht × $reps Wdh.';
  }

  @override
  String get addGoalTitle => 'Ziel hinzufügen';

  @override
  String get editGoalTitle => 'Ziel bearbeiten';

  @override
  String get confirmDeleteGoalTitle => 'Ziel löschen?';

  @override
  String get confirmDeleteGoalMessage =>
      'Dieses Ziel wird entfernt. Das kann nicht rückgängig gemacht werden.';

  @override
  String get exerciseLabel => 'Übung';

  @override
  String get targetRepsLabel => 'Ziel-Wdh.';

  @override
  String get targetKgsLabel => 'Zielgewicht (kg)';

  @override
  String get loading => 'Laden...';

  @override
  String get updateTrainingTitle => 'Training bearbeiten';

  @override
  String get noTrainingsAvailable =>
      'Füge eins hinzu, um deine Sätze einzutragen.';

  @override
  String get addTraining => 'Training hinzufügen';

  @override
  String get exerciseNameLabel => 'Übungsname';

  @override
  String get titleLabel => 'Titel';

  @override
  String get descriptionLabel => 'Beschreibung';

  @override
  String get addExercise => 'Übung hinzufügen';

  @override
  String get chooseTrainingHint => 'Training auswählen';

  @override
  String setLabel(int count) {
    return 'Satz $count';
  }

  @override
  String get kgsLabel => 'Gewicht (kg)';

  @override
  String get repsLabel => 'Wdh.';

  @override
  String errorPrefix(String message) {
    return 'Fehler: $message';
  }

  @override
  String get deletedBackupFailed =>
      'Training gelöscht, aber das Backup ist fehlgeschlagen.';

  @override
  String get deleteTrainingTitle => 'Training löschen?';

  @override
  String deleteTrainingMessage(String title) {
    return '\"$title\" und sein Trainingsverlauf werden dauerhaft gelöscht. Dies kann nicht rückgängig gemacht werden.';
  }

  @override
  String get exerciseSavedBackupFailed =>
      'Übung gespeichert, aber das Backup ist fehlgeschlagen.';

  @override
  String get homeTooltip => 'Startseite';

  @override
  String get trainingTooltip => 'Training';

  @override
  String get logTooltip => 'Protokoll';

  @override
  String get startLogTooltip => 'Protokoll starten';

  @override
  String get goalsTooltip => 'Ziele';

  @override
  String get pleaseChooseTraining => 'Wähle zuerst ein Training';

  @override
  String get goalTypeLabel => 'Zieltyp';

  @override
  String get goalTypeReps => 'Wiederholungen';

  @override
  String get goalTypeWeight => 'Gewicht';

  @override
  String get setsLabel => 'Sätze';

  @override
  String get reorderExerciseTooltip => 'Übung neu anordnen';

  @override
  String get deleteExerciseTitle => 'Übung löschen?';

  @override
  String get deleteExerciseMessage =>
      'Diese Übung wird aus dem Training entfernt.';

  @override
  String get calendarTooltip => 'Kalender';

  @override
  String get calendarTitle => 'Leistungskalender';

  @override
  String get previousMonthTooltip => 'Vorheriger Monat';

  @override
  String get nextMonthTooltip => 'Nächster Monat';

  @override
  String monthlyWorkouts(int count) {
    return 'Trainingseinheiten in diesem Monat: $count';
  }

  @override
  String get volumeChartTitle => 'Tägliches Volumen';

  @override
  String totalVolume(double volume) {
    final intl.NumberFormat volumeNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String volumeString = volumeNumberFormat.format(volume);

    return 'Gesamtvolumen: $volumeString kg';
  }

  @override
  String dailyVolume(double volume) {
    final intl.NumberFormat volumeNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String volumeString = volumeNumberFormat.format(volume);

    return 'Volumen am ausgewählten Tag: $volumeString kg';
  }

  @override
  String get dailyDetails => 'Tagesdetails';

  @override
  String get exerciseProgressDetails => 'Übungsfortschritt im Detail';

  @override
  String get selectExercise => 'Übung auswählen';

  @override
  String startingWeight(double weight) {
    final intl.NumberFormat weightNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String weightString = weightNumberFormat.format(weight);

    return 'Startgewicht: $weightString kg';
  }

  @override
  String latestWeight(double weight) {
    final intl.NumberFormat weightNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String weightString = weightNumberFormat.format(weight);

    return 'Letztes Gewicht: $weightString kg';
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

    return 'Veränderung: $changeString kg ($percentString%)';
  }

  @override
  String get noExerciseHistory =>
      'Keine gespeicherten Leistungen für diese Übung.';

  @override
  String get noExerciseSessionsThisMonth =>
      'Keine Einheiten für diese Übung in diesem Monat.';

  @override
  String get noWorkoutsThisMonth => 'Keine Trainingseinheiten in diesem Monat.';

  @override
  String get noWorkoutsOnDay => 'Keine Trainingseinheiten an diesem Tag.';

  @override
  String get unknownTraining => 'Trainingseinheit';

  @override
  String goalProgress(double current, double target) {
    final intl.NumberFormat currentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String currentString = currentNumberFormat.format(current);
    final intl.NumberFormat targetNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String targetString = targetNumberFormat.format(target);

    return '$currentString von $targetString kg';
  }

  @override
  String goalProgressReps(int current, int target) {
    return '$current von $target Wdh.';
  }

  @override
  String weightValue(double weight) {
    final intl.NumberFormat weightNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String weightString = weightNumberFormat.format(weight);

    return '$weightString kg';
  }

  @override
  String get noLogsTitle => 'Noch keine Einträge';

  @override
  String get newLogTooltip => 'Neuer Eintrag';

  @override
  String get setColumn => 'Satz';

  @override
  String get noGoalsHint =>
      'Setze ein Zielgewicht oder Ziel-Wdh. für eine Übung.';

  @override
  String get noTrainingsTitle => 'Noch keine Trainings';

  @override
  String exercisesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Übungen',
      one: '$count Übung',
    );
    return '$_temp0';
  }

  @override
  String workoutsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Trainings',
      one: '$count Training',
    );
    return '$_temp0';
  }

  @override
  String exerciseNumber(int count) {
    return 'Übung $count';
  }

  @override
  String get newExerciseTitle => 'Neue Übung';

  @override
  String get create => 'Neu';

  @override
  String get noExercisesFound => 'Keine Übungen gefunden';

  @override
  String get noTrainingsFound => 'Keine Trainings gefunden';

  @override
  String get unknownExercise => 'Unbekannte Übung';

  @override
  String get invalidNumber => 'Gib eine gültige Zahl ein';

  @override
  String get titleRequired => 'Gib einen Titel ein';

  @override
  String get increaseTooltip => 'Erhöhen';

  @override
  String get decreaseTooltip => 'Verringern';

  @override
  String get edit => 'Bearbeiten';

  @override
  String get delete => 'Löschen';

  @override
  String logSavedBackupFailed(String message) {
    return 'Eintrag gespeichert, aber die Sicherung ist fehlgeschlagen: $message';
  }

  @override
  String get deleteGoal => 'Ziel löschen';

  @override
  String get goalWeightError =>
      'Gib ein Gewicht von mindestens 0 kg ein. Nutze 0 kg für freies Gewicht.';

  @override
  String get goalRepsError => 'Gib die Wiederholungen als ganze Zahl ein.';

  @override
  String get goalProgressLabel => 'Fortschritt';

  @override
  String goalTargetLine(String target) {
    return 'Ziel: $target';
  }

  @override
  String goalLastLogged(String value, String date) {
    return 'Zuletzt protokolliert: $value am $date';
  }

  @override
  String goalLastLoggedNoDate(String value) {
    return 'Zuletzt protokolliert: $value';
  }

  @override
  String get goalNotLoggedYet => 'Noch nicht protokolliert';

  @override
  String get goalNotLoggedHint =>
      'Protokolliere diese Übung, um hier deinen Fortschritt zu sehen.';

  @override
  String goalDeltaWeightUp(double kgs) {
    final intl.NumberFormat kgsNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kgsString = kgsNumberFormat.format(kgs);

    return '+$kgsString kg zum letzten Mal';
  }

  @override
  String goalDeltaWeightDown(double kgs) {
    final intl.NumberFormat kgsNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kgsString = kgsNumberFormat.format(kgs);

    return '−$kgsString kg zum letzten Mal';
  }

  @override
  String get goalDeltaWeightSame => 'Gleiches Gewicht wie beim letzten Mal';

  @override
  String goalDeltaRepsUp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count Wdh. zum letzten Mal',
      one: '+$count Wdh. zum letzten Mal',
    );
    return '$_temp0';
  }

  @override
  String goalDeltaRepsDown(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '−$count Wdh. zum letzten Mal',
      one: '−$count Wdh. zum letzten Mal',
    );
    return '$_temp0';
  }

  @override
  String get goalDeltaRepsSame => 'Gleiche Wiederholungen wie beim letzten Mal';

  @override
  String get profileTitle => 'Profil';

  @override
  String get profileGoalsLabel => 'Ziele';

  @override
  String get settingsTitle => 'Einstellungen';

  @override
  String get languageLabel => 'Sprache';

  @override
  String get exportData => 'Daten exportieren';

  @override
  String get exportDataHint => 'Eine Kopie deiner Datenbank speichern';

  @override
  String get exportSaved => 'Datenbankexport gespeichert';

  @override
  String get exportFailed => 'Export fehlgeschlagen. Bitte versuche es erneut.';

  @override
  String get homeUpNext => 'Als Nächstes';

  @override
  String homeLastDone(String date) {
    return 'zuletzt am $date';
  }

  @override
  String get homeNotDoneYet => 'noch nie gemacht';

  @override
  String homeExercisePreview(String names, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weitere',
      one: '1 weitere',
    );
    return '$names und $_temp0';
  }

  @override
  String get homeChooseAnotherTraining => 'Anderes Training wählen';

  @override
  String get homeSinceLastTime => 'Seit dem letzten Mal';

  @override
  String homeVolumeLabel(String training, String date) {
    return 'Volumen · $training, $date';
  }

  @override
  String homeHeaviestSetLabel(String exercise) {
    return 'Schwerster Satz · $exercise';
  }

  @override
  String homeDeltaVsLastTime(String delta) {
    return '$delta kg zum letzten Mal';
  }

  @override
  String get homeDeltaSameAsLastTime => 'Wie beim letzten Mal';

  @override
  String get homeGoalsTitle => 'Ziele';

  @override
  String get homeSeeAll => 'Alle anzeigen';

  @override
  String homeGoalDeltaKg(String delta) {
    return '$delta kg in 30 Tagen';
  }

  @override
  String homeGoalDeltaReps(String delta) {
    return '$delta Wdh. in 30 Tagen';
  }

  @override
  String get homeGoalDeltaSame => 'Wie vor 30 Tagen';

  @override
  String setsLoggedProgress(int logged, int total) {
    return '$logged von $total Sätzen erfasst';
  }

  @override
  String get logSet => 'Satz erfassen';

  @override
  String setLoggedLabel(int count) {
    return 'Satz $count erfasst';
  }

  @override
  String get markSetNotLogged => 'Als nicht erfasst markieren';

  @override
  String get searchExercisesHint => 'Übungen suchen';

  @override
  String get recentExercises => 'Zuletzt';

  @override
  String get allExercises => 'Alle Übungen';

  @override
  String get createExercise => 'Übung erstellen';

  @override
  String lastTimeReps(int reps, String date) {
    return 'Letztes Mal $reps Wdh. · $date';
  }

  @override
  String lastTimeSet(String kgs, int reps, String date) {
    return 'Letztes Mal $kgs kg × $reps Wdh. · $date';
  }

  @override
  String logSetN(int n) {
    return 'Satz $n erfassen';
  }

  @override
  String updateSetN(int n) {
    return 'Satz $n aktualisieren';
  }

  @override
  String allSetsLogged(int total) {
    return 'Alle $total Sätze erfasst';
  }

  @override
  String get saveLog => 'Protokoll speichern';

  @override
  String dockSetTitle(String exercise, int index, int total) {
    return '$exercise · Satz $index von $total';
  }

  @override
  String get discardLogTitle => 'Dieses Protokoll verwerfen?';

  @override
  String discardLogBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count erfasste Sätze gehen verloren. Erfasse weiter, um dort fortzufahren, wo du aufgehört hast.',
      one:
          '$count erfasster Satz geht verloren. Erfasse weiter, um dort fortzufahren, wo du aufgehört hast.',
    );
    return '$_temp0';
  }

  @override
  String get keepLogging => 'Weiter erfassen';

  @override
  String get discardLog => 'Verwerfen';

  @override
  String captionAlsoSet(String sets, String what) {
    return 'Auch Satz $sets → $what';
  }

  @override
  String captionAlsoChanged(String sets) {
    return 'Auch geändert: Satz $sets';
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
    return '$reps Wdh.';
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
    return '$from bis $to';
  }

  @override
  String announceSetLogged(int n, double kgs, int reps) {
    final intl.NumberFormat kgsNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kgsString = kgsNumberFormat.format(kgs);

    return 'Satz $n erfasst, $kgsString Kilogramm, $reps Wiederholungen.';
  }

  @override
  String announceAlsoSet(String sets, String what) {
    return 'Auch Satz $sets jetzt $what.';
  }

  @override
  String announceAlsoChanged(String sets) {
    return 'Auch geändert: Satz $sets.';
  }

  @override
  String announceNextSet(String exercise, int n, double kgs, int reps) {
    final intl.NumberFormat kgsNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kgsString = kgsNumberFormat.format(kgs);

    return 'Als Nächstes: $exercise, Satz $n, $kgsString Kilogramm, $reps Wiederholungen.';
  }

  @override
  String get announceAllSetsLogged =>
      'Alle Sätze erfasst. Protokoll speichern.';
}
