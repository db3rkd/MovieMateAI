import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_hi.dart';
import 'app_localizations_it.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_ko.dart';
import 'app_localizations_pt.dart';
import 'app_localizations_tr.dart';
import 'app_localizations_zh.dart';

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
    Locale('es'),
    Locale('fr'),
    Locale('hi'),
    Locale('it'),
    Locale('ja'),
    Locale('ko'),
    Locale('pt'),
    Locale('tr'),
    Locale('zh'),
  ];

  /// No description provided for @movies.
  ///
  /// In en, this message translates to:
  /// **'Movies'**
  String get movies;

  /// No description provided for @tvSeries.
  ///
  /// In en, this message translates to:
  /// **'TV Series'**
  String get tvSeries;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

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

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming Soon'**
  String get comingSoon;

  /// No description provided for @dontMissHype.
  ///
  /// In en, this message translates to:
  /// **'Don\'t miss the hype.'**
  String get dontMissHype;

  /// No description provided for @noUpcoming.
  ///
  /// In en, this message translates to:
  /// **'No upcoming releases found.'**
  String get noUpcoming;

  /// No description provided for @exploreByMood.
  ///
  /// In en, this message translates to:
  /// **'Explore by Mood'**
  String get exploreByMood;

  /// No description provided for @howFeeling.
  ///
  /// In en, this message translates to:
  /// **'How are you feeling today?'**
  String get howFeeling;

  /// No description provided for @filters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get filters;

  /// No description provided for @year.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get year;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @minRating.
  ///
  /// In en, this message translates to:
  /// **'Min Rating'**
  String get minRating;

  /// No description provided for @findMovies.
  ///
  /// In en, this message translates to:
  /// **'Find Movies'**
  String get findMovies;

  /// No description provided for @findTvShows.
  ///
  /// In en, this message translates to:
  /// **'Find TV Shows'**
  String get findTvShows;

  /// No description provided for @moodEnergy.
  ///
  /// In en, this message translates to:
  /// **'Energy'**
  String get moodEnergy;

  /// No description provided for @moodCalm.
  ///
  /// In en, this message translates to:
  /// **'Calm'**
  String get moodCalm;

  /// No description provided for @moodCuriosity.
  ///
  /// In en, this message translates to:
  /// **'Curiosity'**
  String get moodCuriosity;

  /// No description provided for @moodComfort.
  ///
  /// In en, this message translates to:
  /// **'Comfort'**
  String get moodComfort;

  /// No description provided for @vibeSearch.
  ///
  /// In en, this message translates to:
  /// **'Vibe Search'**
  String get vibeSearch;

  /// No description provided for @describeMood.
  ///
  /// In en, this message translates to:
  /// **'Describe the mood, plot, or feeling you want...'**
  String get describeMood;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Underdog sports movie...'**
  String get searchHint;

  /// No description provided for @searchMovies.
  ///
  /// In en, this message translates to:
  /// **'Search Movies'**
  String get searchMovies;

  /// No description provided for @searchTv.
  ///
  /// In en, this message translates to:
  /// **'Search TV'**
  String get searchTv;

  /// No description provided for @myLibrary.
  ///
  /// In en, this message translates to:
  /// **'My Library'**
  String get myLibrary;

  /// No description provided for @watchlist.
  ///
  /// In en, this message translates to:
  /// **'Watchlist'**
  String get watchlist;

  /// No description provided for @reminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get reminders;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @general.
  ///
  /// In en, this message translates to:
  /// **'GENERAL'**
  String get general;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicy;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'ACCOUNT'**
  String get account;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get logout;

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete Account'**
  String get deleteAccount;

  /// No description provided for @userId.
  ///
  /// In en, this message translates to:
  /// **'User ID'**
  String get userId;

  /// No description provided for @darkMode.
  ///
  /// In en, this message translates to:
  /// **'Dark Mode'**
  String get darkMode;

  /// No description provided for @selectLanguage.
  ///
  /// In en, this message translates to:
  /// **'Select Language'**
  String get selectLanguage;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @noResults.
  ///
  /// In en, this message translates to:
  /// **'No results found'**
  String get noResults;

  /// No description provided for @watchlistEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your watchlist is empty'**
  String get watchlistEmpty;

  /// No description provided for @remindersEmpty.
  ///
  /// In en, this message translates to:
  /// **'No reminders set'**
  String get remindersEmpty;

  /// No description provided for @historyEmpty.
  ///
  /// In en, this message translates to:
  /// **'No history yet'**
  String get historyEmpty;

  /// No description provided for @subMoodAggressive.
  ///
  /// In en, this message translates to:
  /// **'Aggressive Discharge'**
  String get subMoodAggressive;

  /// No description provided for @subMoodInspiring.
  ///
  /// In en, this message translates to:
  /// **'Inspiring Enthusiasm'**
  String get subMoodInspiring;

  /// No description provided for @subMoodAdventure.
  ///
  /// In en, this message translates to:
  /// **'Fun Adventure'**
  String get subMoodAdventure;

  /// No description provided for @subMoodEscape.
  ///
  /// In en, this message translates to:
  /// **'Mind-Clearing Escape'**
  String get subMoodEscape;

  /// No description provided for @subMoodMelancholy.
  ///
  /// In en, this message translates to:
  /// **'Soothing Melancholy'**
  String get subMoodMelancholy;

  /// No description provided for @subMoodKnowledge.
  ///
  /// In en, this message translates to:
  /// **'Knowledge & Perspective'**
  String get subMoodKnowledge;

  /// No description provided for @subMoodPhilosophical.
  ///
  /// In en, this message translates to:
  /// **'Philosophical Journey'**
  String get subMoodPhilosophical;

  /// No description provided for @subMoodEmpathy.
  ///
  /// In en, this message translates to:
  /// **'Emotional Empathy'**
  String get subMoodEmpathy;

  /// No description provided for @vibeFeelGood.
  ///
  /// In en, this message translates to:
  /// **'😂 Feel-Good'**
  String get vibeFeelGood;

  /// No description provided for @vibeFeelGoodDesc.
  ///
  /// In en, this message translates to:
  /// **'A heartwarming comedy with a happy ending, uplifting themes, and positive character growth.'**
  String get vibeFeelGoodDesc;

  /// No description provided for @vibeDarkMystery.
  ///
  /// In en, this message translates to:
  /// **'🕵️ Dark Mystery'**
  String get vibeDarkMystery;

  /// No description provided for @vibeDarkMysteryDesc.
  ///
  /// In en, this message translates to:
  /// **'A dark, suspenseful detective story with a mind-bending plot twist and noir atmosphere.'**
  String get vibeDarkMysteryDesc;

  /// No description provided for @vibeSciFi.
  ///
  /// In en, this message translates to:
  /// **'🚀 Sci-Fi Trip'**
  String get vibeSciFi;

  /// No description provided for @vibeSciFiDesc.
  ///
  /// In en, this message translates to:
  /// **'A futuristic science fiction adventure set in space with advanced technology and mind-blowing concepts.'**
  String get vibeSciFiDesc;

  /// No description provided for @vibeTearjerker.
  ///
  /// In en, this message translates to:
  /// **'💔 Tearjerker'**
  String get vibeTearjerker;

  /// No description provided for @vibeTearjerkerDesc.
  ///
  /// In en, this message translates to:
  /// **'A sad, emotional drama that makes you cry, dealing with loss, love, and tragedy.'**
  String get vibeTearjerkerDesc;

  /// No description provided for @vibeMindBending.
  ///
  /// In en, this message translates to:
  /// **'🤯 Mind-Bending'**
  String get vibeMindBending;

  /// No description provided for @vibeMindBendingDesc.
  ///
  /// In en, this message translates to:
  /// **'A psychological thriller with a complex plot, confusing reality, and philosophical questions.'**
  String get vibeMindBendingDesc;

  /// No description provided for @vibeGothic.
  ///
  /// In en, this message translates to:
  /// **'🧛 Gothic Horror'**
  String get vibeGothic;

  /// No description provided for @vibeGothicDesc.
  ///
  /// In en, this message translates to:
  /// **'A scary horror movie with vampires, ghosts, dark castles, and spooky atmosphere.'**
  String get vibeGothicDesc;

  /// No description provided for @promptCyberpunk.
  ///
  /// In en, this message translates to:
  /// **'A cyberpunk detective story in Neo-Tokyo...'**
  String get promptCyberpunk;

  /// No description provided for @promptSadRomance.
  ///
  /// In en, this message translates to:
  /// **'Sad romance that makes me cry...'**
  String get promptSadRomance;

  /// No description provided for @prompt80sHorror.
  ///
  /// In en, this message translates to:
  /// **'80s horror movie with zombies...'**
  String get prompt80sHorror;

  /// No description provided for @promptTimeTravel.
  ///
  /// In en, this message translates to:
  /// **'Mind-bending time travel thriller...'**
  String get promptTimeTravel;

  /// No description provided for @promptRainyDay.
  ///
  /// In en, this message translates to:
  /// **'Feel-good comedy for a rainy day...'**
  String get promptRainyDay;

  /// No description provided for @promptUnderdog.
  ///
  /// In en, this message translates to:
  /// **'Underdog sports movie with a great soundtrack...'**
  String get promptUnderdog;

  /// No description provided for @promptDarkFantasy.
  ///
  /// In en, this message translates to:
  /// **'Dark fantasy with dragons and magic...'**
  String get promptDarkFantasy;

  /// No description provided for @promptPsychoMystery.
  ///
  /// In en, this message translates to:
  /// **'Psychological mystery with a plot twist...'**
  String get promptPsychoMystery;

  /// No description provided for @promptSpaceOpera.
  ///
  /// In en, this message translates to:
  /// **'Space opera with epic battles...'**
  String get promptSpaceOpera;

  /// No description provided for @promptIndieDrama.
  ///
  /// In en, this message translates to:
  /// **'Indie drama about finding yourself...'**
  String get promptIndieDrama;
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
    'de',
    'en',
    'es',
    'fr',
    'hi',
    'it',
    'ja',
    'ko',
    'pt',
    'tr',
    'zh',
  ].contains(locale.languageCode);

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
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'hi':
      return AppLocalizationsHi();
    case 'it':
      return AppLocalizationsIt();
    case 'ja':
      return AppLocalizationsJa();
    case 'ko':
      return AppLocalizationsKo();
    case 'pt':
      return AppLocalizationsPt();
    case 'tr':
      return AppLocalizationsTr();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
