import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_it.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
    Locale('it'),
  ];

  /// No description provided for @homeGreeting.
  ///
  /// In en, this message translates to:
  /// **'Good {timeOfDay}, Sanny'**
  String homeGreeting(String timeOfDay);

  /// No description provided for @homeTimeOfDayMorning.
  ///
  /// In en, this message translates to:
  /// **'morning'**
  String get homeTimeOfDayMorning;

  /// No description provided for @homeTimeOfDayAfternoon.
  ///
  /// In en, this message translates to:
  /// **'afternoon'**
  String get homeTimeOfDayAfternoon;

  /// No description provided for @homeTimeOfDayEvening.
  ///
  /// In en, this message translates to:
  /// **'evening'**
  String get homeTimeOfDayEvening;

  /// No description provided for @homeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Looks like a great moment for a training'**
  String get homeSubtitle;

  /// No description provided for @reps.
  ///
  /// In en, this message translates to:
  /// **'{count} reps'**
  String reps(int count);

  /// No description provided for @trainingHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Training history'**
  String get trainingHistoryTitle;

  /// No description provided for @noLogsFound.
  ///
  /// In en, this message translates to:
  /// **'Nothing logged in the last 30 days.'**
  String get noLogsFound;

  /// No description provided for @setsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} set} other{{count} sets}}'**
  String setsCount(int count);

  /// No description provided for @dateLabel.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get dateLabel;

  /// No description provided for @addSetButton.
  ///
  /// In en, this message translates to:
  /// **'+ Set'**
  String get addSetButton;

  /// No description provided for @addSetTo.
  ///
  /// In en, this message translates to:
  /// **'Add set to {exercise}'**
  String addSetTo(String exercise);

  /// No description provided for @setAddedTo.
  ///
  /// In en, this message translates to:
  /// **'Set {n} added to {exercise}'**
  String setAddedTo(int n, String exercise);

  /// No description provided for @removeSetN.
  ///
  /// In en, this message translates to:
  /// **'Remove set {n}'**
  String removeSetN(int n);

  /// No description provided for @setRemovedFrom.
  ///
  /// In en, this message translates to:
  /// **'Set {n} removed from {exercise}'**
  String setRemovedFrom(int n, String exercise);

  /// No description provided for @undoAction.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undoAction;

  /// No description provided for @kgUnit.
  ///
  /// In en, this message translates to:
  /// **'kg'**
  String get kgUnit;

  /// No description provided for @repsUnit.
  ///
  /// In en, this message translates to:
  /// **'reps'**
  String get repsUnit;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @myGoalsTitle.
  ///
  /// In en, this message translates to:
  /// **'My goals'**
  String get myGoalsTitle;

  /// No description provided for @noGoalsSetYet.
  ///
  /// In en, this message translates to:
  /// **'No goals yet'**
  String get noGoalsSetYet;

  /// No description provided for @goalSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{kgs} kg × {reps} reps'**
  String goalSubtitle(double kgs, int reps);

  /// No description provided for @goalSubtitleFreeWeight.
  ///
  /// In en, this message translates to:
  /// **'Free weight × {reps} reps'**
  String goalSubtitleFreeWeight(int reps);

  /// No description provided for @addGoalTitle.
  ///
  /// In en, this message translates to:
  /// **'Add goal'**
  String get addGoalTitle;

  /// No description provided for @editGoalTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit goal'**
  String get editGoalTitle;

  /// No description provided for @confirmDeleteGoalTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete goal?'**
  String get confirmDeleteGoalTitle;

  /// No description provided for @confirmDeleteGoalMessage.
  ///
  /// In en, this message translates to:
  /// **'This goal will be removed. This cannot be undone.'**
  String get confirmDeleteGoalMessage;

  /// No description provided for @exerciseLabel.
  ///
  /// In en, this message translates to:
  /// **'Exercise'**
  String get exerciseLabel;

  /// No description provided for @targetRepsLabel.
  ///
  /// In en, this message translates to:
  /// **'Target reps'**
  String get targetRepsLabel;

  /// No description provided for @targetKgsLabel.
  ///
  /// In en, this message translates to:
  /// **'Target weight (kg)'**
  String get targetKgsLabel;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get loading;

  /// No description provided for @updateTrainingTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit training'**
  String get updateTrainingTitle;

  /// No description provided for @noTrainingsAvailable.
  ///
  /// In en, this message translates to:
  /// **'Add one to start logging your sets.'**
  String get noTrainingsAvailable;

  /// No description provided for @addTraining.
  ///
  /// In en, this message translates to:
  /// **'Add training'**
  String get addTraining;

  /// No description provided for @exerciseNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Exercise name'**
  String get exerciseNameLabel;

  /// No description provided for @titleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get titleLabel;

  /// No description provided for @descriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get descriptionLabel;

  /// No description provided for @addExercise.
  ///
  /// In en, this message translates to:
  /// **'Add exercise'**
  String get addExercise;

  /// No description provided for @chooseTrainingHint.
  ///
  /// In en, this message translates to:
  /// **'Choose a training'**
  String get chooseTrainingHint;

  /// No description provided for @setLabel.
  ///
  /// In en, this message translates to:
  /// **'set {count}'**
  String setLabel(int count);

  /// No description provided for @kgsLabel.
  ///
  /// In en, this message translates to:
  /// **'Weight (kg)'**
  String get kgsLabel;

  /// No description provided for @repsLabel.
  ///
  /// In en, this message translates to:
  /// **'Reps'**
  String get repsLabel;

  /// No description provided for @errorPrefix.
  ///
  /// In en, this message translates to:
  /// **'Error: {message}'**
  String errorPrefix(String message);

  /// No description provided for @deletedBackupFailed.
  ///
  /// In en, this message translates to:
  /// **'Training deleted, but the backup failed.'**
  String get deletedBackupFailed;

  /// No description provided for @deleteTrainingTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete training?'**
  String get deleteTrainingTitle;

  /// No description provided for @deleteTrainingMessage.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" and its workout history will be permanently deleted. This cannot be undone.'**
  String deleteTrainingMessage(String title);

  /// No description provided for @exerciseSavedBackupFailed.
  ///
  /// In en, this message translates to:
  /// **'Exercise saved, but the backup failed.'**
  String get exerciseSavedBackupFailed;

  /// No description provided for @homeTooltip.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get homeTooltip;

  /// No description provided for @trainingTooltip.
  ///
  /// In en, this message translates to:
  /// **'Training'**
  String get trainingTooltip;

  /// No description provided for @logTooltip.
  ///
  /// In en, this message translates to:
  /// **'Log'**
  String get logTooltip;

  /// No description provided for @startLogTooltip.
  ///
  /// In en, this message translates to:
  /// **'Start log'**
  String get startLogTooltip;

  /// No description provided for @goalsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get goalsTooltip;

  /// No description provided for @pleaseChooseTraining.
  ///
  /// In en, this message translates to:
  /// **'Choose a training first'**
  String get pleaseChooseTraining;

  /// No description provided for @goalTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Goal type'**
  String get goalTypeLabel;

  /// No description provided for @goalTypeReps.
  ///
  /// In en, this message translates to:
  /// **'Reps'**
  String get goalTypeReps;

  /// No description provided for @goalTypeWeight.
  ///
  /// In en, this message translates to:
  /// **'Weight'**
  String get goalTypeWeight;

  /// No description provided for @setsLabel.
  ///
  /// In en, this message translates to:
  /// **'Sets'**
  String get setsLabel;

  /// No description provided for @reorderExerciseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Reorder exercise'**
  String get reorderExerciseTooltip;

  /// No description provided for @deleteExerciseTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete exercise?'**
  String get deleteExerciseTitle;

  /// No description provided for @deleteExerciseMessage.
  ///
  /// In en, this message translates to:
  /// **'This exercise will be removed from the training.'**
  String get deleteExerciseMessage;

  /// No description provided for @calendarTooltip.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get calendarTooltip;

  /// No description provided for @calendarTitle.
  ///
  /// In en, this message translates to:
  /// **'Performance calendar'**
  String get calendarTitle;

  /// No description provided for @previousMonthTooltip.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get previousMonthTooltip;

  /// No description provided for @nextMonthTooltip.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get nextMonthTooltip;

  /// No description provided for @monthlyWorkouts.
  ///
  /// In en, this message translates to:
  /// **'Workouts this month: {count}'**
  String monthlyWorkouts(int count);

  /// No description provided for @volumeChartTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily volume'**
  String get volumeChartTitle;

  /// No description provided for @totalVolume.
  ///
  /// In en, this message translates to:
  /// **'Total volume: {volume} kg'**
  String totalVolume(double volume);

  /// No description provided for @dailyVolume.
  ///
  /// In en, this message translates to:
  /// **'Selected day volume: {volume} kg'**
  String dailyVolume(double volume);

  /// No description provided for @dailyDetails.
  ///
  /// In en, this message translates to:
  /// **'Daily details'**
  String get dailyDetails;

  /// No description provided for @exerciseProgressDetails.
  ///
  /// In en, this message translates to:
  /// **'Exercise progress details'**
  String get exerciseProgressDetails;

  /// No description provided for @selectExercise.
  ///
  /// In en, this message translates to:
  /// **'Choose an exercise'**
  String get selectExercise;

  /// No description provided for @startingWeight.
  ///
  /// In en, this message translates to:
  /// **'Starting weight: {weight} kg'**
  String startingWeight(double weight);

  /// No description provided for @latestWeight.
  ///
  /// In en, this message translates to:
  /// **'Latest weight: {weight} kg'**
  String latestWeight(double weight);

  /// No description provided for @weightChange.
  ///
  /// In en, this message translates to:
  /// **'Change: {change} kg ({percent}%)'**
  String weightChange(double change, double percent);

  /// No description provided for @noExerciseHistory.
  ///
  /// In en, this message translates to:
  /// **'No saved performance for this exercise.'**
  String get noExerciseHistory;

  /// No description provided for @noExerciseSessionsThisMonth.
  ///
  /// In en, this message translates to:
  /// **'No sessions for this exercise this month.'**
  String get noExerciseSessionsThisMonth;

  /// No description provided for @noWorkoutsThisMonth.
  ///
  /// In en, this message translates to:
  /// **'No workouts this month.'**
  String get noWorkoutsThisMonth;

  /// No description provided for @noWorkoutsOnDay.
  ///
  /// In en, this message translates to:
  /// **'No workouts on this day.'**
  String get noWorkoutsOnDay;

  /// No description provided for @unknownTraining.
  ///
  /// In en, this message translates to:
  /// **'Workout'**
  String get unknownTraining;

  /// No description provided for @goalProgress.
  ///
  /// In en, this message translates to:
  /// **'{current} of {target} kg'**
  String goalProgress(double current, double target);

  /// No description provided for @goalProgressReps.
  ///
  /// In en, this message translates to:
  /// **'{current} of {target} reps'**
  String goalProgressReps(int current, int target);

  /// No description provided for @weightValue.
  ///
  /// In en, this message translates to:
  /// **'{weight} kg'**
  String weightValue(double weight);

  /// No description provided for @noLogsTitle.
  ///
  /// In en, this message translates to:
  /// **'No logs yet'**
  String get noLogsTitle;

  /// No description provided for @newLogTooltip.
  ///
  /// In en, this message translates to:
  /// **'New log'**
  String get newLogTooltip;

  /// No description provided for @setColumn.
  ///
  /// In en, this message translates to:
  /// **'Set'**
  String get setColumn;

  /// No description provided for @noGoalsHint.
  ///
  /// In en, this message translates to:
  /// **'Set a target weight or reps for an exercise.'**
  String get noGoalsHint;

  /// No description provided for @noTrainingsTitle.
  ///
  /// In en, this message translates to:
  /// **'No trainings yet'**
  String get noTrainingsTitle;

  /// No description provided for @exercisesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} exercise} other{{count} exercises}}'**
  String exercisesCount(int count);

  /// No description provided for @workoutsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} workout} other{{count} workouts}}'**
  String workoutsCount(int count);

  /// No description provided for @exerciseNumber.
  ///
  /// In en, this message translates to:
  /// **'Exercise {count}'**
  String exerciseNumber(int count);

  /// No description provided for @newExerciseTitle.
  ///
  /// In en, this message translates to:
  /// **'New exercise'**
  String get newExerciseTitle;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @noExercisesFound.
  ///
  /// In en, this message translates to:
  /// **'No exercises found'**
  String get noExercisesFound;

  /// No description provided for @noTrainingsFound.
  ///
  /// In en, this message translates to:
  /// **'No trainings found'**
  String get noTrainingsFound;

  /// No description provided for @unknownExercise.
  ///
  /// In en, this message translates to:
  /// **'Unknown exercise'**
  String get unknownExercise;

  /// No description provided for @invalidNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid number'**
  String get invalidNumber;

  /// No description provided for @titleRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a title'**
  String get titleRequired;

  /// No description provided for @increaseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Increase'**
  String get increaseTooltip;

  /// No description provided for @decreaseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Decrease'**
  String get decreaseTooltip;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @logSavedBackupFailed.
  ///
  /// In en, this message translates to:
  /// **'Log saved, but the backup failed: {message}'**
  String logSavedBackupFailed(String message);

  /// No description provided for @deleteGoal.
  ///
  /// In en, this message translates to:
  /// **'Delete goal'**
  String get deleteGoal;

  /// No description provided for @goalWeightError.
  ///
  /// In en, this message translates to:
  /// **'Enter a weight of 0 kg or more. Use 0 kg for free weight.'**
  String get goalWeightError;

  /// No description provided for @goalRepsError.
  ///
  /// In en, this message translates to:
  /// **'Enter the reps as a whole number.'**
  String get goalRepsError;

  /// No description provided for @goalProgressLabel.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get goalProgressLabel;

  /// No description provided for @goalTargetLine.
  ///
  /// In en, this message translates to:
  /// **'Target: {target}'**
  String goalTargetLine(String target);

  /// No description provided for @goalLastLogged.
  ///
  /// In en, this message translates to:
  /// **'Last logged: {value} on {date}'**
  String goalLastLogged(String value, String date);

  /// No description provided for @goalLastLoggedNoDate.
  ///
  /// In en, this message translates to:
  /// **'Last logged: {value}'**
  String goalLastLoggedNoDate(String value);

  /// No description provided for @goalNotLoggedYet.
  ///
  /// In en, this message translates to:
  /// **'Not logged yet'**
  String get goalNotLoggedYet;

  /// No description provided for @goalNotLoggedHint.
  ///
  /// In en, this message translates to:
  /// **'Log this exercise to see your progress here.'**
  String get goalNotLoggedHint;

  /// No description provided for @goalDeltaWeightUp.
  ///
  /// In en, this message translates to:
  /// **'+{kgs} kg vs last time'**
  String goalDeltaWeightUp(double kgs);

  /// No description provided for @goalDeltaWeightDown.
  ///
  /// In en, this message translates to:
  /// **'−{kgs} kg vs last time'**
  String goalDeltaWeightDown(double kgs);

  /// No description provided for @goalDeltaWeightSame.
  ///
  /// In en, this message translates to:
  /// **'Same weight as last time'**
  String get goalDeltaWeightSame;

  /// No description provided for @goalDeltaRepsUp.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{+{count} rep vs last time} other{+{count} reps vs last time}}'**
  String goalDeltaRepsUp(int count);

  /// No description provided for @goalDeltaRepsDown.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{−{count} rep vs last time} other{−{count} reps vs last time}}'**
  String goalDeltaRepsDown(int count);

  /// No description provided for @goalDeltaRepsSame.
  ///
  /// In en, this message translates to:
  /// **'Same reps as last time'**
  String get goalDeltaRepsSame;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// No description provided for @profileGoalsLabel.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get profileGoalsLabel;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @languageLabel.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageLabel;

  /// No description provided for @exportData.
  ///
  /// In en, this message translates to:
  /// **'Export data'**
  String get exportData;

  /// No description provided for @exportDataHint.
  ///
  /// In en, this message translates to:
  /// **'Save a copy of your database'**
  String get exportDataHint;

  /// No description provided for @exportSaved.
  ///
  /// In en, this message translates to:
  /// **'Database export saved'**
  String get exportSaved;

  /// No description provided for @exportFailed.
  ///
  /// In en, this message translates to:
  /// **'Export failed. Please try again.'**
  String get exportFailed;

  /// No description provided for @homeUpNext.
  ///
  /// In en, this message translates to:
  /// **'Up next'**
  String get homeUpNext;

  /// No description provided for @homeLastDone.
  ///
  /// In en, this message translates to:
  /// **'last done {date}'**
  String homeLastDone(String date);

  /// No description provided for @homeNotDoneYet.
  ///
  /// In en, this message translates to:
  /// **'not done yet'**
  String get homeNotDoneYet;

  /// No description provided for @homeExercisePreview.
  ///
  /// In en, this message translates to:
  /// **'{names} and {count, plural, one{1 more} other{{count} more}}'**
  String homeExercisePreview(String names, int count);

  /// No description provided for @homeChooseAnotherTraining.
  ///
  /// In en, this message translates to:
  /// **'Choose another training'**
  String get homeChooseAnotherTraining;

  /// No description provided for @homeSinceLastTime.
  ///
  /// In en, this message translates to:
  /// **'Since last time'**
  String get homeSinceLastTime;

  /// No description provided for @homeVolumeLabel.
  ///
  /// In en, this message translates to:
  /// **'Volume · {training}, {date}'**
  String homeVolumeLabel(String training, String date);

  /// No description provided for @homeHeaviestSetLabel.
  ///
  /// In en, this message translates to:
  /// **'Heaviest set · {exercise}'**
  String homeHeaviestSetLabel(String exercise);

  /// No description provided for @homeDeltaVsLastTime.
  ///
  /// In en, this message translates to:
  /// **'{delta} kg vs last time'**
  String homeDeltaVsLastTime(String delta);

  /// No description provided for @homeDeltaSameAsLastTime.
  ///
  /// In en, this message translates to:
  /// **'Same as last time'**
  String get homeDeltaSameAsLastTime;

  /// No description provided for @homeGoalsTitle.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get homeGoalsTitle;

  /// No description provided for @homeSeeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get homeSeeAll;

  /// No description provided for @homeGoalDeltaKg.
  ///
  /// In en, this message translates to:
  /// **'{delta} kg in 30 days'**
  String homeGoalDeltaKg(String delta);

  /// No description provided for @homeGoalDeltaReps.
  ///
  /// In en, this message translates to:
  /// **'{delta} reps in 30 days'**
  String homeGoalDeltaReps(String delta);

  /// No description provided for @homeGoalDeltaSame.
  ///
  /// In en, this message translates to:
  /// **'Same as 30 days ago'**
  String get homeGoalDeltaSame;

  /// No description provided for @setsLoggedProgress.
  ///
  /// In en, this message translates to:
  /// **'{logged} of {total} sets logged'**
  String setsLoggedProgress(int logged, int total);

  /// No description provided for @logSet.
  ///
  /// In en, this message translates to:
  /// **'Log set'**
  String get logSet;

  /// No description provided for @setLoggedLabel.
  ///
  /// In en, this message translates to:
  /// **'Set {count} logged'**
  String setLoggedLabel(int count);

  /// No description provided for @markSetNotLogged.
  ///
  /// In en, this message translates to:
  /// **'Mark as not logged'**
  String get markSetNotLogged;

  /// No description provided for @searchExercisesHint.
  ///
  /// In en, this message translates to:
  /// **'Search exercises'**
  String get searchExercisesHint;

  /// No description provided for @recentExercises.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get recentExercises;

  /// No description provided for @allExercises.
  ///
  /// In en, this message translates to:
  /// **'All exercises'**
  String get allExercises;

  /// No description provided for @createExercise.
  ///
  /// In en, this message translates to:
  /// **'Create exercise'**
  String get createExercise;

  /// No description provided for @lastTimeReps.
  ///
  /// In en, this message translates to:
  /// **'Last time {reps} reps · {date}'**
  String lastTimeReps(int reps, String date);

  /// No description provided for @lastTimeSet.
  ///
  /// In en, this message translates to:
  /// **'Last time {kgs} kg × {reps} reps · {date}'**
  String lastTimeSet(String kgs, int reps, String date);

  /// No description provided for @logSetN.
  ///
  /// In en, this message translates to:
  /// **'Log set {n}'**
  String logSetN(int n);

  /// No description provided for @updateSetN.
  ///
  /// In en, this message translates to:
  /// **'Update set {n}'**
  String updateSetN(int n);

  /// No description provided for @allSetsLogged.
  ///
  /// In en, this message translates to:
  /// **'All {total} sets logged'**
  String allSetsLogged(int total);

  /// No description provided for @saveLog.
  ///
  /// In en, this message translates to:
  /// **'Save log'**
  String get saveLog;

  /// No description provided for @dockSetTitle.
  ///
  /// In en, this message translates to:
  /// **'{exercise} · set {index} of {total}'**
  String dockSetTitle(String exercise, int index, int total);

  /// No description provided for @discardLogTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard this log?'**
  String get discardLogTitle;

  /// No description provided for @discardLogBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} logged set will be lost. Keep logging to continue where you left off.} other{{count} logged sets will be lost. Keep logging to continue where you left off.}}'**
  String discardLogBody(int count);

  /// No description provided for @keepLogging.
  ///
  /// In en, this message translates to:
  /// **'Keep logging'**
  String get keepLogging;

  /// No description provided for @discardLog.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discardLog;

  /// No description provided for @captionAlsoSet.
  ///
  /// In en, this message translates to:
  /// **'Also set {sets} → {what}'**
  String captionAlsoSet(String sets, String what);

  /// No description provided for @captionAlsoChanged.
  ///
  /// In en, this message translates to:
  /// **'Also changed set {sets}'**
  String captionAlsoChanged(String sets);

  /// No description provided for @captionWeight.
  ///
  /// In en, this message translates to:
  /// **'{kgs} kg'**
  String captionWeight(double kgs);

  /// No description provided for @captionReps.
  ///
  /// In en, this message translates to:
  /// **'{reps} reps'**
  String captionReps(int reps);

  /// No description provided for @captionWeightReps.
  ///
  /// In en, this message translates to:
  /// **'{kgs} kg × {reps}'**
  String captionWeightReps(double kgs, int reps);

  /// No description provided for @setsRangeSpoken.
  ///
  /// In en, this message translates to:
  /// **'{from} to {to}'**
  String setsRangeSpoken(int from, int to);

  /// No description provided for @announceSetLogged.
  ///
  /// In en, this message translates to:
  /// **'Set {n} logged, {kgs} kilograms, {reps} reps.'**
  String announceSetLogged(int n, double kgs, int reps);

  /// No description provided for @announceAlsoSet.
  ///
  /// In en, this message translates to:
  /// **'Also set {sets} now {what}.'**
  String announceAlsoSet(String sets, String what);

  /// No description provided for @announceAlsoChanged.
  ///
  /// In en, this message translates to:
  /// **'Also changed set {sets}.'**
  String announceAlsoChanged(String sets);

  /// No description provided for @announceNextSet.
  ///
  /// In en, this message translates to:
  /// **'Next: {exercise}, set {n}, {kgs} kilograms, {reps} reps.'**
  String announceNextSet(String exercise, int n, double kgs, int reps);

  /// No description provided for @announceAllSetsLogged.
  ///
  /// In en, this message translates to:
  /// **'All sets logged. Save the log.'**
  String get announceAllSetsLogged;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en', 'it'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'it':
      return AppLocalizationsIt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
