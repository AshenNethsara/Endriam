import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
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

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    ...GlobalMaterialLocalizations.delegates,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Endriam'**
  String get appTitle;

  /// No description provided for @navToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get navToday;

  /// No description provided for @navProgress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get navProgress;

  /// No description provided for @navRewards.
  ///
  /// In en, this message translates to:
  /// **'Rewards'**
  String get navRewards;

  /// No description provided for @navSupport.
  ///
  /// In en, this message translates to:
  /// **'Toolkit'**
  String get navSupport;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @subtitleProgress.
  ///
  /// In en, this message translates to:
  /// **'Calendar, Stats & Risk Radar'**
  String get subtitleProgress;

  /// No description provided for @subtitleRewards.
  ///
  /// In en, this message translates to:
  /// **'Coins, Shop & Milestones'**
  String get subtitleRewards;

  /// No description provided for @subtitleSupport.
  ///
  /// In en, this message translates to:
  /// **'Rescue tasks & wisdom quotes'**
  String get subtitleSupport;

  /// No description provided for @subtitleSettings.
  ///
  /// In en, this message translates to:
  /// **'Themes, Rules & Backups'**
  String get subtitleSettings;

  /// No description provided for @sectionHabits.
  ///
  /// In en, this message translates to:
  /// **'Habits'**
  String get sectionHabits;

  /// No description provided for @sectionDailies.
  ///
  /// In en, this message translates to:
  /// **'Dailies'**
  String get sectionDailies;

  /// No description provided for @sectionTodos.
  ///
  /// In en, this message translates to:
  /// **'To-Dos'**
  String get sectionTodos;

  /// No description provided for @sectionQuitTimers.
  ///
  /// In en, this message translates to:
  /// **'Quit Timers'**
  String get sectionQuitTimers;

  /// No description provided for @actionAddTask.
  ///
  /// In en, this message translates to:
  /// **'Add Task'**
  String get actionAddTask;

  /// No description provided for @actionEditTask.
  ///
  /// In en, this message translates to:
  /// **'Edit Task'**
  String get actionEditTask;

  /// No description provided for @actionSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get actionSave;

  /// No description provided for @actionCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get actionCancel;

  /// No description provided for @actionDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get actionDelete;

  /// No description provided for @actionEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get actionEdit;

  /// No description provided for @actionUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get actionUndo;

  /// No description provided for @actionLogEvent.
  ///
  /// In en, this message translates to:
  /// **'Log Lapse / Reset'**
  String get actionLogEvent;

  /// No description provided for @filterAllTags.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAllTags;

  /// No description provided for @todayDailiesSummary.
  ///
  /// In en, this message translates to:
  /// **'{done}/{total} dailies'**
  String todayDailiesSummary(int done, int total);

  /// No description provided for @todayEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your day is clear'**
  String get todayEmptyTitle;

  /// No description provided for @todayEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Start small. Add a habit, a daily routine, or a quick to-do.'**
  String get todayEmptyBody;

  /// No description provided for @sectionEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get sectionEmptyHint;

  /// No description provided for @fieldTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get fieldTitleLabel;

  /// No description provided for @fieldTitleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., Read 15 minutes'**
  String get fieldTitleHint;

  /// No description provided for @fieldNotesLabel.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get fieldNotesLabel;

  /// No description provided for @fieldTagsLabel.
  ///
  /// In en, this message translates to:
  /// **'Tags (comma-separated)'**
  String get fieldTagsLabel;

  /// No description provided for @fieldTagsHint.
  ///
  /// In en, this message translates to:
  /// **'health, study, evening'**
  String get fieldTagsHint;

  /// No description provided for @fieldTaskType.
  ///
  /// In en, this message translates to:
  /// **'Task Type'**
  String get fieldTaskType;

  /// No description provided for @fieldPolarity.
  ///
  /// In en, this message translates to:
  /// **'Direction'**
  String get fieldPolarity;

  /// No description provided for @polarityPositive.
  ///
  /// In en, this message translates to:
  /// **'Positive (+)'**
  String get polarityPositive;

  /// No description provided for @polarityNegative.
  ///
  /// In en, this message translates to:
  /// **'Negative (-)'**
  String get polarityNegative;

  /// No description provided for @polarityBoth.
  ///
  /// In en, this message translates to:
  /// **'Both (+/-)'**
  String get polarityBoth;

  /// No description provided for @fieldSchedule.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get fieldSchedule;

  /// No description provided for @scheduleDaily.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get scheduleDaily;

  /// No description provided for @scheduleWeekdays.
  ///
  /// In en, this message translates to:
  /// **'Selected weekdays'**
  String get scheduleWeekdays;

  /// No description provided for @scheduleEveryNDays.
  ///
  /// In en, this message translates to:
  /// **'Every N days'**
  String get scheduleEveryNDays;

  /// No description provided for @scheduleIntervalLabel.
  ///
  /// In en, this message translates to:
  /// **'Repeat every (days)'**
  String get scheduleIntervalLabel;

  /// No description provided for @scheduleEveryNDaysSummary.
  ///
  /// In en, this message translates to:
  /// **'Every {days} days'**
  String scheduleEveryNDaysSummary(int days);

  /// No description provided for @fieldChecklist.
  ///
  /// In en, this message translates to:
  /// **'Checklist'**
  String get fieldChecklist;

  /// No description provided for @fieldChecklistAddHint.
  ///
  /// In en, this message translates to:
  /// **'Add checklist step'**
  String get fieldChecklistAddHint;

  /// No description provided for @fieldDueDate.
  ///
  /// In en, this message translates to:
  /// **'Due date (YYYY-MM-DD, optional)'**
  String get fieldDueDate;

  /// No description provided for @fieldReminder.
  ///
  /// In en, this message translates to:
  /// **'Discreet daily reminder'**
  String get fieldReminder;

  /// No description provided for @reminderNone.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get reminderNone;

  /// No description provided for @reminderDiscreetHint.
  ///
  /// In en, this message translates to:
  /// **'Lock-screen notifications stay generic and never reveal task details.'**
  String get reminderDiscreetHint;

  /// No description provided for @fieldSavingsRate.
  ///
  /// In en, this message translates to:
  /// **'Daily savings rate (optional)'**
  String get fieldSavingsRate;

  /// No description provided for @fieldSavingsUnit.
  ///
  /// In en, this message translates to:
  /// **'Custom unit label (e.g., LKR, hours)'**
  String get fieldSavingsUnit;

  /// No description provided for @coinsLabel.
  ///
  /// In en, this message translates to:
  /// **'Coins'**
  String get coinsLabel;

  /// No description provided for @coinsEarned.
  ///
  /// In en, this message translates to:
  /// **'+{count} coins'**
  String coinsEarned(int count);

  /// No description provided for @coinsAdjusted.
  ///
  /// In en, this message translates to:
  /// **'-{count} coins'**
  String coinsAdjusted(int count);

  /// No description provided for @streakDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{0 days} =1{1 day} other{{count} days}}'**
  String streakDays(int count);

  /// No description provided for @lifetimeCleanDays.
  ///
  /// In en, this message translates to:
  /// **'{count} clean days total'**
  String lifetimeCleanDays(int count);

  /// No description provided for @cleanRatio30d.
  ///
  /// In en, this message translates to:
  /// **'30-day clean ratio'**
  String get cleanRatio30d;

  /// No description provided for @minorLapseTitle.
  ///
  /// In en, this message translates to:
  /// **'Minor Lapse'**
  String get minorLapseTitle;

  /// No description provided for @minorLapseBody.
  ///
  /// In en, this message translates to:
  /// **'A lapse does not erase your total progress. Keep your timer and lifetime clean days intact.'**
  String get minorLapseBody;

  /// No description provided for @fullResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Full Reset'**
  String get fullResetTitle;

  /// No description provided for @fullResetBody.
  ///
  /// In en, this message translates to:
  /// **'Starts a fresh current run from right now while keeping your lifetime clean days.'**
  String get fullResetBody;

  /// No description provided for @avatarStageSeed.
  ///
  /// In en, this message translates to:
  /// **'Seed'**
  String get avatarStageSeed;

  /// No description provided for @avatarStageSprout.
  ///
  /// In en, this message translates to:
  /// **'Sprout'**
  String get avatarStageSprout;

  /// No description provided for @avatarStageSapling.
  ///
  /// In en, this message translates to:
  /// **'Sapling'**
  String get avatarStageSapling;

  /// No description provided for @avatarStageYoungTree.
  ///
  /// In en, this message translates to:
  /// **'Young Tree'**
  String get avatarStageYoungTree;

  /// No description provided for @avatarStageStrongTree.
  ///
  /// In en, this message translates to:
  /// **'Strong Tree'**
  String get avatarStageStrongTree;

  /// No description provided for @avatarCompanionTitle.
  ///
  /// In en, this message translates to:
  /// **'Growth Companion'**
  String get avatarCompanionTitle;

  /// No description provided for @avatarNeverRegresses.
  ///
  /// In en, this message translates to:
  /// **'Grows with every step and never loses progress.'**
  String get avatarNeverRegresses;

  /// No description provided for @avatarPointsProgress.
  ///
  /// In en, this message translates to:
  /// **'{points} / {next} growth points'**
  String avatarPointsProgress(int points, int next);

  /// No description provided for @avatarMaxStageReached.
  ///
  /// In en, this message translates to:
  /// **'{points} growth points • Full bloom'**
  String avatarMaxStageReached(int points);

  /// No description provided for @rewardsShopTitle.
  ///
  /// In en, this message translates to:
  /// **'Custom Rewards Shop'**
  String get rewardsShopTitle;

  /// No description provided for @rewardsAddButton.
  ///
  /// In en, this message translates to:
  /// **'Add Reward'**
  String get rewardsAddButton;

  /// No description provided for @rewardsRewardTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Reward name'**
  String get rewardsRewardTitleLabel;

  /// No description provided for @rewardsRewardTitleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., Coffee break or movie night'**
  String get rewardsRewardTitleHint;

  /// No description provided for @rewardsCostLabel.
  ///
  /// In en, this message translates to:
  /// **'Cost (coins)'**
  String get rewardsCostLabel;

  /// No description provided for @rewardsBuyButton.
  ///
  /// In en, this message translates to:
  /// **'Redeem'**
  String get rewardsBuyButton;

  /// No description provided for @rewardsRedeemedCount.
  ///
  /// In en, this message translates to:
  /// **'Redeemed {count}x'**
  String rewardsRedeemedCount(int count);

  /// No description provided for @rewardsRedeemedToast.
  ///
  /// In en, this message translates to:
  /// **'Enjoy your reward: {title}'**
  String rewardsRedeemedToast(String title);

  /// No description provided for @rewardsInsufficientCoins.
  ///
  /// In en, this message translates to:
  /// **'Need {needed} more coins to redeem this reward.'**
  String rewardsInsufficientCoins(int needed);

  /// No description provided for @rewardsMilestonesTitle.
  ///
  /// In en, this message translates to:
  /// **'Milestone Coins'**
  String get rewardsMilestonesTitle;

  /// No description provided for @rewardsMilestonesClaim.
  ///
  /// In en, this message translates to:
  /// **'Claim +{coins}'**
  String rewardsMilestonesClaim(int coins);

  /// No description provided for @rewardsMilestoneClaimed.
  ///
  /// In en, this message translates to:
  /// **'Claimed'**
  String get rewardsMilestoneClaimed;

  /// No description provided for @rewardsMilestoneLocked.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get rewardsMilestoneLocked;

  /// No description provided for @rewardsCoinRulesTitle.
  ///
  /// In en, this message translates to:
  /// **'Coin Rules'**
  String get rewardsCoinRulesTitle;

  /// No description provided for @rewardsCoinEarnLabel.
  ///
  /// In en, this message translates to:
  /// **'Coins per completed task'**
  String get rewardsCoinEarnLabel;

  /// No description provided for @rewardsCoinPenaltyLabel.
  ///
  /// In en, this message translates to:
  /// **'Coins on missed task (0 = off)'**
  String get rewardsCoinPenaltyLabel;

  /// No description provided for @rewardsLedgerTitle.
  ///
  /// In en, this message translates to:
  /// **'Recent Coin Activity'**
  String get rewardsLedgerTitle;

  /// No description provided for @rewardsLedgerEmpty.
  ///
  /// In en, this message translates to:
  /// **'Complete a task to earn your first coins.'**
  String get rewardsLedgerEmpty;

  /// No description provided for @milestone24h.
  ///
  /// In en, this message translates to:
  /// **'24 Hours'**
  String get milestone24h;

  /// No description provided for @milestone3d.
  ///
  /// In en, this message translates to:
  /// **'3 Days'**
  String get milestone3d;

  /// No description provided for @milestone1w.
  ///
  /// In en, this message translates to:
  /// **'1 Week'**
  String get milestone1w;

  /// No description provided for @milestone2w.
  ///
  /// In en, this message translates to:
  /// **'2 Weeks'**
  String get milestone2w;

  /// No description provided for @milestone1m.
  ///
  /// In en, this message translates to:
  /// **'30 Days'**
  String get milestone1m;

  /// No description provided for @milestone90d.
  ///
  /// In en, this message translates to:
  /// **'90 Days'**
  String get milestone90d;

  /// No description provided for @milestone1y.
  ///
  /// In en, this message translates to:
  /// **'1 Year'**
  String get milestone1y;

  /// No description provided for @supportTabRecovery.
  ///
  /// In en, this message translates to:
  /// **'Recovery'**
  String get supportTabRecovery;

  /// No description provided for @supportTabQuotes.
  ///
  /// In en, this message translates to:
  /// **'Rescue Tasks & Quotes'**
  String get supportTabQuotes;

  /// No description provided for @pledgeCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Morning Pledge'**
  String get pledgeCardTitle;

  /// No description provided for @pledgeHoldPrompt.
  ///
  /// In en, this message translates to:
  /// **'Press and hold to make today\'s pledge'**
  String get pledgeHoldPrompt;

  /// No description provided for @pledgeComplete.
  ///
  /// In en, this message translates to:
  /// **'Pledge made for today'**
  String get pledgeComplete;

  /// No description provided for @pledgeTopReasonsHint.
  ///
  /// In en, this message translates to:
  /// **'Your top reasons for staying steady:'**
  String get pledgeTopReasonsHint;

  /// No description provided for @pledgeNoReasonsHint.
  ///
  /// In en, this message translates to:
  /// **'Add personal reasons below to see them here each morning.'**
  String get pledgeNoReasonsHint;

  /// No description provided for @eveningReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Evening Review'**
  String get eveningReviewTitle;

  /// No description provided for @eveningReviewClean.
  ///
  /// In en, this message translates to:
  /// **'Clean'**
  String get eveningReviewClean;

  /// No description provided for @eveningReviewLapse.
  ///
  /// In en, this message translates to:
  /// **'Lapse'**
  String get eveningReviewLapse;

  /// No description provided for @eveningReviewEasy.
  ///
  /// In en, this message translates to:
  /// **'Easy'**
  String get eveningReviewEasy;

  /// No description provided for @eveningReviewHard.
  ///
  /// In en, this message translates to:
  /// **'Hard'**
  String get eveningReviewHard;

  /// No description provided for @eveningReviewNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Optional note about today...'**
  String get eveningReviewNoteHint;

  /// No description provided for @eveningReviewSaved.
  ///
  /// In en, this message translates to:
  /// **'Evening review saved. Total progress stays intact.'**
  String get eveningReviewSaved;

  /// No description provided for @eveningReviewLoggedStatus.
  ///
  /// In en, this message translates to:
  /// **'Logged today: {outcome} • {difficulty}'**
  String eveningReviewLoggedStatus(String outcome, String difficulty);

  /// No description provided for @sosButtonLabel.
  ///
  /// In en, this message translates to:
  /// **'SOS'**
  String get sosButtonLabel;

  /// No description provided for @sosBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Need a calm reset right now?'**
  String get sosBannerTitle;

  /// No description provided for @sosBannerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'60s box breathing followed by a Rescue Task. Works 100% offline.'**
  String get sosBannerSubtitle;

  /// No description provided for @sosStartButton.
  ///
  /// In en, this message translates to:
  /// **'Start 60s SOS'**
  String get sosStartButton;

  /// No description provided for @sosBreathingTitle.
  ///
  /// In en, this message translates to:
  /// **'60-Second Box Breathing'**
  String get sosBreathingTitle;

  /// No description provided for @sosInhale.
  ///
  /// In en, this message translates to:
  /// **'Breathe in'**
  String get sosInhale;

  /// No description provided for @sosHold.
  ///
  /// In en, this message translates to:
  /// **'Hold'**
  String get sosHold;

  /// No description provided for @sosExhale.
  ///
  /// In en, this message translates to:
  /// **'Breathe out'**
  String get sosExhale;

  /// No description provided for @sosSkipToAction.
  ///
  /// In en, this message translates to:
  /// **'Skip to Rescue Task'**
  String get sosSkipToAction;

  /// No description provided for @sosNextDoInstead.
  ///
  /// In en, this message translates to:
  /// **'Pick a Rescue Task'**
  String get sosNextDoInstead;

  /// No description provided for @sosTriggerNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Optional: what triggered this urge?'**
  String get sosTriggerNoteHint;

  /// No description provided for @sosLogUrgeDone.
  ///
  /// In en, this message translates to:
  /// **'Log Urge & Finish'**
  String get sosLogUrgeDone;

  /// No description provided for @sosUrgeLoggedToast.
  ///
  /// In en, this message translates to:
  /// **'Urge logged calmly. You got through that wave.'**
  String get sosUrgeLoggedToast;

  /// No description provided for @sosUrgesLoggedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} urges logged'**
  String sosUrgesLoggedCount(int count);

  /// No description provided for @doInsteadTitle.
  ///
  /// In en, this message translates to:
  /// **'Rescue Tasks'**
  String get doInsteadTitle;

  /// No description provided for @reasonsTitle.
  ///
  /// In en, this message translates to:
  /// **'My Reasons'**
  String get reasonsTitle;

  /// No description provided for @reasonsAddButton.
  ///
  /// In en, this message translates to:
  /// **'Add Reason'**
  String get reasonsAddButton;

  /// No description provided for @reasonsFieldHint.
  ///
  /// In en, this message translates to:
  /// **'Why this matters to you...'**
  String get reasonsFieldHint;

  /// No description provided for @reasonsEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Add up to 3+ personal reasons. Your top 3 appear in your Morning Pledge and SOS.'**
  String get reasonsEmptyHint;

  /// No description provided for @quotesTitle.
  ///
  /// In en, this message translates to:
  /// **'Quotes Library'**
  String get quotesTitle;

  /// No description provided for @urgentHelpTitle.
  ///
  /// In en, this message translates to:
  /// **'Need urgent help?'**
  String get urgentHelpTitle;

  /// No description provided for @urgentHelpDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Endriam is a self-help tool, not medical treatment. Reach out to your emergency contact or local helpline if you need immediate support.'**
  String get urgentHelpDisclaimer;

  /// No description provided for @urgentHelpContactLabel.
  ///
  /// In en, this message translates to:
  /// **'Personal emergency contact'**
  String get urgentHelpContactLabel;

  /// No description provided for @urgentHelpContactEmpty.
  ///
  /// In en, this message translates to:
  /// **'No personal contact saved yet.'**
  String get urgentHelpContactEmpty;

  /// No description provided for @urgentHelpEditContact.
  ///
  /// In en, this message translates to:
  /// **'Set Contact'**
  String get urgentHelpEditContact;

  /// No description provided for @urgentHelpNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Contact name'**
  String get urgentHelpNameLabel;

  /// No description provided for @urgentHelpPhoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get urgentHelpPhoneLabel;

  /// No description provided for @urgentHelpHelplines.
  ///
  /// In en, this message translates to:
  /// **'Helplines: Sri Lanka National Mental Health 1926 • CCCline 1333 • Local emergency services'**
  String get urgentHelpHelplines;

  /// No description provided for @reminderDiscreetTitle.
  ///
  /// In en, this message translates to:
  /// **'Endriam Check-In'**
  String get reminderDiscreetTitle;

  /// No description provided for @reminderDiscreetBody.
  ///
  /// In en, this message translates to:
  /// **'Take a quiet moment to review your plan for today.'**
  String get reminderDiscreetBody;

  /// No description provided for @pressBackToExit.
  ///
  /// In en, this message translates to:
  /// **'Press back again to exit'**
  String get pressBackToExit;

  /// No description provided for @emptyHistoryFriendly.
  ///
  /// In en, this message translates to:
  /// **'Your progress will appear here as you log your days. Start with one small step today.'**
  String get emptyHistoryFriendly;

  /// No description provided for @progressSubTabInsights.
  ///
  /// In en, this message translates to:
  /// **'Insights'**
  String get progressSubTabInsights;

  /// No description provided for @progressSubTabRiskRadar.
  ///
  /// In en, this message translates to:
  /// **'Risk Radar'**
  String get progressSubTabRiskRadar;

  /// No description provided for @insightsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your progress story starts here'**
  String get insightsEmptyTitle;

  /// No description provided for @insightsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Log an evening review or tap any date on the calendar below to track clean days, streaks, and patterns.'**
  String get insightsEmptyBody;

  /// No description provided for @insightsCurrentStreakLabel.
  ///
  /// In en, this message translates to:
  /// **'Clean Streak'**
  String get insightsCurrentStreakLabel;

  /// No description provided for @insightsBestStreakLabel.
  ///
  /// In en, this message translates to:
  /// **'Best Streak'**
  String get insightsBestStreakLabel;

  /// No description provided for @insightsCleanRatio30dLabel.
  ///
  /// In en, this message translates to:
  /// **'30-Day Clean Ratio'**
  String get insightsCleanRatio30dLabel;

  /// No description provided for @insightsDaysUnit.
  ///
  /// In en, this message translates to:
  /// **'{count}d'**
  String insightsDaysUnit(int count);

  /// No description provided for @insightsNoDataYet.
  ///
  /// In en, this message translates to:
  /// **'No logs yet'**
  String get insightsNoDataYet;

  /// No description provided for @dotCalendarTitle.
  ///
  /// In en, this message translates to:
  /// **'Monthly Dot Calendar'**
  String get dotCalendarTitle;

  /// No description provided for @dotCalendarSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap any day to log or edit its status.'**
  String get dotCalendarSubtitle;

  /// No description provided for @dotCalendarLegendClean.
  ///
  /// In en, this message translates to:
  /// **'Clean'**
  String get dotCalendarLegendClean;

  /// No description provided for @dotCalendarLegendLapse.
  ///
  /// In en, this message translates to:
  /// **'Lapse'**
  String get dotCalendarLegendLapse;

  /// No description provided for @dotCalendarLegendReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get dotCalendarLegendReset;

  /// No description provided for @dotCalendarEditDayTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit {date}'**
  String dotCalendarEditDayTitle(String date);

  /// No description provided for @dotCalendarClearDay.
  ///
  /// In en, this message translates to:
  /// **'Clear entry'**
  String get dotCalendarClearDay;

  /// No description provided for @simpleStatsTitle.
  ///
  /// In en, this message translates to:
  /// **'Simple Statistics'**
  String get simpleStatsTitle;

  /// No description provided for @simpleStatsSparseNote.
  ///
  /// In en, this message translates to:
  /// **'Add a few more days of logs to reveal your patterns. Keep going at your own pace.'**
  String get simpleStatsSparseNote;

  /// No description provided for @simpleStatsCleanDays.
  ///
  /// In en, this message translates to:
  /// **'Clean Days'**
  String get simpleStatsCleanDays;

  /// No description provided for @simpleStatsLapseDays.
  ///
  /// In en, this message translates to:
  /// **'Minor Lapses'**
  String get simpleStatsLapseDays;

  /// No description provided for @simpleStatsResetDays.
  ///
  /// In en, this message translates to:
  /// **'Resets'**
  String get simpleStatsResetDays;

  /// No description provided for @simpleStatsUrgesLogged.
  ///
  /// In en, this message translates to:
  /// **'Urges Logged'**
  String get simpleStatsUrgesLogged;

  /// No description provided for @simpleStatsBreathingDone.
  ///
  /// In en, this message translates to:
  /// **'Breathing Completed'**
  String get simpleStatsBreathingDone;

  /// No description provided for @simpleStatsPeakHour.
  ///
  /// In en, this message translates to:
  /// **'Most Common Urge Time'**
  String get simpleStatsPeakHour;

  /// No description provided for @savingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Savings Calculator'**
  String get savingsTitle;

  /// No description provided for @savingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Type any unit you care about (hours, coffees, LKR, USD, etc.).'**
  String get savingsSubtitle;

  /// No description provided for @savingsUnitLabel.
  ///
  /// In en, this message translates to:
  /// **'Unit label'**
  String get savingsUnitLabel;

  /// No description provided for @savingsUnitHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. hours, LKR, cups'**
  String get savingsUnitHint;

  /// No description provided for @savingsDailyRateLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount per clean day'**
  String get savingsDailyRateLabel;

  /// No description provided for @savingsDailyRateHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 2.5 or 500'**
  String get savingsDailyRateHint;

  /// No description provided for @savingsSaveConfig.
  ///
  /// In en, this message translates to:
  /// **'Update Savings'**
  String get savingsSaveConfig;

  /// No description provided for @savingsTotalSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved So Far'**
  String get savingsTotalSaved;

  /// No description provided for @savingsMonthlyProjection.
  ///
  /// In en, this message translates to:
  /// **'30-Day Est.'**
  String get savingsMonthlyProjection;

  /// No description provided for @savingsYearlyProjection.
  ///
  /// In en, this message translates to:
  /// **'1-Year Est.'**
  String get savingsYearlyProjection;

  /// No description provided for @savingsEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Enter a unit and daily amount above to estimate what you have saved.'**
  String get savingsEmptyHint;

  /// No description provided for @securitySectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy & App Lock'**
  String get securitySectionTitle;

  /// No description provided for @securityPinLockTitle.
  ///
  /// In en, this message translates to:
  /// **'PIN Lock'**
  String get securityPinLockTitle;

  /// No description provided for @securityPinLockSubtitleEnabled.
  ///
  /// In en, this message translates to:
  /// **'App requires a PIN when reopened'**
  String get securityPinLockSubtitleEnabled;

  /// No description provided for @securityPinLockSubtitleDisabled.
  ///
  /// In en, this message translates to:
  /// **'Protect your habits with a 4 to 6 digit PIN'**
  String get securityPinLockSubtitleDisabled;

  /// No description provided for @securitySetPin.
  ///
  /// In en, this message translates to:
  /// **'Set PIN'**
  String get securitySetPin;

  /// No description provided for @securityRemovePin.
  ///
  /// In en, this message translates to:
  /// **'Remove PIN'**
  String get securityRemovePin;

  /// No description provided for @securityBiometricTitle.
  ///
  /// In en, this message translates to:
  /// **'Biometric Unlock'**
  String get securityBiometricTitle;

  /// No description provided for @securityBiometricSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Use fingerprint or face unlock alongside your PIN'**
  String get securityBiometricSubtitle;

  /// No description provided for @securityHideRecentAppsTitle.
  ///
  /// In en, this message translates to:
  /// **'Hide in Recent Apps'**
  String get securityHideRecentAppsTitle;

  /// No description provided for @securityHideRecentAppsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Blur or blank Endriam in Android recent apps and block screenshots'**
  String get securityHideRecentAppsSubtitle;

  /// No description provided for @securityPinDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Set App PIN'**
  String get securityPinDialogTitle;

  /// No description provided for @securityPinEnterHint.
  ///
  /// In en, this message translates to:
  /// **'Enter 4 to 6 digits'**
  String get securityPinEnterHint;

  /// No description provided for @securityPinConfirmHint.
  ///
  /// In en, this message translates to:
  /// **'Confirm PIN'**
  String get securityPinConfirmHint;

  /// No description provided for @securityPinMismatchError.
  ///
  /// In en, this message translates to:
  /// **'PINs do not match'**
  String get securityPinMismatchError;

  /// No description provided for @securityPinInvalidError.
  ///
  /// In en, this message translates to:
  /// **'PIN must be 4 to 6 digits'**
  String get securityPinInvalidError;

  /// No description provided for @securityLockScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Endriam is Locked'**
  String get securityLockScreenTitle;

  /// No description provided for @securityLockScreenSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your PIN to continue'**
  String get securityLockScreenSubtitle;

  /// No description provided for @securityUnlockButton.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get securityUnlockButton;

  /// No description provided for @securityUseBiometricButton.
  ///
  /// In en, this message translates to:
  /// **'Use Biometrics'**
  String get securityUseBiometricButton;

  /// No description provided for @securityWrongPinError.
  ///
  /// In en, this message translates to:
  /// **'Incorrect PIN. Try again.'**
  String get securityWrongPinError;

  /// No description provided for @widgetSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Discreet Home-Screen Widget'**
  String get widgetSectionTitle;

  /// No description provided for @widgetSectionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Shows only generic daily progress and streak count. Never reveals habit names.'**
  String get widgetSectionSubtitle;

  /// No description provided for @widgetSyncNow.
  ///
  /// In en, this message translates to:
  /// **'Refresh Widget'**
  String get widgetSyncNow;

  /// No description provided for @supportSubTabDoInstead.
  ///
  /// In en, this message translates to:
  /// **'Rescue Tasks & Quotes'**
  String get supportSubTabDoInstead;

  /// No description provided for @sosDescription.
  ///
  /// In en, this message translates to:
  /// **'60-second box breathing (4-4-4-4), then a calm Rescue Task.'**
  String get sosDescription;

  /// No description provided for @settingsRecoveryModeTitle.
  ///
  /// In en, this message translates to:
  /// **'Recovery Tools (Optional)'**
  String get settingsRecoveryModeTitle;

  /// No description provided for @settingsRecoveryModeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enable SOS breathing, Quit Timers, Morning Pledge, Evening Review, and Reasons'**
  String get settingsRecoveryModeSubtitle;

  /// No description provided for @actionAddHabit.
  ///
  /// In en, this message translates to:
  /// **'Add Habit'**
  String get actionAddHabit;

  /// No description provided for @actionAddDaily.
  ///
  /// In en, this message translates to:
  /// **'Add Daily'**
  String get actionAddDaily;

  /// No description provided for @actionAddTodo.
  ///
  /// In en, this message translates to:
  /// **'Add To-Do'**
  String get actionAddTodo;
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
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
