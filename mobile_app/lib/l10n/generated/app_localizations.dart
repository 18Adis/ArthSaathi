import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_gu.dart';
import 'app_localizations_hi.dart';
import 'app_localizations_ml.dart';
import 'app_localizations_mr.dart';
import 'app_localizations_ta.dart';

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
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('gu'),
    Locale('hi'),
    Locale('ml'),
    Locale('mr'),
    Locale('ta'),
  ];

  /// No description provided for @helpHeading.
  ///
  /// In en, this message translates to:
  /// **'How can we help?'**
  String get helpHeading;

  /// No description provided for @assistantHeading.
  ///
  /// In en, this message translates to:
  /// **'Ask a question. We\'ll listen.'**
  String get assistantHeading;

  /// No description provided for @assistantSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Talk in the language you are comfortable with.'**
  String get assistantSubtitle;

  /// No description provided for @startChat.
  ///
  /// In en, this message translates to:
  /// **'Start Chat'**
  String get startChat;

  /// No description provided for @exploreServices.
  ///
  /// In en, this message translates to:
  /// **'Explore services'**
  String get exploreServices;

  /// No description provided for @fraudGuard.
  ///
  /// In en, this message translates to:
  /// **'Fraud Guard'**
  String get fraudGuard;

  /// No description provided for @governmentSchemes.
  ///
  /// In en, this message translates to:
  /// **'Government Schemes'**
  String get governmentSchemes;

  /// No description provided for @budgetPlanner.
  ///
  /// In en, this message translates to:
  /// **'Budget Planner'**
  String get budgetPlanner;

  /// No description provided for @dailyLearning.
  ///
  /// In en, this message translates to:
  /// **'Daily Learning'**
  String get dailyLearning;

  /// No description provided for @changeLanguage.
  ///
  /// In en, this message translates to:
  /// **'Change language'**
  String get changeLanguage;

  /// No description provided for @saveLanguageError.
  ///
  /// In en, this message translates to:
  /// **'Unable to save language.'**
  String get saveLanguageError;

  /// No description provided for @chatTitle.
  ///
  /// In en, this message translates to:
  /// **'Arth Saathi Assistant'**
  String get chatTitle;

  /// No description provided for @chatGreeting.
  ///
  /// In en, this message translates to:
  /// **'Hello! How can I help you with your finances?'**
  String get chatGreeting;

  /// No description provided for @askQuestion.
  ///
  /// In en, this message translates to:
  /// **'Ask a financial question...'**
  String get askQuestion;

  /// No description provided for @listen.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get listen;

  /// No description provided for @stopAudio.
  ///
  /// In en, this message translates to:
  /// **'Stop audio'**
  String get stopAudio;

  /// No description provided for @officialSources.
  ///
  /// In en, this message translates to:
  /// **'Official sources'**
  String get officialSources;

  /// No description provided for @recordQuestion.
  ///
  /// In en, this message translates to:
  /// **'Record voice question'**
  String get recordQuestion;

  /// No description provided for @stopRecording.
  ///
  /// In en, this message translates to:
  /// **'Stop recording'**
  String get stopRecording;

  /// No description provided for @recordingStatus.
  ///
  /// In en, this message translates to:
  /// **'Recording... Tap stop when finished'**
  String get recordingStatus;

  /// No description provided for @processingVoice.
  ///
  /// In en, this message translates to:
  /// **'Processing voice...'**
  String get processingVoice;

  /// No description provided for @sendMessage.
  ///
  /// In en, this message translates to:
  /// **'Send message'**
  String get sendMessage;

  /// No description provided for @microphonePermission.
  ///
  /// In en, this message translates to:
  /// **'Please allow microphone access.'**
  String get microphonePermission;

  /// No description provided for @recordingStartError.
  ///
  /// In en, this message translates to:
  /// **'Unable to start microphone recording.'**
  String get recordingStartError;

  /// No description provided for @recordingEmpty.
  ///
  /// In en, this message translates to:
  /// **'No usable audio recorded. Please try again.'**
  String get recordingEmpty;

  /// No description provided for @speechRecognitionError.
  ///
  /// In en, this message translates to:
  /// **'Speech recognition failed. Please try again.'**
  String get speechRecognitionError;

  /// No description provided for @speechPlaybackError.
  ///
  /// In en, this message translates to:
  /// **'Unable to play audio. Tap Listen to retry.'**
  String get speechPlaybackError;

  /// No description provided for @shortenQuestion.
  ///
  /// In en, this message translates to:
  /// **'Please shorten your question.'**
  String get shortenQuestion;

  /// No description provided for @chatConnectionError.
  ///
  /// In en, this message translates to:
  /// **'Unable to connect. Please try again.'**
  String get chatConnectionError;

  /// No description provided for @sourceOpenError.
  ///
  /// In en, this message translates to:
  /// **'Unable to open source document.'**
  String get sourceOpenError;

  /// No description provided for @recordingPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Voice recordings are sent to Sarvam AI for transcription.'**
  String get recordingPrivacy;

  /// No description provided for @pageLabel.
  ///
  /// In en, this message translates to:
  /// **'Page'**
  String get pageLabel;

  /// No description provided for @fraudHeading.
  ///
  /// In en, this message translates to:
  /// **'Check before you trust'**
  String get fraudHeading;

  /// No description provided for @fraudPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Remove OTPs, passwords and account numbers before submitting.'**
  String get fraudPrivacy;

  /// No description provided for @fraudHint.
  ///
  /// In en, this message translates to:
  /// **'Paste suspicious message here...'**
  String get fraudHint;

  /// No description provided for @fraudAnalyze.
  ///
  /// In en, this message translates to:
  /// **'Analyze Message'**
  String get fraudAnalyze;

  /// No description provided for @fraudAnalyzing.
  ///
  /// In en, this message translates to:
  /// **'Analyzing...'**
  String get fraudAnalyzing;

  /// No description provided for @fraudHighRisk.
  ///
  /// In en, this message translates to:
  /// **'High-risk indicators'**
  String get fraudHighRisk;

  /// No description provided for @fraudCaution.
  ///
  /// In en, this message translates to:
  /// **'Proceed with caution'**
  String get fraudCaution;

  /// No description provided for @fraudUnverified.
  ///
  /// In en, this message translates to:
  /// **'Unverified message'**
  String get fraudUnverified;

  /// No description provided for @fraudIndicators.
  ///
  /// In en, this message translates to:
  /// **'Detected indicators'**
  String get fraudIndicators;

  /// No description provided for @fraudActions.
  ///
  /// In en, this message translates to:
  /// **'Recommended actions'**
  String get fraudActions;

  /// No description provided for @fraudPortal.
  ///
  /// In en, this message translates to:
  /// **'Official Reporting Portal'**
  String get fraudPortal;

  /// No description provided for @fraudHelpline.
  ///
  /// In en, this message translates to:
  /// **'Cyberfraud helpline: 1930'**
  String get fraudHelpline;

  /// No description provided for @fraudError.
  ///
  /// In en, this message translates to:
  /// **'Unable to analyze message.'**
  String get fraudError;

  /// No description provided for @fraudEnglishOnly.
  ///
  /// In en, this message translates to:
  /// **'This initial screening supports English messages only.'**
  String get fraudEnglishOnly;

  /// No description provided for @budgetHero.
  ///
  /// In en, this message translates to:
  /// **'Take control of your money'**
  String get budgetHero;

  /// No description provided for @budgetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Understand your spending and plan your savings.'**
  String get budgetSubtitle;

  /// No description provided for @budgetIncome.
  ///
  /// In en, this message translates to:
  /// **'Monthly take-home income'**
  String get budgetIncome;

  /// No description provided for @budgetEssentials.
  ///
  /// In en, this message translates to:
  /// **'Essential expenses'**
  String get budgetEssentials;

  /// No description provided for @budgetDiscretionary.
  ///
  /// In en, this message translates to:
  /// **'Discretionary expenses'**
  String get budgetDiscretionary;

  /// No description provided for @budgetDebtInput.
  ///
  /// In en, this message translates to:
  /// **'EMI and debt payments'**
  String get budgetDebtInput;

  /// No description provided for @budgetGoalInput.
  ///
  /// In en, this message translates to:
  /// **'Monthly savings target (optional)'**
  String get budgetGoalInput;

  /// No description provided for @budgetCalculate.
  ///
  /// In en, this message translates to:
  /// **'Calculate Budget'**
  String get budgetCalculate;

  /// No description provided for @budgetCalculating.
  ///
  /// In en, this message translates to:
  /// **'Calculating...'**
  String get budgetCalculating;

  /// No description provided for @budgetSummary.
  ///
  /// In en, this message translates to:
  /// **'Monthly Budget Summary'**
  String get budgetSummary;

  /// No description provided for @budgetMonthlyIncome.
  ///
  /// In en, this message translates to:
  /// **'Monthly income'**
  String get budgetMonthlyIncome;

  /// No description provided for @budgetTotalExpenses.
  ///
  /// In en, this message translates to:
  /// **'Total expenses'**
  String get budgetTotalExpenses;

  /// No description provided for @budgetShortfall.
  ///
  /// In en, this message translates to:
  /// **'Monthly shortfall'**
  String get budgetShortfall;

  /// No description provided for @budgetBalance.
  ///
  /// In en, this message translates to:
  /// **'Remaining balance'**
  String get budgetBalance;

  /// No description provided for @budgetBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Expense Breakdown'**
  String get budgetBreakdown;

  /// No description provided for @budgetDebt.
  ///
  /// In en, this message translates to:
  /// **'Debt payments'**
  String get budgetDebt;

  /// No description provided for @budgetGoal.
  ///
  /// In en, this message translates to:
  /// **'Savings Goal'**
  String get budgetGoal;

  /// No description provided for @budgetTarget.
  ///
  /// In en, this message translates to:
  /// **'Savings target'**
  String get budgetTarget;

  /// No description provided for @budgetPossible.
  ///
  /// In en, this message translates to:
  /// **'Potential planned savings'**
  String get budgetPossible;

  /// No description provided for @budgetGap.
  ///
  /// In en, this message translates to:
  /// **'Savings target shortfall'**
  String get budgetGap;

  /// No description provided for @budgetUnallocated.
  ///
  /// In en, this message translates to:
  /// **'Unallocated surplus'**
  String get budgetUnallocated;

  /// No description provided for @budgetFits.
  ///
  /// In en, this message translates to:
  /// **'Your target fits the calculated budget.'**
  String get budgetFits;

  /// No description provided for @budgetExceeds.
  ///
  /// In en, this message translates to:
  /// **'Your target exceeds the available surplus.'**
  String get budgetExceeds;

  /// No description provided for @budgetNoTarget.
  ///
  /// In en, this message translates to:
  /// **'No savings target entered.'**
  String get budgetNoTarget;

  /// No description provided for @budgetInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid amount in whole rupees'**
  String get budgetInvalid;

  /// No description provided for @budgetSurplus.
  ///
  /// In en, this message translates to:
  /// **'Surplus'**
  String get budgetSurplus;

  /// No description provided for @budgetDeficit.
  ///
  /// In en, this message translates to:
  /// **'Deficit'**
  String get budgetDeficit;

  /// No description provided for @budgetBreakEven.
  ///
  /// In en, this message translates to:
  /// **'Break-even'**
  String get budgetBreakEven;

  /// No description provided for @budgetDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'This calculation is based on the monthly figures provided by the user.'**
  String get budgetDisclaimer;

  /// No description provided for @schemeHero.
  ///
  /// In en, this message translates to:
  /// **'Discover government schemes'**
  String get schemeHero;

  /// No description provided for @schemeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Find schemes based on your profile.'**
  String get schemeSubtitle;

  /// No description provided for @schemeProfile.
  ///
  /// In en, this message translates to:
  /// **'Tell us about yourself'**
  String get schemeProfile;

  /// No description provided for @schemeAge.
  ///
  /// In en, this message translates to:
  /// **'Age (optional)'**
  String get schemeAge;

  /// No description provided for @schemeAgeError.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid age'**
  String get schemeAgeError;

  /// No description provided for @schemeLand.
  ///
  /// In en, this message translates to:
  /// **'Family owns cultivable farmland?'**
  String get schemeLand;

  /// No description provided for @schemeBank.
  ///
  /// In en, this message translates to:
  /// **'Participating bank or post office account?'**
  String get schemeBank;

  /// No description provided for @schemeBpl.
  ///
  /// In en, this message translates to:
  /// **'Belong to the BPL category?'**
  String get schemeBpl;

  /// No description provided for @schemeCitizen.
  ///
  /// In en, this message translates to:
  /// **'Indian citizen?'**
  String get schemeCitizen;

  /// No description provided for @schemeYes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get schemeYes;

  /// No description provided for @schemeNo.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get schemeNo;

  /// No description provided for @schemeUnknown.
  ///
  /// In en, this message translates to:
  /// **'Not sure'**
  String get schemeUnknown;

  /// No description provided for @schemeFind.
  ///
  /// In en, this message translates to:
  /// **'Find Schemes'**
  String get schemeFind;

  /// No description provided for @schemeSearching.
  ///
  /// In en, this message translates to:
  /// **'Searching...'**
  String get schemeSearching;

  /// No description provided for @schemeMatch.
  ///
  /// In en, this message translates to:
  /// **'Matches basic criteria'**
  String get schemeMatch;

  /// No description provided for @schemeMissing.
  ///
  /// In en, this message translates to:
  /// **'More information needed'**
  String get schemeMissing;

  /// No description provided for @schemeNoMatch.
  ///
  /// In en, this message translates to:
  /// **'Does not match basic criteria'**
  String get schemeNoMatch;

  /// No description provided for @schemeBenefits.
  ///
  /// In en, this message translates to:
  /// **'Benefits'**
  String get schemeBenefits;

  /// No description provided for @schemePremium.
  ///
  /// In en, this message translates to:
  /// **'Premium'**
  String get schemePremium;

  /// No description provided for @schemeChecks.
  ///
  /// In en, this message translates to:
  /// **'Eligibility checks'**
  String get schemeChecks;

  /// No description provided for @schemeWebsite.
  ///
  /// In en, this message translates to:
  /// **'Official website'**
  String get schemeWebsite;

  /// No description provided for @schemeWebError.
  ///
  /// In en, this message translates to:
  /// **'Unable to open the official website.'**
  String get schemeWebError;

  /// No description provided for @schemeCount.
  ///
  /// In en, this message translates to:
  /// **'Potential matches'**
  String get schemeCount;

  /// No description provided for @schemePassed.
  ///
  /// In en, this message translates to:
  /// **'Passed'**
  String get schemePassed;

  /// No description provided for @schemeFailed.
  ///
  /// In en, this message translates to:
  /// **'Not met'**
  String get schemeFailed;

  /// No description provided for @schemeUnknownCheck.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get schemeUnknownCheck;

  /// No description provided for @schemeDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'These results are preliminary screening matches, not official eligibility confirmation or approval.'**
  String get schemeDisclaimer;

  /// No description provided for @learningToday.
  ///
  /// In en, this message translates to:
  /// **'Today\'s lesson'**
  String get learningToday;

  /// No description provided for @learningFinancial.
  ///
  /// In en, this message translates to:
  /// **'Financial lesson'**
  String get learningFinancial;

  /// No description provided for @learningMinutes.
  ///
  /// In en, this message translates to:
  /// **'min read'**
  String get learningMinutes;

  /// No description provided for @learningExample.
  ///
  /// In en, this message translates to:
  /// **'Practical Example'**
  String get learningExample;

  /// No description provided for @learningQuiz.
  ///
  /// In en, this message translates to:
  /// **'Quick Quiz'**
  String get learningQuiz;

  /// No description provided for @learningChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking...'**
  String get learningChecking;

  /// No description provided for @learningCheck.
  ///
  /// In en, this message translates to:
  /// **'Check Answer'**
  String get learningCheck;

  /// No description provided for @learningCorrect.
  ///
  /// In en, this message translates to:
  /// **'Correct! Well done.'**
  String get learningCorrect;

  /// No description provided for @learningIncorrect.
  ///
  /// In en, this message translates to:
  /// **'Not quite. Keep learning!'**
  String get learningIncorrect;

  /// No description provided for @learningCorrectAnswer.
  ///
  /// In en, this message translates to:
  /// **'Correct answer'**
  String get learningCorrectAnswer;

  /// No description provided for @learningExplore.
  ///
  /// In en, this message translates to:
  /// **'Explore all lessons'**
  String get learningExplore;

  /// No description provided for @learningAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available lessons'**
  String get learningAvailable;

  /// No description provided for @learningReload.
  ///
  /// In en, this message translates to:
  /// **'Reload daily lesson'**
  String get learningReload;

  /// No description provided for @learningNone.
  ///
  /// In en, this message translates to:
  /// **'No lesson available'**
  String get learningNone;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save Preferences'**
  String get commonSave;

  /// No description provided for @commonSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving...'**
  String get commonSaving;

  /// No description provided for @onboardWelcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Arth Saathi'**
  String get onboardWelcome;

  /// No description provided for @onboardLanguage.
  ///
  /// In en, this message translates to:
  /// **'Choose your language'**
  String get onboardLanguage;

  /// No description provided for @onboardSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Understand money, stay safe and build your financial confidence.'**
  String get onboardSubtitle;

  /// No description provided for @onboardStart.
  ///
  /// In en, this message translates to:
  /// **'Get Started'**
  String get onboardStart;

  /// No description provided for @onboardContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get onboardContinue;

  /// No description provided for @accessTitle.
  ///
  /// In en, this message translates to:
  /// **'Accessibility'**
  String get accessTitle;

  /// No description provided for @accessHeading.
  ///
  /// In en, this message translates to:
  /// **'Make it yours'**
  String get accessHeading;

  /// No description provided for @accessSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose the features that work best for you.'**
  String get accessSubtitle;

  /// No description provided for @accessLarge.
  ///
  /// In en, this message translates to:
  /// **'Larger text'**
  String get accessLarge;

  /// No description provided for @accessLargeHint.
  ///
  /// In en, this message translates to:
  /// **'Increase the text size'**
  String get accessLargeHint;

  /// No description provided for @accessContrast.
  ///
  /// In en, this message translates to:
  /// **'High contrast'**
  String get accessContrast;

  /// No description provided for @accessContrastHint.
  ///
  /// In en, this message translates to:
  /// **'Improve screen visibility'**
  String get accessContrastHint;

  /// No description provided for @accessVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice responses'**
  String get accessVoice;

  /// No description provided for @accessVoiceHint.
  ///
  /// In en, this message translates to:
  /// **'Read chatbot answers aloud'**
  String get accessVoiceHint;

  /// No description provided for @accessSimple.
  ///
  /// In en, this message translates to:
  /// **'Simple language'**
  String get accessSimple;

  /// No description provided for @accessSimpleHint.
  ///
  /// In en, this message translates to:
  /// **'Use easy-to-understand explanations'**
  String get accessSimpleHint;

  /// No description provided for @contentNotice.
  ///
  /// In en, this message translates to:
  /// **'Some detailed content is currently available in English.'**
  String get contentNotice;

  /// No description provided for @fraudReasonCredentials.
  ///
  /// In en, this message translates to:
  /// **'The message requests sensitive credentials.'**
  String get fraudReasonCredentials;

  /// No description provided for @fraudReasonAdvance.
  ///
  /// In en, this message translates to:
  /// **'An upfront payment is requested to release a loan.'**
  String get fraudReasonAdvance;

  /// No description provided for @fraudReasonGuarantee.
  ///
  /// In en, this message translates to:
  /// **'The loan offer promises unusually easy approval.'**
  String get fraudReasonGuarantee;

  /// No description provided for @fraudReasonUrgent.
  ///
  /// In en, this message translates to:
  /// **'The message creates pressure to act quickly.'**
  String get fraudReasonUrgent;

  /// No description provided for @fraudReasonDownload.
  ///
  /// In en, this message translates to:
  /// **'The message requests a potentially unsafe download.'**
  String get fraudReasonDownload;

  /// No description provided for @fraudActionNoSecrets.
  ///
  /// In en, this message translates to:
  /// **'Never share OTPs, PINs or banking passwords.'**
  String get fraudActionNoSecrets;

  /// No description provided for @fraudActionLender.
  ///
  /// In en, this message translates to:
  /// **'Verify the lender through its official website.'**
  String get fraudActionLender;

  /// No description provided for @fraudActionLinks.
  ///
  /// In en, this message translates to:
  /// **'Avoid opening suspicious links or downloading unknown apps.'**
  String get fraudActionLinks;

  /// No description provided for @fraudActionBank.
  ///
  /// In en, this message translates to:
  /// **'If you have lost money, contact your bank promptly.'**
  String get fraudActionBank;

  /// No description provided for @fraudResultDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'This is an automated multilingual rule-based screening, not a definitive fraud determination. No lender or link has been independently verified. A message without matching indicators may still be unsafe.'**
  String get fraudResultDisclaimer;

  /// No description provided for @dataAgriculture.
  ///
  /// In en, this message translates to:
  /// **'Agriculture'**
  String get dataAgriculture;

  /// No description provided for @dataAccident.
  ///
  /// In en, this message translates to:
  /// **'Accident Insurance'**
  String get dataAccident;

  /// No description provided for @dataLife.
  ///
  /// In en, this message translates to:
  /// **'Life Insurance'**
  String get dataLife;

  /// No description provided for @dataSenior.
  ///
  /// In en, this message translates to:
  /// **'Senior Citizens'**
  String get dataSenior;

  /// No description provided for @dataMoney.
  ///
  /// In en, this message translates to:
  /// **'Money Management'**
  String get dataMoney;

  /// No description provided for @dataBanking.
  ///
  /// In en, this message translates to:
  /// **'Banking'**
  String get dataBanking;

  /// No description provided for @dataSavings.
  ///
  /// In en, this message translates to:
  /// **'Savings'**
  String get dataSavings;

  /// No description provided for @dataEconomics.
  ///
  /// In en, this message translates to:
  /// **'Economics'**
  String get dataEconomics;

  /// No description provided for @dataLoans.
  ///
  /// In en, this message translates to:
  /// **'Loans'**
  String get dataLoans;

  /// No description provided for @dataBudgetTitle.
  ///
  /// In en, this message translates to:
  /// **'What is a Budget?'**
  String get dataBudgetTitle;

  /// No description provided for @dataSimpleTitle.
  ///
  /// In en, this message translates to:
  /// **'Understanding Simple Interest'**
  String get dataSimpleTitle;

  /// No description provided for @dataCompoundTitle.
  ///
  /// In en, this message translates to:
  /// **'The Power of Compounding'**
  String get dataCompoundTitle;

  /// No description provided for @dataInflationTitle.
  ///
  /// In en, this message translates to:
  /// **'What is Inflation?'**
  String get dataInflationTitle;

  /// No description provided for @dataNeedsTitle.
  ///
  /// In en, this message translates to:
  /// **'Needs vs Wants'**
  String get dataNeedsTitle;

  /// No description provided for @dataSavingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Setting a Savings Goal'**
  String get dataSavingsTitle;

  /// No description provided for @dataLoanTitle.
  ///
  /// In en, this message translates to:
  /// **'Understanding Loan Repayment'**
  String get dataLoanTitle;

  /// No description provided for @dataLandCriterion.
  ///
  /// In en, this message translates to:
  /// **'Family owns cultivable land in official records.'**
  String get dataLandCriterion;

  /// No description provided for @dataAge70.
  ///
  /// In en, this message translates to:
  /// **'Age between 18 and 70 years.'**
  String get dataAge70;

  /// No description provided for @dataBankCriterion.
  ///
  /// In en, this message translates to:
  /// **'Has an account with a participating bank or post office.'**
  String get dataBankCriterion;

  /// No description provided for @dataAge50.
  ///
  /// In en, this message translates to:
  /// **'Age between 18 and 50 for new enrolment.'**
  String get dataAge50;

  /// No description provided for @dataAge60.
  ///
  /// In en, this message translates to:
  /// **'Age 60 years or above.'**
  String get dataAge60;

  /// No description provided for @dataBplCriterion.
  ///
  /// In en, this message translates to:
  /// **'Belongs to the Below Poverty Line category.'**
  String get dataBplCriterion;

  /// No description provided for @dataCitizenCriterion.
  ///
  /// In en, this message translates to:
  /// **'Citizen of India.'**
  String get dataCitizenCriterion;

  /// No description provided for @dataFarmDescription.
  ///
  /// In en, this message translates to:
  /// **'Income support for landholding farmer families.'**
  String get dataFarmDescription;

  /// No description provided for @dataFarmBenefit.
  ///
  /// In en, this message translates to:
  /// **'Rs. 6,000 per year in three instalments.'**
  String get dataFarmBenefit;

  /// No description provided for @dataFarmNote.
  ///
  /// In en, this message translates to:
  /// **'Exclusion categories and land records must be verified.'**
  String get dataFarmNote;

  /// No description provided for @dataFarmApply.
  ///
  /// In en, this message translates to:
  /// **'Use New Farmer Registration on the official portal.'**
  String get dataFarmApply;

  /// No description provided for @dataAccidentDescription.
  ///
  /// In en, this message translates to:
  /// **'Annual accident insurance scheme.'**
  String get dataAccidentDescription;

  /// No description provided for @dataAccidentBenefit.
  ///
  /// In en, this message translates to:
  /// **'Rs. 2 lakh for accidental death or total permanent disability; Rs. 1 lakh for covered partial disability.'**
  String get dataAccidentBenefit;

  /// No description provided for @dataAccidentPremium.
  ///
  /// In en, this message translates to:
  /// **'Rs. 20 per year.'**
  String get dataAccidentPremium;

  /// No description provided for @dataAccidentNote.
  ///
  /// In en, this message translates to:
  /// **'Enrolment requires consent and premium auto-debit.'**
  String get dataAccidentNote;

  /// No description provided for @dataBankApply.
  ///
  /// In en, this message translates to:
  /// **'Contact a participating bank or post office.'**
  String get dataBankApply;

  /// No description provided for @dataLifeDescription.
  ///
  /// In en, this message translates to:
  /// **'Renewable annual life insurance scheme.'**
  String get dataLifeDescription;

  /// No description provided for @dataLifeBenefit.
  ///
  /// In en, this message translates to:
  /// **'Rs. 2 lakh life insurance cover.'**
  String get dataLifeBenefit;

  /// No description provided for @dataLifePremium.
  ///
  /// In en, this message translates to:
  /// **'Standard annual premium of Rs. 436.'**
  String get dataLifePremium;

  /// No description provided for @dataLifeNote.
  ///
  /// In en, this message translates to:
  /// **'New enrolment, exact age calculation, waiting periods and renewal conditions must be verified.'**
  String get dataLifeNote;

  /// No description provided for @dataPensionDescription.
  ///
  /// In en, this message translates to:
  /// **'Pension assistance for eligible BPL senior citizens.'**
  String get dataPensionDescription;

  /// No description provided for @dataPensionBenefit.
  ///
  /// In en, this message translates to:
  /// **'Central assistance of Rs. 200 monthly for ages 60-79 and Rs. 500 monthly from age 80. State additions may vary.'**
  String get dataPensionBenefit;

  /// No description provided for @dataPensionNote.
  ///
  /// In en, this message translates to:
  /// **'BPL status and applicable government records must be verified.'**
  String get dataPensionNote;

  /// No description provided for @dataPensionApply.
  ///
  /// In en, this message translates to:
  /// **'Contact the local government office or check NSAP on UMANG.'**
  String get dataPensionApply;

  /// No description provided for @dataBudgetContent.
  ///
  /// In en, this message translates to:
  /// **'A budget is a plan for managing income and expenses. It helps you understand where your money goes.'**
  String get dataBudgetContent;

  /// No description provided for @dataBudgetExample.
  ///
  /// In en, this message translates to:
  /// **'If you earn Rs. 20,000 and spend Rs. 15,000, your remaining balance is Rs. 5,000.'**
  String get dataBudgetExample;

  /// No description provided for @dataBudgetQuestion.
  ///
  /// In en, this message translates to:
  /// **'What is the main purpose of a budget?'**
  String get dataBudgetQuestion;

  /// No description provided for @dataBudgetO1.
  ///
  /// In en, this message translates to:
  /// **'To increase spending'**
  String get dataBudgetO1;

  /// No description provided for @dataBudgetO2.
  ///
  /// In en, this message translates to:
  /// **'To manage income and expenses'**
  String get dataBudgetO2;

  /// No description provided for @dataBudgetO3.
  ///
  /// In en, this message translates to:
  /// **'To borrow more money'**
  String get dataBudgetO3;

  /// No description provided for @dataBudgetO4.
  ///
  /// In en, this message translates to:
  /// **'To avoid tracking expenses'**
  String get dataBudgetO4;

  /// No description provided for @dataBudgetExplanation.
  ///
  /// In en, this message translates to:
  /// **'A budget helps you understand and plan your income and expenses.'**
  String get dataBudgetExplanation;

  /// No description provided for @dataSimpleContent.
  ///
  /// In en, this message translates to:
  /// **'Simple interest is calculated on the original principal amount.'**
  String get dataSimpleContent;

  /// No description provided for @dataSimpleExample.
  ///
  /// In en, this message translates to:
  /// **'Rs. 1,000 at 10 percent simple interest per year earns Rs. 100 in one year.'**
  String get dataSimpleExample;

  /// No description provided for @dataSimpleQuestion.
  ///
  /// In en, this message translates to:
  /// **'What is one year of simple interest on Rs. 2,000 at 10 percent?'**
  String get dataSimpleQuestion;

  /// No description provided for @dataSimpleExplanation.
  ///
  /// In en, this message translates to:
  /// **'Simple interest = Principal x Rate x Time. 2000 x 0.10 x 1 = 200.'**
  String get dataSimpleExplanation;

  /// No description provided for @dataCompoundContent.
  ///
  /// In en, this message translates to:
  /// **'Compound interest is calculated on the principal and accumulated interest.'**
  String get dataCompoundContent;

  /// No description provided for @dataCompoundExample.
  ///
  /// In en, this message translates to:
  /// **'With annual compounding at 10 percent, Rs. 1,000 becomes Rs. 1,100 after one year and Rs. 1,210 after two years.'**
  String get dataCompoundExample;

  /// No description provided for @dataCompoundQuestion.
  ///
  /// In en, this message translates to:
  /// **'What does compound interest include?'**
  String get dataCompoundQuestion;

  /// No description provided for @dataCompoundO1.
  ///
  /// In en, this message translates to:
  /// **'Principal and accumulated interest'**
  String get dataCompoundO1;

  /// No description provided for @dataCompoundO2.
  ///
  /// In en, this message translates to:
  /// **'Only the original principal'**
  String get dataCompoundO2;

  /// No description provided for @dataCompoundO3.
  ///
  /// In en, this message translates to:
  /// **'Only transaction charges'**
  String get dataCompoundO3;

  /// No description provided for @dataCompoundO4.
  ///
  /// In en, this message translates to:
  /// **'No interest'**
  String get dataCompoundO4;

  /// No description provided for @dataCompoundExplanation.
  ///
  /// In en, this message translates to:
  /// **'Compounding adds previously earned interest to the amount used to calculate future interest.'**
  String get dataCompoundExplanation;

  /// No description provided for @dataInflationContent.
  ///
  /// In en, this message translates to:
  /// **'Inflation is a general increase in prices over time. It reduces the purchasing power of money.'**
  String get dataInflationContent;

  /// No description provided for @dataInflationExample.
  ///
  /// In en, this message translates to:
  /// **'If a product costs Rs. 100 today and Rs. 110 later, its price has increased by 10 percent.'**
  String get dataInflationExample;

  /// No description provided for @dataInflationQuestion.
  ///
  /// In en, this message translates to:
  /// **'What generally happens to purchasing power when prices rise and income stays unchanged?'**
  String get dataInflationQuestion;

  /// No description provided for @dataInflationO1.
  ///
  /// In en, this message translates to:
  /// **'It increases'**
  String get dataInflationO1;

  /// No description provided for @dataInflationO2.
  ///
  /// In en, this message translates to:
  /// **'It remains unchanged'**
  String get dataInflationO2;

  /// No description provided for @dataInflationO3.
  ///
  /// In en, this message translates to:
  /// **'It doubles'**
  String get dataInflationO3;

  /// No description provided for @dataInflationO4.
  ///
  /// In en, this message translates to:
  /// **'It decreases'**
  String get dataInflationO4;

  /// No description provided for @dataInflationExplanation.
  ///
  /// In en, this message translates to:
  /// **'When prices increase, the same amount of money generally buys fewer goods and services.'**
  String get dataInflationExplanation;

  /// No description provided for @dataNeedsContent.
  ///
  /// In en, this message translates to:
  /// **'Needs are essential expenses, while wants are optional expenses. Their classification can depend on individual circumstances.'**
  String get dataNeedsContent;

  /// No description provided for @dataNeedsExample.
  ///
  /// In en, this message translates to:
  /// **'Basic groceries are generally a need, while an optional entertainment subscription is usually a want.'**
  String get dataNeedsExample;

  /// No description provided for @dataNeedsQuestion.
  ///
  /// In en, this message translates to:
  /// **'Which is generally an essential expense?'**
  String get dataNeedsQuestion;

  /// No description provided for @dataNeedsO1.
  ///
  /// In en, this message translates to:
  /// **'Luxury accessories'**
  String get dataNeedsO1;

  /// No description provided for @dataNeedsO2.
  ///
  /// In en, this message translates to:
  /// **'Basic groceries'**
  String get dataNeedsO2;

  /// No description provided for @dataNeedsO3.
  ///
  /// In en, this message translates to:
  /// **'Optional streaming subscription'**
  String get dataNeedsO3;

  /// No description provided for @dataNeedsO4.
  ///
  /// In en, this message translates to:
  /// **'Designer clothing'**
  String get dataNeedsO4;

  /// No description provided for @dataNeedsExplanation.
  ///
  /// In en, this message translates to:
  /// **'Basic groceries support everyday nutritional needs.'**
  String get dataNeedsExplanation;

  /// No description provided for @dataSavingsContent.
  ///
  /// In en, this message translates to:
  /// **'A savings goal defines an amount you want to accumulate over a particular period.'**
  String get dataSavingsContent;

  /// No description provided for @dataSavingsExample.
  ///
  /// In en, this message translates to:
  /// **'A goal of Rs. 12,000 in 12 months requires Rs. 1,000 per month, ignoring interest.'**
  String get dataSavingsExample;

  /// No description provided for @dataSavingsQuestion.
  ///
  /// In en, this message translates to:
  /// **'How much must you save monthly to reach Rs. 6,000 in six months, ignoring interest?'**
  String get dataSavingsQuestion;

  /// No description provided for @dataSavingsExplanation.
  ///
  /// In en, this message translates to:
  /// **'Divide the savings goal by the number of months. 6000 / 6 = 1000.'**
  String get dataSavingsExplanation;

  /// No description provided for @dataLoanContent.
  ///
  /// In en, this message translates to:
  /// **'The total cost of borrowing can include interest and applicable fees in addition to the principal.'**
  String get dataLoanContent;

  /// No description provided for @dataLoanExample.
  ///
  /// In en, this message translates to:
  /// **'If you borrow Rs. 10,000 and make total payments of Rs. 12,000 with no separate fees, your borrowing cost is Rs. 2,000.'**
  String get dataLoanExample;

  /// No description provided for @dataLoanQuestion.
  ///
  /// In en, this message translates to:
  /// **'If you borrow Rs. 5,000 and repay Rs. 6,000 in total, what is the borrowing cost?'**
  String get dataLoanQuestion;

  /// No description provided for @dataLoanExplanation.
  ///
  /// In en, this message translates to:
  /// **'Borrowing cost is total repayment minus the principal in this simplified example.'**
  String get dataLoanExplanation;

  /// No description provided for @authAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get authAccount;

  /// No description provided for @authSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get authSignIn;

  /// No description provided for @authCreateAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get authCreateAccount;

  /// No description provided for @authName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get authName;

  /// No description provided for @authEmail.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get authEmail;

  /// No description provided for @authPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get authPassword;

  /// No description provided for @authConfirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get authConfirmPassword;

  /// No description provided for @authPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Use 12–128 characters.'**
  String get authPasswordHint;

  /// No description provided for @authShowPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get authShowPassword;

  /// No description provided for @authHidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get authHidePassword;

  /// No description provided for @authRequired.
  ///
  /// In en, this message translates to:
  /// **'This field is required.'**
  String get authRequired;

  /// No description provided for @authInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get authInvalidEmail;

  /// No description provided for @authMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match.'**
  String get authMismatch;

  /// No description provided for @authNameTooLong.
  ///
  /// In en, this message translates to:
  /// **'Use no more than 100 characters.'**
  String get authNameTooLong;

  /// No description provided for @authNewAccount.
  ///
  /// In en, this message translates to:
  /// **'New here? Create an account'**
  String get authNewAccount;

  /// No description provided for @authExistingAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Sign in'**
  String get authExistingAccount;

  /// No description provided for @authRegistered.
  ///
  /// In en, this message translates to:
  /// **'Account created. You can now sign in.'**
  String get authRegistered;

  /// No description provided for @authInvalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Email or password is incorrect.'**
  String get authInvalidCredentials;

  /// No description provided for @authRegisterError.
  ///
  /// In en, this message translates to:
  /// **'Unable to create account. Try signing in or check your details.'**
  String get authRegisterError;

  /// No description provided for @authRequestError.
  ///
  /// In en, this message translates to:
  /// **'Unable to complete the request. Please try again.'**
  String get authRequestError;

  /// No description provided for @authNetworkError.
  ///
  /// In en, this message translates to:
  /// **'Cannot connect. Check your internet or backend connection.'**
  String get authNetworkError;

  /// No description provided for @authSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get authSignOut;

  /// No description provided for @authSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Signed in'**
  String get authSignedIn;

  /// No description provided for @authGuestInfo.
  ///
  /// In en, this message translates to:
  /// **'Signing in is optional. You can return to the home screen anytime.'**
  String get authGuestInfo;

  /// No description provided for @authSessionInfo.
  ///
  /// In en, this message translates to:
  /// **'For now, sign in again when the session expires or the app restarts.'**
  String get authSessionInfo;

  /// No description provided for @authGoHome.
  ///
  /// In en, this message translates to:
  /// **'Return to home'**
  String get authGoHome;

  /// No description provided for @authProcessing.
  ///
  /// In en, this message translates to:
  /// **'Please wait…'**
  String get authProcessing;

  /// No description provided for @accountDataTitle.
  ///
  /// In en, this message translates to:
  /// **'Data and preferences'**
  String get accountDataTitle;

  /// No description provided for @accountSavedSettings.
  ///
  /// In en, this message translates to:
  /// **'Saved preferences'**
  String get accountSavedSettings;

  /// No description provided for @accountSaveDevice.
  ///
  /// In en, this message translates to:
  /// **'Save this device\'s settings'**
  String get accountSaveDevice;

  /// No description provided for @accountRestoreSettings.
  ///
  /// In en, this message translates to:
  /// **'Apply saved settings to this device'**
  String get accountRestoreSettings;

  /// No description provided for @accountSavedLanguage.
  ///
  /// In en, this message translates to:
  /// **'Saved language'**
  String get accountSavedLanguage;

  /// No description provided for @accountSaveChats.
  ///
  /// In en, this message translates to:
  /// **'Save future chat history'**
  String get accountSaveChats;

  /// No description provided for @accountConsent.
  ///
  /// In en, this message translates to:
  /// **'When enabled, future questions and answers are stored in your account. Never share passwords, OTPs, PINs or bank details. Turning this off does not delete old chats.'**
  String get accountConsent;

  /// No description provided for @accountHistory.
  ///
  /// In en, this message translates to:
  /// **'Saved conversations'**
  String get accountHistory;

  /// No description provided for @accountNoHistory.
  ///
  /// In en, this message translates to:
  /// **'No saved conversations.'**
  String get accountNoHistory;

  /// No description provided for @accountConversation.
  ///
  /// In en, this message translates to:
  /// **'Conversation'**
  String get accountConversation;

  /// No description provided for @accountClearHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear all saved conversations'**
  String get accountClearHistory;

  /// No description provided for @accountClearWarning.
  ///
  /// In en, this message translates to:
  /// **'Delete all saved conversations from your account? This cannot be undone.'**
  String get accountClearWarning;

  /// No description provided for @accountCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get accountCancel;

  /// No description provided for @accountDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get accountDelete;

  /// No description provided for @accountProgress.
  ///
  /// In en, this message translates to:
  /// **'Learning progress'**
  String get accountProgress;

  /// No description provided for @accountCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get accountCompleted;

  /// No description provided for @accountNotCompleted.
  ///
  /// In en, this message translates to:
  /// **'Not completed'**
  String get accountNotCompleted;

  /// No description provided for @accountAttempts.
  ///
  /// In en, this message translates to:
  /// **'Attempts'**
  String get accountAttempts;

  /// No description provided for @accountLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get accountLoadMore;

  /// No description provided for @accountSaved.
  ///
  /// In en, this message translates to:
  /// **'Settings saved.'**
  String get accountSaved;

  /// No description provided for @accountApplied.
  ///
  /// In en, this message translates to:
  /// **'Saved settings applied.'**
  String get accountApplied;

  /// No description provided for @accountSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your session expired. Please sign in again.'**
  String get accountSessionExpired;

  /// No description provided for @accountHistoryNotSaved.
  ///
  /// In en, this message translates to:
  /// **'The answer is available, but chat history could not be saved.'**
  String get accountHistoryNotSaved;

  /// No description provided for @accountProgressNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Your answer was checked, but progress could not be saved.'**
  String get accountProgressNotSaved;

  /// No description provided for @accountYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get accountYou;

  /// No description provided for @accountAssistant.
  ///
  /// In en, this message translates to:
  /// **'Assistant'**
  String get accountAssistant;

  /// No description provided for @accountOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get accountOn;

  /// No description provided for @accountOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get accountOff;

  /// No description provided for @fraudSupportedLanguages.
  ///
  /// In en, this message translates to:
  /// **'Limited rule-based screening in English, Hindi, Gujarati, Marathi, Tamil and Malayalam. Unfamiliar wording may be missed.'**
  String get fraudSupportedLanguages;

  /// No description provided for @fraudNoIndicators.
  ///
  /// In en, this message translates to:
  /// **'No matching indicator was found. This does not mean the message is safe.'**
  String get fraudNoIndicators;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'en',
    'gu',
    'hi',
    'ml',
    'mr',
    'ta',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'gu':
      return AppLocalizationsGu();
    case 'hi':
      return AppLocalizationsHi();
    case 'ml':
      return AppLocalizationsMl();
    case 'mr':
      return AppLocalizationsMr();
    case 'ta':
      return AppLocalizationsTa();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
