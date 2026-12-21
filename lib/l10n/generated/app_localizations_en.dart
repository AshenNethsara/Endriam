// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Endriam';

  @override
  String get navToday => 'Today';

  @override
  String get navProgress => 'Progress';

  @override
  String get navRewards => 'Rewards';

  @override
  String get navSupport => 'Toolkit';

  @override
  String get navSettings => 'Settings';

  @override
  String get subtitleProgress => 'Calendar, Stats & Risk Radar';

  @override
  String get subtitleRewards => 'Coins, Shop & Milestones';

  @override
  String get subtitleSupport => 'Rescue tasks & wisdom quotes';

  @override
  String get subtitleSettings => 'Themes, Rules & Backups';

  @override
  String get sectionHabits => 'Habits';

  @override
  String get sectionDailies => 'Dailies';

  @override
  String get sectionTodos => 'To-Dos';

  @override
  String get sectionQuitTimers => 'Quit Timers';

  @override
  String get actionAddTask => 'Add Task';

  @override
  String get actionEditTask => 'Edit Task';

  @override
  String get actionSave => 'Save';

  @override
  String get actionCancel => 'Cancel';

  @override
  String get actionDelete => 'Delete';

  @override
  String get actionEdit => 'Edit';

  @override
  String get actionUndo => 'Undo';

  @override
  String get actionLogEvent => 'Log Lapse / Reset';

  @override
  String get filterAllTags => 'All';

  @override
  String todayDailiesSummary(int done, int total) {
    return '$done/$total dailies';
  }

  @override
  String get todayEmptyTitle => 'Your day is clear';

  @override
  String get todayEmptyBody =>
      'Start small. Add a habit, a daily routine, or a quick to-do.';

  @override
  String get sectionEmptyHint => 'Nothing here yet';

  @override
  String get fieldTitleLabel => 'Title';

  @override
  String get fieldTitleHint => 'e.g., Read 15 minutes';

  @override
  String get fieldNotesLabel => 'Notes (optional)';

  @override
  String get fieldTagsLabel => 'Tags (comma-separated)';

  @override
  String get fieldTagsHint => 'health, study, evening';

  @override
  String get fieldTaskType => 'Task Type';

  @override
  String get fieldPolarity => 'Direction';

  @override
  String get polarityPositive => 'Positive (+)';

  @override
  String get polarityNegative => 'Negative (-)';

  @override
  String get polarityBoth => 'Both (+/-)';

  @override
  String get fieldSchedule => 'Schedule';

  @override
  String get scheduleDaily => 'Every day';

  @override
  String get scheduleWeekdays => 'Selected weekdays';

  @override
  String get scheduleEveryNDays => 'Every N days';

  @override
  String get scheduleIntervalLabel => 'Repeat every (days)';

  @override
  String scheduleEveryNDaysSummary(int days) {
    return 'Every $days days';
  }

  @override
  String get fieldChecklist => 'Checklist';

  @override
  String get fieldChecklistAddHint => 'Add checklist step';

  @override
  String get fieldDueDate => 'Due date (YYYY-MM-DD, optional)';

  @override
  String get fieldReminder => 'Discreet daily reminder';

  @override
  String get reminderNone => 'Off';

  @override
  String get reminderDiscreetHint =>
      'Lock-screen notifications stay generic and never reveal task details.';

  @override
  String get fieldSavingsRate => 'Daily savings rate (optional)';

  @override
  String get fieldSavingsUnit => 'Custom unit label (e.g., LKR, hours)';

  @override
  String get coinsLabel => 'Coins';

  @override
  String coinsEarned(int count) {
    return '+$count coins';
  }

  @override
  String coinsAdjusted(int count) {
    return '-$count coins';
  }

  @override
  String streakDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
      zero: '0 days',
    );
    return '$_temp0';
  }

  @override
  String lifetimeCleanDays(int count) {
    return '$count clean days total';
  }

  @override
  String get cleanRatio30d => '30-day clean ratio';

  @override
  String get minorLapseTitle => 'Minor Lapse';

  @override
  String get minorLapseBody =>
      'A lapse does not erase your total progress. Keep your timer and lifetime clean days intact.';

  @override
  String get fullResetTitle => 'Full Reset';

  @override
  String get fullResetBody =>
      'Starts a fresh current run from right now while keeping your lifetime clean days.';

  @override
  String get avatarStageSeed => 'Seed';

  @override
  String get avatarStageSprout => 'Sprout';

  @override
  String get avatarStageSapling => 'Sapling';

  @override
  String get avatarStageYoungTree => 'Young Tree';

  @override
  String get avatarStageStrongTree => 'Strong Tree';

  @override
  String get avatarCompanionTitle => 'Growth Companion';

  @override
  String get avatarNeverRegresses =>
      'Grows with every step and never loses progress.';

  @override
  String avatarPointsProgress(int points, int next) {
    return '$points / $next growth points';
  }

  @override
  String avatarMaxStageReached(int points) {
    return '$points growth points • Full bloom';
  }

  @override
  String get rewardsShopTitle => 'Custom Rewards Shop';

  @override
  String get rewardsAddButton => 'Add Reward';

  @override
  String get rewardsRewardTitleLabel => 'Reward name';

  @override
  String get rewardsRewardTitleHint => 'e.g., Coffee break or movie night';

  @override
  String get rewardsCostLabel => 'Cost (coins)';

  @override
  String get rewardsBuyButton => 'Redeem';

  @override
  String rewardsRedeemedCount(int count) {
    return 'Redeemed ${count}x';
  }

  @override
  String rewardsRedeemedToast(String title) {
    return 'Enjoy your reward: $title';
  }

  @override
  String rewardsInsufficientCoins(int needed) {
    return 'Need $needed more coins to redeem this reward.';
  }

  @override
  String get rewardsMilestonesTitle => 'Milestone Coins';

  @override
  String rewardsMilestonesClaim(int coins) {
    return 'Claim +$coins';
  }

  @override
  String get rewardsMilestoneClaimed => 'Claimed';

  @override
  String get rewardsMilestoneLocked => 'Upcoming';

  @override
  String get rewardsCoinRulesTitle => 'Coin Rules';

  @override
  String get rewardsCoinEarnLabel => 'Coins per completed task';

  @override
  String get rewardsCoinPenaltyLabel => 'Coins on missed task (0 = off)';

  @override
  String get rewardsLedgerTitle => 'Recent Coin Activity';

  @override
  String get rewardsLedgerEmpty => 'Complete a task to earn your first coins.';

  @override
  String get milestone24h => '24 Hours';

  @override
  String get milestone3d => '3 Days';

  @override
  String get milestone1w => '1 Week';

  @override
  String get milestone2w => '2 Weeks';

  @override
  String get milestone1m => '30 Days';

  @override
  String get milestone90d => '90 Days';

  @override
  String get milestone1y => '1 Year';

  @override
  String get supportTabRecovery => 'Recovery';

  @override
  String get supportTabQuotes => 'Rescue Tasks & Quotes';

  @override
  String get pledgeCardTitle => 'Morning Pledge';

  @override
  String get pledgeHoldPrompt => 'Press and hold to make today\'s pledge';

  @override
  String get pledgeComplete => 'Pledge made for today';

  @override
  String get pledgeTopReasonsHint => 'Your top reasons for staying steady:';

  @override
  String get pledgeNoReasonsHint =>
      'Add personal reasons below to see them here each morning.';

  @override
  String get eveningReviewTitle => 'Evening Review';

  @override
  String get eveningReviewClean => 'Clean';

  @override
  String get eveningReviewLapse => 'Lapse';

  @override
  String get eveningReviewEasy => 'Easy';

  @override
  String get eveningReviewHard => 'Hard';

  @override
  String get eveningReviewNoteHint => 'Optional note about today...';

  @override
  String get eveningReviewSaved =>
      'Evening review saved. Total progress stays intact.';

  @override
  String eveningReviewLoggedStatus(String outcome, String difficulty) {
    return 'Logged today: $outcome • $difficulty';
  }

  @override
  String get sosButtonLabel => 'SOS';

  @override
  String get sosBannerTitle => 'Need a calm reset right now?';

  @override
  String get sosBannerSubtitle =>
      '60s box breathing followed by a Rescue Task. Works 100% offline.';

  @override
  String get sosStartButton => 'Start 60s SOS';

  @override
  String get sosBreathingTitle => '60-Second Box Breathing';

  @override
  String get sosInhale => 'Breathe in';

  @override
  String get sosHold => 'Hold';

  @override
  String get sosExhale => 'Breathe out';

  @override
  String get sosSkipToAction => 'Skip to Rescue Task';

  @override
  String get sosNextDoInstead => 'Pick a Rescue Task';

  @override
  String get sosTriggerNoteHint => 'Optional: what triggered this urge?';

  @override
  String get sosLogUrgeDone => 'Log Urge & Finish';

  @override
  String get sosUrgeLoggedToast =>
      'Urge logged calmly. You got through that wave.';

  @override
  String sosUrgesLoggedCount(int count) {
    return '$count urges logged';
  }

  @override
  String get doInsteadTitle => 'Rescue Tasks';

  @override
  String get reasonsTitle => 'My Reasons';

  @override
  String get reasonsAddButton => 'Add Reason';

  @override
  String get reasonsFieldHint => 'Why this matters to you...';

  @override
  String get reasonsEmptyHint =>
      'Add up to 3+ personal reasons. Your top 3 appear in your Morning Pledge and SOS.';

  @override
  String get quotesTitle => 'Quotes Library';

  @override
  String get urgentHelpTitle => 'Need urgent help?';

  @override
  String get urgentHelpDisclaimer =>
      'Endriam is a self-help tool, not medical treatment. Reach out to your emergency contact or local helpline if you need immediate support.';

  @override
  String get urgentHelpContactLabel => 'Personal emergency contact';

  @override
  String get urgentHelpContactEmpty => 'No personal contact saved yet.';

  @override
  String get urgentHelpEditContact => 'Set Contact';

  @override
  String get urgentHelpNameLabel => 'Contact name';

  @override
  String get urgentHelpPhoneLabel => 'Phone number';

  @override
  String get urgentHelpHelplines =>
      'Helplines: Sri Lanka National Mental Health 1926 • CCCline 1333 • Local emergency services';

  @override
  String get reminderDiscreetTitle => 'Endriam Check-In';

  @override
  String get reminderDiscreetBody =>
      'Take a quiet moment to review your plan for today.';

  @override
  String get pressBackToExit => 'Press back again to exit';

  @override
  String get emptyHistoryFriendly =>
      'Your progress will appear here as you log your days. Start with one small step today.';

  @override
  String get progressSubTabInsights => 'Insights';

  @override
  String get progressSubTabRiskRadar => 'Risk Radar';

  @override
  String get insightsEmptyTitle => 'Your progress story starts here';

  @override
  String get insightsEmptyBody =>
      'Log an evening review or tap any date on the calendar below to track clean days, streaks, and patterns.';

  @override
  String get insightsCurrentStreakLabel => 'Clean Streak';

  @override
  String get insightsBestStreakLabel => 'Best Streak';

  @override
  String get insightsCleanRatio30dLabel => '30-Day Clean Ratio';

  @override
  String insightsDaysUnit(int count) {
    return '${count}d';
  }

  @override
  String get insightsNoDataYet => 'No logs yet';

  @override
  String get dotCalendarTitle => 'Monthly Dot Calendar';

  @override
  String get dotCalendarSubtitle => 'Tap any day to log or edit its status.';

  @override
  String get dotCalendarLegendClean => 'Clean';

  @override
  String get dotCalendarLegendLapse => 'Lapse';

  @override
  String get dotCalendarLegendReset => 'Reset';

  @override
  String dotCalendarEditDayTitle(String date) {
    return 'Edit $date';
  }

  @override
  String get dotCalendarClearDay => 'Clear entry';

  @override
  String get simpleStatsTitle => 'Simple Statistics';

  @override
  String get simpleStatsSparseNote =>
      'Add a few more days of logs to reveal your patterns. Keep going at your own pace.';

  @override
  String get simpleStatsCleanDays => 'Clean Days';

  @override
  String get simpleStatsLapseDays => 'Minor Lapses';

  @override
  String get simpleStatsResetDays => 'Resets';

  @override
  String get simpleStatsUrgesLogged => 'Urges Logged';

  @override
  String get simpleStatsBreathingDone => 'Breathing Completed';

  @override
  String get simpleStatsPeakHour => 'Most Common Urge Time';

  @override
  String get savingsTitle => 'Savings Calculator';

  @override
  String get savingsSubtitle =>
      'Type any unit you care about (hours, coffees, LKR, USD, etc.).';

  @override
  String get savingsUnitLabel => 'Unit label';

  @override
  String get savingsUnitHint => 'e.g. hours, LKR, cups';

  @override
  String get savingsDailyRateLabel => 'Amount per clean day';

  @override
  String get savingsDailyRateHint => 'e.g. 2.5 or 500';

  @override
  String get savingsSaveConfig => 'Update Savings';

  @override
  String get savingsTotalSaved => 'Saved So Far';

  @override
  String get savingsMonthlyProjection => '30-Day Est.';

  @override
  String get savingsYearlyProjection => '1-Year Est.';

  @override
  String get savingsEmptyHint =>
      'Enter a unit and daily amount above to estimate what you have saved.';

  @override
  String get securitySectionTitle => 'Privacy & App Lock';

  @override
  String get securityPinLockTitle => 'PIN Lock';

  @override
  String get securityPinLockSubtitleEnabled =>
      'App requires a PIN when reopened';

  @override
  String get securityPinLockSubtitleDisabled =>
      'Protect your habits with a 4 to 6 digit PIN';

  @override
  String get securitySetPin => 'Set PIN';

  @override
  String get securityRemovePin => 'Remove PIN';

  @override
  String get securityBiometricTitle => 'Biometric Unlock';

  @override
  String get securityBiometricSubtitle =>
      'Use fingerprint or face unlock alongside your PIN';

  @override
  String get securityHideRecentAppsTitle => 'Hide in Recent Apps';

  @override
  String get securityHideRecentAppsSubtitle =>
      'Blur or blank Endriam in Android recent apps and block screenshots';

  @override
  String get securityPinDialogTitle => 'Set App PIN';

  @override
  String get securityPinEnterHint => 'Enter 4 to 6 digits';

  @override
  String get securityPinConfirmHint => 'Confirm PIN';

  @override
  String get securityPinMismatchError => 'PINs do not match';

  @override
  String get securityPinInvalidError => 'PIN must be 4 to 6 digits';

  @override
  String get securityLockScreenTitle => 'Endriam is Locked';

  @override
  String get securityLockScreenSubtitle => 'Enter your PIN to continue';

  @override
  String get securityUnlockButton => 'Unlock';

  @override
  String get securityUseBiometricButton => 'Use Biometrics';

  @override
  String get securityWrongPinError => 'Incorrect PIN. Try again.';

  @override
  String get widgetSectionTitle => 'Discreet Home-Screen Widget';

  @override
  String get widgetSectionSubtitle =>
      'Shows only generic daily progress and streak count. Never reveals habit names.';

  @override
  String get widgetSyncNow => 'Refresh Widget';

  @override
  String get supportSubTabDoInstead => 'Rescue Tasks & Quotes';

  @override
  String get sosDescription =>
      '60-second box breathing (4-4-4-4), then a calm Rescue Task.';

  @override
  String get settingsRecoveryModeTitle => 'Recovery Tools (Optional)';

  @override
  String get settingsRecoveryModeSubtitle =>
      'Enable SOS breathing, Quit Timers, Morning Pledge, Evening Review, and Reasons';

  @override
  String get actionAddHabit => 'Add Habit';

  @override
  String get actionAddDaily => 'Add Daily';

  @override
  String get actionAddTodo => 'Add To-Do';
}
