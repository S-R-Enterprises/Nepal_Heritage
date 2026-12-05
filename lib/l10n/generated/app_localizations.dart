import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ne.dart';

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
    Locale('en'),
    Locale('ne'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Nepal Heritage'**
  String get appTitle;

  /// No description provided for @tagline.
  ///
  /// In en, this message translates to:
  /// **'Explore · Discover · Preserve'**
  String get tagline;

  /// No description provided for @welcomeHeadline.
  ///
  /// In en, this message translates to:
  /// **'Discover Nepal\'s Heritage, One Journey at a Time'**
  String get welcomeHeadline;

  /// No description provided for @welcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Find heritage sites, hidden gems and festivals across Nepal. Book tickets, collect stamps and travel with respect.'**
  String get welcomeBody;

  /// No description provided for @getStarted.
  ///
  /// In en, this message translates to:
  /// **'Get Started'**
  String get getStarted;

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get login;

  /// No description provided for @register.
  ///
  /// In en, this message translates to:
  /// **'Register'**
  String get register;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @backToHiddenGems.
  ///
  /// In en, this message translates to:
  /// **'Back to Hidden Gems'**
  String get backToHiddenGems;

  /// No description provided for @onboardingOneTitle.
  ///
  /// In en, this message translates to:
  /// **'Explore living heritage'**
  String get onboardingOneTitle;

  /// No description provided for @onboardingOneBody.
  ///
  /// In en, this message translates to:
  /// **'Seven monument zones, ancient temples and quiet courtyards — all in your pocket.'**
  String get onboardingOneBody;

  /// No description provided for @onboardingTwoTitle.
  ///
  /// In en, this message translates to:
  /// **'Find hidden gems'**
  String get onboardingTwoTitle;

  /// No description provided for @onboardingTwoBody.
  ///
  /// In en, this message translates to:
  /// **'Follow local tips to viewpoints, eateries and trails that guidebooks miss.'**
  String get onboardingTwoBody;

  /// No description provided for @onboardingThreeTitle.
  ///
  /// In en, this message translates to:
  /// **'Travel that gives back'**
  String get onboardingThreeTitle;

  /// No description provided for @onboardingThreeBody.
  ///
  /// In en, this message translates to:
  /// **'Every verified visit earns XP, badges and a place on the leaderboard.'**
  String get onboardingThreeBody;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccount;

  /// No description provided for @welcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get welcomeBack;

  /// No description provided for @joinUs.
  ///
  /// In en, this message translates to:
  /// **'Join Nepal Heritage'**
  String get joinUs;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get confirmPassword;

  /// No description provided for @passwordsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get passwordsDoNotMatch;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullName;

  /// No description provided for @country.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get country;

  /// No description provided for @phoneOptional.
  ///
  /// In en, this message translates to:
  /// **'Phone (optional)'**
  String get phoneOptional;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @signInWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get signInWithGoogle;

  /// No description provided for @signInWithFacebook.
  ///
  /// In en, this message translates to:
  /// **'Continue with Facebook'**
  String get signInWithFacebook;

  /// No description provided for @noAccount.
  ///
  /// In en, this message translates to:
  /// **'New here?'**
  String get noAccount;

  /// No description provided for @haveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get haveAccount;

  /// No description provided for @or.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get or;

  /// No description provided for @emailRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your email'**
  String get emailRequired;

  /// No description provided for @emailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email'**
  String get emailInvalid;

  /// No description provided for @passwordRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your password'**
  String get passwordRequired;

  /// No description provided for @passwordShort.
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters'**
  String get passwordShort;

  /// No description provided for @nameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your name'**
  String get nameRequired;

  /// No description provided for @countryRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose your country'**
  String get countryRequired;

  /// No description provided for @authError.
  ///
  /// In en, this message translates to:
  /// **'Sign-in failed. Check your details and try again.'**
  String get authError;

  /// No description provided for @resetEmailSent.
  ///
  /// In en, this message translates to:
  /// **'Password reset email sent.'**
  String get resetEmailSent;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @gems.
  ///
  /// In en, this message translates to:
  /// **'Gems'**
  String get gems;

  /// No description provided for @festivals.
  ///
  /// In en, this message translates to:
  /// **'Festivals'**
  String get festivals;

  /// No description provided for @tickets.
  ///
  /// In en, this message translates to:
  /// **'Tickets'**
  String get tickets;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @helloName.
  ///
  /// In en, this message translates to:
  /// **'Hello, {name}'**
  String helloName(String name);

  /// No description provided for @discover.
  ///
  /// In en, this message translates to:
  /// **'Discover Nepal\'s Heritage'**
  String get discover;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search places, treks, festivals...'**
  String get searchHint;

  /// No description provided for @yourProgress.
  ///
  /// In en, this message translates to:
  /// **'Your progress'**
  String get yourProgress;

  /// No description provided for @levelLine.
  ///
  /// In en, this message translates to:
  /// **'Level {level} · {name}'**
  String levelLine(int level, String name);

  /// No description provided for @xpProgress.
  ///
  /// In en, this message translates to:
  /// **'{xp} / {next} XP'**
  String xpProgress(int xp, int next);

  /// No description provided for @leaderboard.
  ///
  /// In en, this message translates to:
  /// **'Leaderboard'**
  String get leaderboard;

  /// No description provided for @leaderboardEmpty.
  ///
  /// In en, this message translates to:
  /// **'No rankings yet — start exploring to earn XP!'**
  String get leaderboardEmpty;

  /// No description provided for @leaderboardOptInHint.
  ///
  /// In en, this message translates to:
  /// **'Opt in to Progress to see your rank here.'**
  String get leaderboardOptInHint;

  /// No description provided for @leaderboardUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Leaderboard is unavailable right now.'**
  String get leaderboardUnavailable;

  /// No description provided for @buyTickets.
  ///
  /// In en, this message translates to:
  /// **'Buy Tickets'**
  String get buyTickets;

  /// No description provided for @seeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get seeAll;

  /// No description provided for @verified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get verified;

  /// No description provided for @heritageSites.
  ///
  /// In en, this message translates to:
  /// **'Heritage Sites'**
  String get heritageSites;

  /// No description provided for @trekkingRoutes.
  ///
  /// In en, this message translates to:
  /// **'Trekking Routes'**
  String get trekkingRoutes;

  /// No description provided for @upcomingFestival.
  ///
  /// In en, this message translates to:
  /// **'Upcoming festival'**
  String get upcomingFestival;

  /// No description provided for @hiddenGems.
  ///
  /// In en, this message translates to:
  /// **'Hidden Gems'**
  String get hiddenGems;

  /// No description provided for @gemsNearby.
  ///
  /// In en, this message translates to:
  /// **'Gems nearby'**
  String get gemsNearby;

  /// No description provided for @nearMe.
  ///
  /// In en, this message translates to:
  /// **'Near me'**
  String get nearMe;

  /// No description provided for @locationDenied.
  ///
  /// In en, this message translates to:
  /// **'Location permission is needed to show gems near you.'**
  String get locationDenied;

  /// No description provided for @distanceAway.
  ///
  /// In en, this message translates to:
  /// **'{km} km away'**
  String distanceAway(String km);

  /// No description provided for @viewDetails.
  ///
  /// In en, this message translates to:
  /// **'View details'**
  String get viewDetails;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @sites.
  ///
  /// In en, this message translates to:
  /// **'Heritage'**
  String get sites;

  /// No description provided for @treks.
  ///
  /// In en, this message translates to:
  /// **'Trekking'**
  String get treks;

  /// No description provided for @events.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get events;

  /// No description provided for @noResults.
  ///
  /// In en, this message translates to:
  /// **'Nothing matched your search.'**
  String get noResults;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @genericError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get genericError;

  /// No description provided for @networkError.
  ///
  /// In en, this message translates to:
  /// **'Could not reach the server. Check your connection and try again.'**
  String get networkError;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @highlights.
  ///
  /// In en, this message translates to:
  /// **'Highlights'**
  String get highlights;

  /// No description provided for @nearbyHotels.
  ///
  /// In en, this message translates to:
  /// **'Nearby hotels'**
  String get nearbyHotels;

  /// No description provided for @entryPrices.
  ///
  /// In en, this message translates to:
  /// **'Entry prices'**
  String get entryPrices;

  /// No description provided for @ticketCapacity.
  ///
  /// In en, this message translates to:
  /// **'Daily capacity: {count}'**
  String ticketCapacity(int count);

  /// No description provided for @locallyOwned.
  ///
  /// In en, this message translates to:
  /// **'Locally owned'**
  String get locallyOwned;

  /// No description provided for @sponsored.
  ///
  /// In en, this message translates to:
  /// **'Sponsored'**
  String get sponsored;

  /// No description provided for @licenseVerified.
  ///
  /// In en, this message translates to:
  /// **'Licence verified'**
  String get licenseVerified;

  /// No description provided for @visitWebsite.
  ///
  /// In en, this message translates to:
  /// **'Visit website'**
  String get visitWebsite;

  /// No description provided for @priceFrom.
  ///
  /// In en, this message translates to:
  /// **'From Rs {price}'**
  String priceFrom(String price);

  /// No description provided for @bookNow.
  ///
  /// In en, this message translates to:
  /// **'Book now'**
  String get bookNow;

  /// No description provided for @bookingSoon.
  ///
  /// In en, this message translates to:
  /// **'Ticket booking opens in the next phase.'**
  String get bookingSoon;

  /// No description provided for @unesco.
  ///
  /// In en, this message translates to:
  /// **'UNESCO Heritage'**
  String get unesco;

  /// No description provided for @heritageDurbarSquare.
  ///
  /// In en, this message translates to:
  /// **'Durbar Square'**
  String get heritageDurbarSquare;

  /// No description provided for @heritageStupa.
  ///
  /// In en, this message translates to:
  /// **'Stupa'**
  String get heritageStupa;

  /// No description provided for @heritageTemple.
  ///
  /// In en, this message translates to:
  /// **'Temple'**
  String get heritageTemple;

  /// No description provided for @heritagePalace.
  ///
  /// In en, this message translates to:
  /// **'Palace'**
  String get heritagePalace;

  /// No description provided for @heritageMonastery.
  ///
  /// In en, this message translates to:
  /// **'Monastery'**
  String get heritageMonastery;

  /// No description provided for @heritageFort.
  ///
  /// In en, this message translates to:
  /// **'Fort'**
  String get heritageFort;

  /// No description provided for @heritageMuseum.
  ///
  /// In en, this message translates to:
  /// **'Museum'**
  String get heritageMuseum;

  /// No description provided for @heritageOther.
  ///
  /// In en, this message translates to:
  /// **'Heritage site'**
  String get heritageOther;

  /// No description provided for @planTrip.
  ///
  /// In en, this message translates to:
  /// **'Plan my festival trip'**
  String get planTrip;

  /// No description provided for @schedule.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get schedule;

  /// No description provided for @dayNumber.
  ///
  /// In en, this message translates to:
  /// **'Day {day}'**
  String dayNumber(int day);

  /// No description provided for @festivalDates.
  ///
  /// In en, this message translates to:
  /// **'{start} – {end}'**
  String festivalDates(String start, String end);

  /// No description provided for @city.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get city;

  /// No description provided for @difficulty.
  ///
  /// In en, this message translates to:
  /// **'Difficulty'**
  String get difficulty;

  /// No description provided for @duration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get duration;

  /// No description provided for @daysCount.
  ///
  /// In en, this message translates to:
  /// **'{days} days'**
  String daysCount(int days);

  /// No description provided for @dayCount.
  ///
  /// In en, this message translates to:
  /// **'1 day'**
  String get dayCount;

  /// No description provided for @region.
  ///
  /// In en, this message translates to:
  /// **'Region'**
  String get region;

  /// No description provided for @difficultyEasy.
  ///
  /// In en, this message translates to:
  /// **'Easy'**
  String get difficultyEasy;

  /// No description provided for @difficultyModerate.
  ///
  /// In en, this message translates to:
  /// **'Moderate'**
  String get difficultyModerate;

  /// No description provided for @difficultyHard.
  ///
  /// In en, this message translates to:
  /// **'Hard'**
  String get difficultyHard;

  /// No description provided for @submitGem.
  ///
  /// In en, this message translates to:
  /// **'Submit a gem'**
  String get submitGem;

  /// No description provided for @submitGemBody.
  ///
  /// In en, this message translates to:
  /// **'Share a place worth preserving. An editor reviews every submission before it goes public.'**
  String get submitGemBody;

  /// No description provided for @gemName.
  ///
  /// In en, this message translates to:
  /// **'Place name'**
  String get gemName;

  /// No description provided for @gemDescription.
  ///
  /// In en, this message translates to:
  /// **'Why is it special?'**
  String get gemDescription;

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @location.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get location;

  /// No description provided for @pickOnMap.
  ///
  /// In en, this message translates to:
  /// **'Tap the map to place a pin'**
  String get pickOnMap;

  /// No description provided for @latitude.
  ///
  /// In en, this message translates to:
  /// **'Latitude'**
  String get latitude;

  /// No description provided for @longitude.
  ///
  /// In en, this message translates to:
  /// **'Longitude'**
  String get longitude;

  /// No description provided for @latitudeRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a latitude between -90 and 90'**
  String get latitudeRequired;

  /// No description provided for @longitudeRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a longitude between -180 and 180'**
  String get longitudeRequired;

  /// No description provided for @descriptionTooShort.
  ///
  /// In en, this message translates to:
  /// **'Please write at least 20 characters'**
  String get descriptionTooShort;

  /// No description provided for @photoRequired.
  ///
  /// In en, this message translates to:
  /// **'Add at least one photo'**
  String get photoRequired;

  /// No description provided for @photoUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Photo upload failed. Please try again.'**
  String get photoUploadFailed;

  /// No description provided for @photos.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get photos;

  /// No description provided for @addPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get addPhoto;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @submit.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get submit;

  /// No description provided for @submitting.
  ///
  /// In en, this message translates to:
  /// **'Submitting...'**
  String get submitting;

  /// No description provided for @gemSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Thank you! Your gem is waiting for review.'**
  String get gemSubmitted;

  /// No description provided for @mySubmissions.
  ///
  /// In en, this message translates to:
  /// **'My submissions'**
  String get mySubmissions;

  /// No description provided for @statusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get statusPending;

  /// No description provided for @statusApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get statusApproved;

  /// No description provided for @statusRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get statusRejected;

  /// No description provided for @statusNeedsChanges.
  ///
  /// In en, this message translates to:
  /// **'Needs changes'**
  String get statusNeedsChanges;

  /// No description provided for @noGems.
  ///
  /// In en, this message translates to:
  /// **'No hidden gems here yet.'**
  String get noGems;

  /// No description provided for @categories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categories;

  /// No description provided for @categoryViewpoint.
  ///
  /// In en, this message translates to:
  /// **'Viewpoint'**
  String get categoryViewpoint;

  /// No description provided for @categoryTemple.
  ///
  /// In en, this message translates to:
  /// **'Temple'**
  String get categoryTemple;

  /// No description provided for @categoryEatery.
  ///
  /// In en, this message translates to:
  /// **'Eatery'**
  String get categoryEatery;

  /// No description provided for @categoryTrail.
  ///
  /// In en, this message translates to:
  /// **'Trail'**
  String get categoryTrail;

  /// No description provided for @categoryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get categoryOther;

  /// No description provided for @myTickets.
  ///
  /// In en, this message translates to:
  /// **'My tickets'**
  String get myTickets;

  /// No description provided for @noTickets.
  ///
  /// In en, this message translates to:
  /// **'No tickets yet.'**
  String get noTickets;

  /// No description provided for @noTicketsBody.
  ///
  /// In en, this message translates to:
  /// **'Your QR tickets will appear here after a booking.'**
  String get noTicketsBody;

  /// No description provided for @travelPassport.
  ///
  /// In en, this message translates to:
  /// **'Travel Passport'**
  String get travelPassport;

  /// No description provided for @passportStamps.
  ///
  /// In en, this message translates to:
  /// **'Passport stamps'**
  String get passportStamps;

  /// No description provided for @noStamps.
  ///
  /// In en, this message translates to:
  /// **'Your passport is waiting for its first stamp.'**
  String get noStamps;

  /// No description provided for @recentActivity.
  ///
  /// In en, this message translates to:
  /// **'Recent activity'**
  String get recentActivity;

  /// No description provided for @myBadges.
  ///
  /// In en, this message translates to:
  /// **'My badges'**
  String get myBadges;

  /// No description provided for @noBadges.
  ///
  /// In en, this message translates to:
  /// **'No badges yet. Scan your first visit to start collecting.'**
  String get noBadges;

  /// No description provided for @statsVisits.
  ///
  /// In en, this message translates to:
  /// **'Visits'**
  String get statsVisits;

  /// No description provided for @statsSites.
  ///
  /// In en, this message translates to:
  /// **'Sites'**
  String get statsSites;

  /// No description provided for @statsBadges.
  ///
  /// In en, this message translates to:
  /// **'Badges'**
  String get statsBadges;

  /// No description provided for @statsTreks.
  ///
  /// In en, this message translates to:
  /// **'Treks'**
  String get statsTreks;

  /// No description provided for @allTravelers.
  ///
  /// In en, this message translates to:
  /// **'All travellers'**
  String get allTravelers;

  /// No description provided for @yourRank.
  ///
  /// In en, this message translates to:
  /// **'Your rank'**
  String get yourRank;

  /// No description provided for @notOptedIn.
  ///
  /// In en, this message translates to:
  /// **'Turn on the leaderboard in your profile to join.'**
  String get notOptedIn;

  /// No description provided for @xpLabel.
  ///
  /// In en, this message translates to:
  /// **'{xp} XP'**
  String xpLabel(int xp);

  /// No description provided for @xpPoints.
  ///
  /// In en, this message translates to:
  /// **'XP'**
  String get xpPoints;

  /// No description provided for @memberRole.
  ///
  /// In en, this message translates to:
  /// **'Member'**
  String get memberRole;

  /// No description provided for @profileSettings.
  ///
  /// In en, this message translates to:
  /// **'Profile settings'**
  String get profileSettings;

  /// No description provided for @nickname.
  ///
  /// In en, this message translates to:
  /// **'Nickname'**
  String get nickname;

  /// No description provided for @nicknameHint.
  ///
  /// In en, this message translates to:
  /// **'Shown on the leaderboard'**
  String get nicknameHint;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @nepali.
  ///
  /// In en, this message translates to:
  /// **'Nepali'**
  String get nepali;

  /// No description provided for @leaderboardOptIn.
  ///
  /// In en, this message translates to:
  /// **'Show me on the leaderboard'**
  String get leaderboardOptIn;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @signOutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Sign out of Nepal Heritage?'**
  String get signOutConfirm;

  /// No description provided for @adminGemReviewFlags.
  ///
  /// In en, this message translates to:
  /// **'Review flags'**
  String get adminGemReviewFlags;

  /// No description provided for @signOutUnsentWarning.
  ///
  /// In en, this message translates to:
  /// **'{count} gems are still waiting to sync. They stay on this device until you sign back in.'**
  String signOutUnsentWarning(int count);

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccount;

  /// No description provided for @deleteAccountConfirm.
  ///
  /// In en, this message translates to:
  /// **'This removes your personal data and cannot be undone. Continue?'**
  String get deleteAccountConfirm;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @accountDeleted.
  ///
  /// In en, this message translates to:
  /// **'Your account has been deleted.'**
  String get accountDeleted;

  /// No description provided for @setupTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect Firebase'**
  String get setupTitle;

  /// No description provided for @setupBody.
  ///
  /// In en, this message translates to:
  /// **'Add your Firebase project configuration, then restart the app. See README.md for the exact steps.'**
  String get setupBody;

  /// No description provided for @firebaseNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Firebase is not configured on this build.'**
  String get firebaseNotConfigured;

  /// No description provided for @configError.
  ///
  /// In en, this message translates to:
  /// **'Configuration required'**
  String get configError;

  /// No description provided for @points.
  ///
  /// In en, this message translates to:
  /// **'+{points} XP'**
  String points(int points);

  /// No description provided for @seeOnMap.
  ///
  /// In en, this message translates to:
  /// **'Open in maps'**
  String get seeOnMap;

  /// No description provided for @coordinates.
  ///
  /// In en, this message translates to:
  /// **'{lat}, {lng}'**
  String coordinates(String lat, String lng);

  /// No description provided for @byName.
  ///
  /// In en, this message translates to:
  /// **'By {name}'**
  String byName(String name);

  /// No description provided for @reviewNote.
  ///
  /// In en, this message translates to:
  /// **'Reviewer note'**
  String get reviewNote;

  /// No description provided for @invalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Email or password is incorrect.'**
  String get invalidCredentials;

  /// No description provided for @emailInUse.
  ///
  /// In en, this message translates to:
  /// **'An account already exists with this email.'**
  String get emailInUse;

  /// No description provided for @weakPassword.
  ///
  /// In en, this message translates to:
  /// **'Choose a stronger password.'**
  String get weakPassword;

  /// No description provided for @tooManyRequests.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again later.'**
  String get tooManyRequests;

  /// No description provided for @signInDisabled.
  ///
  /// In en, this message translates to:
  /// **'This sign-in method is not enabled.'**
  String get signInDisabled;

  /// No description provided for @bookTickets.
  ///
  /// In en, this message translates to:
  /// **'Book tickets'**
  String get bookTickets;

  /// No description provided for @visitDate.
  ///
  /// In en, this message translates to:
  /// **'Visit date'**
  String get visitDate;

  /// No description provided for @chooseDate.
  ///
  /// In en, this message translates to:
  /// **'Choose date'**
  String get chooseDate;

  /// No description provided for @ticketCategoryNepali.
  ///
  /// In en, this message translates to:
  /// **'Nepali'**
  String get ticketCategoryNepali;

  /// No description provided for @ticketCategorySaarc.
  ///
  /// In en, this message translates to:
  /// **'SAARC'**
  String get ticketCategorySaarc;

  /// No description provided for @ticketCategoryForeign.
  ///
  /// In en, this message translates to:
  /// **'Foreign'**
  String get ticketCategoryForeign;

  /// No description provided for @ticketType.
  ///
  /// In en, this message translates to:
  /// **'Ticket type'**
  String get ticketType;

  /// No description provided for @quantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get quantity;

  /// No description provided for @ticketsSelected.
  ///
  /// In en, this message translates to:
  /// **'{count} tickets'**
  String ticketsSelected(int count);

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @priceNote.
  ///
  /// In en, this message translates to:
  /// **'The server confirms the final price before payment.'**
  String get priceNote;

  /// No description provided for @noTicketsForCategory.
  ///
  /// In en, this message translates to:
  /// **'No tickets are available for your country category at this site.'**
  String get noTicketsForCategory;

  /// No description provided for @continueToPayment.
  ///
  /// In en, this message translates to:
  /// **'Continue to payment'**
  String get continueToPayment;

  /// No description provided for @bookingSummary.
  ///
  /// In en, this message translates to:
  /// **'Booking summary'**
  String get bookingSummary;

  /// No description provided for @selectAtLeastOne.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one ticket.'**
  String get selectAtLeastOne;

  /// No description provided for @bookUpTo90Days.
  ///
  /// In en, this message translates to:
  /// **'You can book up to 90 days ahead.'**
  String get bookUpTo90Days;

  /// No description provided for @holdNotice.
  ///
  /// In en, this message translates to:
  /// **'Tickets are held for {minutes} minutes while you pay.'**
  String holdNotice(int minutes);

  /// No description provided for @holdExpiresIn.
  ///
  /// In en, this message translates to:
  /// **'Hold expires in {time}'**
  String holdExpiresIn(String time);

  /// No description provided for @holdExpired.
  ///
  /// In en, this message translates to:
  /// **'This hold has expired. Please book again.'**
  String get holdExpired;

  /// No description provided for @payment.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get payment;

  /// No description provided for @choosePayment.
  ///
  /// In en, this message translates to:
  /// **'Choose a payment method'**
  String get choosePayment;

  /// No description provided for @payNow.
  ///
  /// In en, this message translates to:
  /// **'Pay {amount}'**
  String payNow(String amount);

  /// No description provided for @payWithEsewa.
  ///
  /// In en, this message translates to:
  /// **'Pay with eSewa'**
  String get payWithEsewa;

  /// No description provided for @payWithKhalti.
  ///
  /// In en, this message translates to:
  /// **'Pay with Khalti'**
  String get payWithKhalti;

  /// No description provided for @demoPaymentTitle.
  ///
  /// In en, this message translates to:
  /// **'Demo payment'**
  String get demoPaymentTitle;

  /// No description provided for @demoPaymentBody.
  ///
  /// In en, this message translates to:
  /// **'Payments are running in demo mode. No money will be charged.'**
  String get demoPaymentBody;

  /// No description provided for @confirmTestPayment.
  ///
  /// In en, this message translates to:
  /// **'Confirm test payment'**
  String get confirmTestPayment;

  /// No description provided for @realPaymentNote.
  ///
  /// In en, this message translates to:
  /// **'Complete the payment in the browser, then return here to confirm.'**
  String get realPaymentNote;

  /// No description provided for @confirmPayment.
  ///
  /// In en, this message translates to:
  /// **'I have paid — confirm'**
  String get confirmPayment;

  /// No description provided for @paymentSuccess.
  ///
  /// In en, this message translates to:
  /// **'Payment successful'**
  String get paymentSuccess;

  /// No description provided for @paymentSuccessBody.
  ///
  /// In en, this message translates to:
  /// **'Your tickets are ready. Show the QR code at the entrance.'**
  String get paymentSuccessBody;

  /// No description provided for @viewTicket.
  ///
  /// In en, this message translates to:
  /// **'View ticket'**
  String get viewTicket;

  /// No description provided for @viewAllTickets.
  ///
  /// In en, this message translates to:
  /// **'All tickets'**
  String get viewAllTickets;

  /// No description provided for @paymentNotConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Payment not confirmed yet'**
  String get paymentNotConfirmed;

  /// No description provided for @bookingCancelled.
  ///
  /// In en, this message translates to:
  /// **'Booking cancelled'**
  String get bookingCancelled;

  /// No description provided for @bookingExpired.
  ///
  /// In en, this message translates to:
  /// **'Booking expired'**
  String get bookingExpired;

  /// No description provided for @cancelBooking.
  ///
  /// In en, this message translates to:
  /// **'Cancel booking'**
  String get cancelBooking;

  /// No description provided for @cancelBookingConfirm.
  ///
  /// In en, this message translates to:
  /// **'Release these held tickets?'**
  String get cancelBookingConfirm;

  /// No description provided for @keepBooking.
  ///
  /// In en, this message translates to:
  /// **'Keep booking'**
  String get keepBooking;

  /// No description provided for @bookingRef.
  ///
  /// In en, this message translates to:
  /// **'Booking #{id}'**
  String bookingRef(int id);

  /// No description provided for @statusAwaitingPayment.
  ///
  /// In en, this message translates to:
  /// **'Awaiting payment'**
  String get statusAwaitingPayment;

  /// No description provided for @statusPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get statusPaid;

  /// No description provided for @statusExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get statusExpired;

  /// No description provided for @statusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get statusCancelled;

  /// No description provided for @statusRefunded.
  ///
  /// In en, this message translates to:
  /// **'Refunded'**
  String get statusRefunded;

  /// No description provided for @statusValid.
  ///
  /// In en, this message translates to:
  /// **'Valid'**
  String get statusValid;

  /// No description provided for @statusUsed.
  ///
  /// In en, this message translates to:
  /// **'Used'**
  String get statusUsed;

  /// No description provided for @yourTickets.
  ///
  /// In en, this message translates to:
  /// **'Your tickets'**
  String get yourTickets;

  /// No description provided for @bookingHistory.
  ///
  /// In en, this message translates to:
  /// **'Booking history'**
  String get bookingHistory;

  /// No description provided for @noBookings.
  ///
  /// In en, this message translates to:
  /// **'No bookings yet.'**
  String get noBookings;

  /// No description provided for @noBookingsBody.
  ///
  /// In en, this message translates to:
  /// **'Book a ticket to a heritage site and your QR ticket will appear here.'**
  String get noBookingsBody;

  /// No description provided for @ticketsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} tickets'**
  String ticketsCount(int count);

  /// No description provided for @showQr.
  ///
  /// In en, this message translates to:
  /// **'Show this QR code at the entrance.'**
  String get showQr;

  /// No description provided for @ticketValidOn.
  ///
  /// In en, this message translates to:
  /// **'Valid on {date}'**
  String ticketValidOn(String date);

  /// No description provided for @ticketUsedOn.
  ///
  /// In en, this message translates to:
  /// **'Used on {date}'**
  String ticketUsedOn(String date);

  /// No description provided for @ticketLabel.
  ///
  /// In en, this message translates to:
  /// **'Ticket'**
  String get ticketLabel;

  /// No description provided for @bookingLabel.
  ///
  /// In en, this message translates to:
  /// **'Booking'**
  String get bookingLabel;

  /// No description provided for @offlineTicket.
  ///
  /// In en, this message translates to:
  /// **'Offline copy'**
  String get offlineTicket;

  /// No description provided for @offlineTicketBody.
  ///
  /// In en, this message translates to:
  /// **'You are offline. This saved ticket may not reflect the latest status.'**
  String get offlineTicketBody;

  /// No description provided for @offlineBookings.
  ///
  /// In en, this message translates to:
  /// **'Showing saved bookings. Connect to refresh.'**
  String get offlineBookings;

  /// No description provided for @presentQr.
  ///
  /// In en, this message translates to:
  /// **'Present this code at the entrance.'**
  String get presentQr;

  /// No description provided for @bookAgain.
  ///
  /// In en, this message translates to:
  /// **'Book again'**
  String get bookAgain;

  /// No description provided for @siteLabel.
  ///
  /// In en, this message translates to:
  /// **'Heritage site'**
  String get siteLabel;

  /// No description provided for @paymentMethod.
  ///
  /// In en, this message translates to:
  /// **'Payment method'**
  String get paymentMethod;

  /// No description provided for @demoMode.
  ///
  /// In en, this message translates to:
  /// **'Demo mode'**
  String get demoMode;

  /// No description provided for @amountDue.
  ///
  /// In en, this message translates to:
  /// **'Amount due'**
  String get amountDue;

  /// No description provided for @processingPayment.
  ///
  /// In en, this message translates to:
  /// **'Processing payment...'**
  String get processingPayment;

  /// No description provided for @paidOn.
  ///
  /// In en, this message translates to:
  /// **'Paid {date}'**
  String paidOn(String date);

  /// No description provided for @validFor.
  ///
  /// In en, this message translates to:
  /// **'Valid for'**
  String get validFor;

  /// No description provided for @scanQrHint.
  ///
  /// In en, this message translates to:
  /// **'Keep your screen bright when scanning.'**
  String get scanQrHint;

  /// No description provided for @bookingDetails.
  ///
  /// In en, this message translates to:
  /// **'Booking details'**
  String get bookingDetails;

  /// No description provided for @resumePayment.
  ///
  /// In en, this message translates to:
  /// **'Complete payment'**
  String get resumePayment;

  /// No description provided for @paymentCancelled.
  ///
  /// In en, this message translates to:
  /// **'Payment was cancelled.'**
  String get paymentCancelled;

  /// No description provided for @paymentExpired.
  ///
  /// In en, this message translates to:
  /// **'The payment hold expired.'**
  String get paymentExpired;

  /// No description provided for @checkAgain.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get checkAgain;

  /// No description provided for @decreaseQuantity.
  ///
  /// In en, this message translates to:
  /// **'Remove one'**
  String get decreaseQuantity;

  /// No description provided for @increaseQuantity.
  ///
  /// In en, this message translates to:
  /// **'Add one'**
  String get increaseQuantity;

  /// No description provided for @scannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan tickets'**
  String get scannerTitle;

  /// No description provided for @scannerHint.
  ///
  /// In en, this message translates to:
  /// **'Point the camera at the visitor\'s QR ticket.'**
  String get scannerHint;

  /// No description provided for @scannerChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking ticket...'**
  String get scannerChecking;

  /// No description provided for @scannerTorch.
  ///
  /// In en, this message translates to:
  /// **'Torch'**
  String get scannerTorch;

  /// No description provided for @scannerManualTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter a code'**
  String get scannerManualTitle;

  /// No description provided for @scannerCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Ticket code or link'**
  String get scannerCodeLabel;

  /// No description provided for @scannerCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Paste the text from the QR code'**
  String get scannerCodeHint;

  /// No description provided for @scannerSubmit.
  ///
  /// In en, this message translates to:
  /// **'Check ticket'**
  String get scannerSubmit;

  /// No description provided for @scannerNext.
  ///
  /// In en, this message translates to:
  /// **'Scan next'**
  String get scannerNext;

  /// No description provided for @scannerCameraUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Camera unavailable. Enter the ticket code below.'**
  String get scannerCameraUnavailable;

  /// No description provided for @scannerValidTitle.
  ///
  /// In en, this message translates to:
  /// **'Valid ticket'**
  String get scannerValidTitle;

  /// No description provided for @scannerValidDescription.
  ///
  /// In en, this message translates to:
  /// **'Welcome in. This visit was added to the visitor\'s passport.'**
  String get scannerValidDescription;

  /// No description provided for @scannerInvalidTitle.
  ///
  /// In en, this message translates to:
  /// **'Not a valid ticket'**
  String get scannerInvalidTitle;

  /// No description provided for @scannerInvalidDescription.
  ///
  /// In en, this message translates to:
  /// **'This code is not a Nepal Heritage ticket.'**
  String get scannerInvalidDescription;

  /// No description provided for @scannerAlreadyUsedTitle.
  ///
  /// In en, this message translates to:
  /// **'Already used'**
  String get scannerAlreadyUsedTitle;

  /// No description provided for @scannerAlreadyUsedDescription.
  ///
  /// In en, this message translates to:
  /// **'This ticket has already been scanned.'**
  String get scannerAlreadyUsedDescription;

  /// No description provided for @scannerWrongSiteTitle.
  ///
  /// In en, this message translates to:
  /// **'Wrong site'**
  String get scannerWrongSiteTitle;

  /// No description provided for @scannerWrongSiteDescription.
  ///
  /// In en, this message translates to:
  /// **'This ticket belongs to another heritage site.'**
  String get scannerWrongSiteDescription;

  /// No description provided for @scannerExpiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get scannerExpiredTitle;

  /// No description provided for @scannerExpiredDescription.
  ///
  /// In en, this message translates to:
  /// **'The visit date has passed.'**
  String get scannerExpiredDescription;

  /// No description provided for @scannerNotYetValidTitle.
  ///
  /// In en, this message translates to:
  /// **'Not valid yet'**
  String get scannerNotYetValidTitle;

  /// No description provided for @scannerNotYetValidDescription.
  ///
  /// In en, this message translates to:
  /// **'This ticket is for a future visit date.'**
  String get scannerNotYetValidDescription;

  /// No description provided for @scannerCancelledTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get scannerCancelledTitle;

  /// No description provided for @scannerCancelledDescription.
  ///
  /// In en, this message translates to:
  /// **'This ticket or booking was cancelled.'**
  String get scannerCancelledDescription;

  /// No description provided for @scannerNotPaidTitle.
  ///
  /// In en, this message translates to:
  /// **'Not paid'**
  String get scannerNotPaidTitle;

  /// No description provided for @scannerNotPaidDescription.
  ///
  /// In en, this message translates to:
  /// **'This booking has not been paid for.'**
  String get scannerNotPaidDescription;

  /// No description provided for @scannerXpEarned.
  ///
  /// In en, this message translates to:
  /// **'{points} XP awarded'**
  String scannerXpEarned(int points);

  /// No description provided for @scannerLevelUp.
  ///
  /// In en, this message translates to:
  /// **'Level up: {name}'**
  String scannerLevelUp(String name);

  /// No description provided for @scannerBadgeEarned.
  ///
  /// In en, this message translates to:
  /// **'New badge: {name}'**
  String scannerBadgeEarned(String name);

  /// No description provided for @scannerDailyLimit.
  ///
  /// In en, this message translates to:
  /// **'Daily XP limit reached. The visit was still recorded.'**
  String get scannerDailyLimit;

  /// No description provided for @scannerNoXp.
  ///
  /// In en, this message translates to:
  /// **'No new XP for this visit.'**
  String get scannerNoXp;

  /// No description provided for @periodThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get periodThisMonth;

  /// No description provided for @periodSeason.
  ///
  /// In en, this message translates to:
  /// **'Last 90 days'**
  String get periodSeason;

  /// No description provided for @periodAllTime.
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get periodAllTime;

  /// No description provided for @leaderboardYourRank.
  ///
  /// In en, this message translates to:
  /// **'Your rank: #{rank}'**
  String leaderboardYourRank(int rank);

  /// No description provided for @leaderboardUnranked.
  ///
  /// In en, this message translates to:
  /// **'No rank yet. Earn XP to join the board.'**
  String get leaderboardUnranked;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @requiredField.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get requiredField;

  /// No description provided for @invalidNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid number'**
  String get invalidNumber;

  /// No description provided for @saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get saveChanges;

  /// No description provided for @savedChanges.
  ///
  /// In en, this message translates to:
  /// **'Changes saved.'**
  String get savedChanges;

  /// No description provided for @operatorSitesTitle.
  ///
  /// In en, this message translates to:
  /// **'My heritage sites'**
  String get operatorSitesTitle;

  /// No description provided for @operatorSitesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage the listings and ticket prices for the sites assigned to you.'**
  String get operatorSitesSubtitle;

  /// No description provided for @operatorAllSitesNote.
  ///
  /// In en, this message translates to:
  /// **'Manage every heritage site.'**
  String get operatorAllSitesNote;

  /// No description provided for @operatorNoSites.
  ///
  /// In en, this message translates to:
  /// **'No sites assigned'**
  String get operatorNoSites;

  /// No description provided for @operatorNoSitesBody.
  ///
  /// In en, this message translates to:
  /// **'Ask an administrator to link your operator account to a heritage site.'**
  String get operatorNoSitesBody;

  /// No description provided for @operatorSiteTitle.
  ///
  /// In en, this message translates to:
  /// **'Site details'**
  String get operatorSiteTitle;

  /// No description provided for @operatorNoTicketTypes.
  ///
  /// In en, this message translates to:
  /// **'No ticket types yet. Add one so visitors can book.'**
  String get operatorNoTicketTypes;

  /// No description provided for @operatorTicketTypeCount.
  ///
  /// In en, this message translates to:
  /// **'{count} ticket types'**
  String operatorTicketTypeCount(int count);

  /// No description provided for @operatorVisitsToday.
  ///
  /// In en, this message translates to:
  /// **'{count} visits today'**
  String operatorVisitsToday(int count);

  /// No description provided for @operatorVisitsTotal.
  ///
  /// In en, this message translates to:
  /// **'{count} total visits'**
  String operatorVisitsTotal(int count);

  /// No description provided for @operatorScanLog.
  ///
  /// In en, this message translates to:
  /// **'Scan log'**
  String get operatorScanLog;

  /// No description provided for @operatorScansTitle.
  ///
  /// In en, this message translates to:
  /// **'Recent scans'**
  String get operatorScansTitle;

  /// No description provided for @operatorScansEmpty.
  ///
  /// In en, this message translates to:
  /// **'No scans yet'**
  String get operatorScansEmpty;

  /// No description provided for @operatorScansEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Tickets scanned at your sites will appear here.'**
  String get operatorScansEmptyBody;

  /// No description provided for @operatorScannedBy.
  ///
  /// In en, this message translates to:
  /// **'Scanned by {name}'**
  String operatorScannedBy(String name);

  /// No description provided for @ticketTypes.
  ///
  /// In en, this message translates to:
  /// **'Ticket types'**
  String get ticketTypes;

  /// No description provided for @ticketTypeAdd.
  ///
  /// In en, this message translates to:
  /// **'Add ticket type'**
  String get ticketTypeAdd;

  /// No description provided for @ticketTypeEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit ticket type'**
  String get ticketTypeEdit;

  /// No description provided for @ticketTypeName.
  ///
  /// In en, this message translates to:
  /// **'Ticket name'**
  String get ticketTypeName;

  /// No description provided for @ticketTypeCategory.
  ///
  /// In en, this message translates to:
  /// **'Visitor category'**
  String get ticketTypeCategory;

  /// No description provided for @ticketTypePrice.
  ///
  /// In en, this message translates to:
  /// **'Price (NPR)'**
  String get ticketTypePrice;

  /// No description provided for @ticketTypeCapacity.
  ///
  /// In en, this message translates to:
  /// **'Daily capacity (optional)'**
  String get ticketTypeCapacity;

  /// No description provided for @ticketTypeCapacityHint.
  ///
  /// In en, this message translates to:
  /// **'Leave empty for unlimited'**
  String get ticketTypeCapacityHint;

  /// No description provided for @ticketTypeCapacityValue.
  ///
  /// In en, this message translates to:
  /// **'Capacity: {count}'**
  String ticketTypeCapacityValue(int count);

  /// No description provided for @ticketTypeUnlimited.
  ///
  /// In en, this message translates to:
  /// **'Unlimited'**
  String get ticketTypeUnlimited;

  /// No description provided for @ticketTypeActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get ticketTypeActive;

  /// No description provided for @ticketTypeInactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get ticketTypeInactive;

  /// No description provided for @ticketTypeCreated.
  ///
  /// In en, this message translates to:
  /// **'Ticket type created.'**
  String get ticketTypeCreated;

  /// No description provided for @ticketTypeUpdated.
  ///
  /// In en, this message translates to:
  /// **'Ticket type updated.'**
  String get ticketTypeUpdated;

  /// No description provided for @editListing.
  ///
  /// In en, this message translates to:
  /// **'Edit listing'**
  String get editListing;

  /// No description provided for @editListingTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit heritage site'**
  String get editListingTitle;

  /// No description provided for @siteName.
  ///
  /// In en, this message translates to:
  /// **'Site name'**
  String get siteName;

  /// No description provided for @siteNameNe.
  ///
  /// In en, this message translates to:
  /// **'Site name (Nepali)'**
  String get siteNameNe;

  /// No description provided for @siteDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get siteDescription;

  /// No description provided for @siteDescriptionNe.
  ///
  /// In en, this message translates to:
  /// **'Description (Nepali)'**
  String get siteDescriptionNe;

  /// No description provided for @siteAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get siteAddress;

  /// No description provided for @siteActive.
  ///
  /// In en, this message translates to:
  /// **'Published'**
  String get siteActive;

  /// No description provided for @adminConsole.
  ///
  /// In en, this message translates to:
  /// **'Admin console'**
  String get adminConsole;

  /// No description provided for @adminConsoleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Review submissions, manage operators and keep the platform healthy.'**
  String get adminConsoleSubtitle;

  /// No description provided for @adminSummaryPendingGems.
  ///
  /// In en, this message translates to:
  /// **'Pending gems'**
  String get adminSummaryPendingGems;

  /// No description provided for @adminSummaryBookingsToday.
  ///
  /// In en, this message translates to:
  /// **'Bookings today'**
  String get adminSummaryBookingsToday;

  /// No description provided for @adminSummaryRevenueToday.
  ///
  /// In en, this message translates to:
  /// **'Revenue today'**
  String get adminSummaryRevenueToday;

  /// No description provided for @adminSummaryOperators.
  ///
  /// In en, this message translates to:
  /// **'Operators'**
  String get adminSummaryOperators;

  /// No description provided for @adminGems.
  ///
  /// In en, this message translates to:
  /// **'Hidden gems'**
  String get adminGems;

  /// No description provided for @adminGemsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Review visitor submissions'**
  String get adminGemsSubtitle;

  /// No description provided for @adminSites.
  ///
  /// In en, this message translates to:
  /// **'Heritage places'**
  String get adminSites;

  /// No description provided for @adminSitesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Upload photos for each place'**
  String get adminSitesSubtitle;

  /// No description provided for @adminSiteSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search places...'**
  String get adminSiteSearchHint;

  /// No description provided for @adminSiteNoSites.
  ///
  /// In en, this message translates to:
  /// **'No heritage places found.'**
  String get adminSiteNoSites;

  /// No description provided for @adminSiteAddPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get adminSiteAddPhoto;

  /// No description provided for @adminSitePhotos.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get adminSitePhotos;

  /// No description provided for @adminSiteNoPhotos.
  ///
  /// In en, this message translates to:
  /// **'No photos yet.'**
  String get adminSiteNoPhotos;

  /// No description provided for @adminSitePhotoAdded.
  ///
  /// In en, this message translates to:
  /// **'Photo uploaded.'**
  String get adminSitePhotoAdded;

  /// No description provided for @adminSitePhotoRemoved.
  ///
  /// In en, this message translates to:
  /// **'Photo removed.'**
  String get adminSitePhotoRemoved;

  /// No description provided for @adminGemQueueEmpty.
  ///
  /// In en, this message translates to:
  /// **'No gems in this queue.'**
  String get adminGemQueueEmpty;

  /// No description provided for @adminGemSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search gems...'**
  String get adminGemSearchHint;

  /// No description provided for @adminGemBy.
  ///
  /// In en, this message translates to:
  /// **'By {name}'**
  String adminGemBy(String name);

  /// No description provided for @adminGemApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get adminGemApprove;

  /// No description provided for @adminGemReject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get adminGemReject;

  /// No description provided for @adminGemNeedsChanges.
  ///
  /// In en, this message translates to:
  /// **'Needs changes'**
  String get adminGemNeedsChanges;

  /// No description provided for @adminGemApproved.
  ///
  /// In en, this message translates to:
  /// **'Gem approved and XP awarded.'**
  String get adminGemApproved;

  /// No description provided for @adminGemRejected.
  ///
  /// In en, this message translates to:
  /// **'Gem rejected.'**
  String get adminGemRejected;

  /// No description provided for @adminGemNeedsChangesDone.
  ///
  /// In en, this message translates to:
  /// **'Sent back for changes.'**
  String get adminGemNeedsChangesDone;

  /// No description provided for @adminGemReviewBody.
  ///
  /// In en, this message translates to:
  /// **'Add a note for the submitter. Rejections and change requests need a short explanation.'**
  String get adminGemReviewBody;

  /// No description provided for @adminGemReviewNote.
  ///
  /// In en, this message translates to:
  /// **'Review note'**
  String get adminGemReviewNote;

  /// No description provided for @adminGemReviewNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Optional context for the submitter'**
  String get adminGemReviewNoteHint;

  /// No description provided for @adminGemReviewNoteRequired.
  ///
  /// In en, this message translates to:
  /// **'Explain what needs to change (at least 3 characters).'**
  String get adminGemReviewNoteRequired;

  /// No description provided for @adminConfirmDecision.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get adminConfirmDecision;

  /// No description provided for @adminBookings.
  ///
  /// In en, this message translates to:
  /// **'Bookings'**
  String get adminBookings;

  /// No description provided for @adminBookingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Search bookings and issue refunds'**
  String get adminBookingsSubtitle;

  /// No description provided for @adminBookingSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by booking, email or name'**
  String get adminBookingSearchHint;

  /// No description provided for @adminNoBookings.
  ///
  /// In en, this message translates to:
  /// **'No bookings found.'**
  String get adminNoBookings;

  /// No description provided for @adminBookingRef.
  ///
  /// In en, this message translates to:
  /// **'Booking #{id}'**
  String adminBookingRef(int id);

  /// No description provided for @adminBookingTickets.
  ///
  /// In en, this message translates to:
  /// **'{used} of {total} tickets used'**
  String adminBookingTickets(int used, int total);

  /// No description provided for @adminBookingRefund.
  ///
  /// In en, this message translates to:
  /// **'Refund booking'**
  String get adminBookingRefund;

  /// No description provided for @adminRefundTitle.
  ///
  /// In en, this message translates to:
  /// **'Refund booking #{id}'**
  String adminRefundTitle(int id);

  /// No description provided for @adminRefundBody.
  ///
  /// In en, this message translates to:
  /// **'Refund {amount} and cancel all valid tickets for this booking?'**
  String adminRefundBody(String amount);

  /// No description provided for @adminRefundReason.
  ///
  /// In en, this message translates to:
  /// **'Refund reason'**
  String get adminRefundReason;

  /// No description provided for @adminRefundReasonHint.
  ///
  /// In en, this message translates to:
  /// **'Explain why this booking is being refunded'**
  String get adminRefundReasonHint;

  /// No description provided for @adminRefundDone.
  ///
  /// In en, this message translates to:
  /// **'Booking refunded.'**
  String get adminRefundDone;

  /// No description provided for @adminUsers.
  ///
  /// In en, this message translates to:
  /// **'Users'**
  String get adminUsers;

  /// No description provided for @adminUsersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage traveler, operator and admin roles'**
  String get adminUsersSubtitle;

  /// No description provided for @adminUserSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by name or email'**
  String get adminUserSearchHint;

  /// No description provided for @adminNoUsers.
  ///
  /// In en, this message translates to:
  /// **'No users found.'**
  String get adminNoUsers;

  /// No description provided for @adminRole.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get adminRole;

  /// No description provided for @adminRoleTraveler.
  ///
  /// In en, this message translates to:
  /// **'Traveler'**
  String get adminRoleTraveler;

  /// No description provided for @adminRoleOperator.
  ///
  /// In en, this message translates to:
  /// **'Operator'**
  String get adminRoleOperator;

  /// No description provided for @adminRoleAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get adminRoleAdmin;

  /// No description provided for @adminRoleUpdated.
  ///
  /// In en, this message translates to:
  /// **'Role updated.'**
  String get adminRoleUpdated;

  /// No description provided for @adminEvents.
  ///
  /// In en, this message translates to:
  /// **'Festivals'**
  String get adminEvents;

  /// No description provided for @adminEventsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Edit festival details'**
  String get adminEventsSubtitle;

  /// No description provided for @adminEventSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search festivals...'**
  String get adminEventSearchHint;

  /// No description provided for @adminNoEvents.
  ///
  /// In en, this message translates to:
  /// **'No festivals found.'**
  String get adminNoEvents;

  /// No description provided for @adminEventEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit festival'**
  String get adminEventEditTitle;

  /// No description provided for @adminEventName.
  ///
  /// In en, this message translates to:
  /// **'Festival name'**
  String get adminEventName;

  /// No description provided for @adminEventNameNe.
  ///
  /// In en, this message translates to:
  /// **'Festival name (Nepali)'**
  String get adminEventNameNe;

  /// No description provided for @adminEventDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get adminEventDescription;

  /// No description provided for @adminEventNepaliDate.
  ///
  /// In en, this message translates to:
  /// **'Nepali date text'**
  String get adminEventNepaliDate;

  /// No description provided for @adminEventVerifiedBy.
  ///
  /// In en, this message translates to:
  /// **'Verified by'**
  String get adminEventVerifiedBy;

  /// No description provided for @adminEventVerifiedByHint.
  ///
  /// In en, this message translates to:
  /// **'Leave empty to mark this festival unverified'**
  String get adminEventVerifiedByHint;

  /// No description provided for @adminEventVerifiedByValue.
  ///
  /// In en, this message translates to:
  /// **'Verified by {name}'**
  String adminEventVerifiedByValue(String name);

  /// No description provided for @adminEventUnverified.
  ///
  /// In en, this message translates to:
  /// **'Not verified'**
  String get adminEventUnverified;

  /// No description provided for @adminEventActive.
  ///
  /// In en, this message translates to:
  /// **'Published'**
  String get adminEventActive;

  /// No description provided for @adminEventUpdated.
  ///
  /// In en, this message translates to:
  /// **'Festival updated.'**
  String get adminEventUpdated;

  /// No description provided for @adminHotels.
  ///
  /// In en, this message translates to:
  /// **'Hotels'**
  String get adminHotels;

  /// No description provided for @adminHotelsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Verify hotel licences'**
  String get adminHotelsSubtitle;

  /// No description provided for @adminHotelsUnverifiedOnly.
  ///
  /// In en, this message translates to:
  /// **'Needs verification'**
  String get adminHotelsUnverifiedOnly;

  /// No description provided for @adminHotelsAll.
  ///
  /// In en, this message translates to:
  /// **'All hotels'**
  String get adminHotelsAll;

  /// No description provided for @adminNoHotels.
  ///
  /// In en, this message translates to:
  /// **'No hotels found.'**
  String get adminNoHotels;

  /// No description provided for @adminHotelUnverified.
  ///
  /// In en, this message translates to:
  /// **'Unverified'**
  String get adminHotelUnverified;

  /// No description provided for @adminHotelVerify.
  ///
  /// In en, this message translates to:
  /// **'Verify licence'**
  String get adminHotelVerify;

  /// No description provided for @adminHotelUnverify.
  ///
  /// In en, this message translates to:
  /// **'Remove verification'**
  String get adminHotelUnverify;

  /// No description provided for @adminHotelVerifiedDone.
  ///
  /// In en, this message translates to:
  /// **'Hotel verified.'**
  String get adminHotelVerifiedDone;

  /// No description provided for @adminHotelUnverifiedDone.
  ///
  /// In en, this message translates to:
  /// **'Verification removed.'**
  String get adminHotelUnverifiedDone;

  /// No description provided for @adminAudit.
  ///
  /// In en, this message translates to:
  /// **'Audit log'**
  String get adminAudit;

  /// No description provided for @adminAuditSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Every operator and admin action'**
  String get adminAuditSubtitle;

  /// No description provided for @adminAuditSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search actions, actors or targets'**
  String get adminAuditSearchHint;

  /// No description provided for @adminNoAudit.
  ///
  /// In en, this message translates to:
  /// **'No audit entries found.'**
  String get adminNoAudit;

  /// No description provided for @adminAuditBy.
  ///
  /// In en, this message translates to:
  /// **'By {name}'**
  String adminAuditBy(String name);

  /// No description provided for @adminAuditSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get adminAuditSystem;

  /// No description provided for @adminAuditTarget.
  ///
  /// In en, this message translates to:
  /// **'{type} #{id}'**
  String adminAuditTarget(String type, int id);

  /// No description provided for @gemCaptureTitle.
  ///
  /// In en, this message translates to:
  /// **'Capture a gem'**
  String get gemCaptureTitle;

  /// No description provided for @gemDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Gem details'**
  String get gemDetailsTitle;

  /// No description provided for @gpsLocating.
  ///
  /// In en, this message translates to:
  /// **'Locating…'**
  String get gpsLocating;

  /// No description provided for @gpsAccuracy.
  ///
  /// In en, this message translates to:
  /// **'±{metres} m'**
  String gpsAccuracy(String metres);

  /// No description provided for @gpsGood.
  ///
  /// In en, this message translates to:
  /// **'Location ready (±{metres} m)'**
  String gpsGood(String metres);

  /// No description provided for @gpsWeak.
  ///
  /// In en, this message translates to:
  /// **'Weak location (±{metres} m)'**
  String gpsWeak(String metres);

  /// No description provided for @gpsMoveOutside.
  ///
  /// In en, this message translates to:
  /// **'Move to an open area to improve accuracy.'**
  String get gpsMoveOutside;

  /// No description provided for @gpsWeakContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue with weaker location'**
  String get gpsWeakContinue;

  /// No description provided for @gpsWeakHint.
  ///
  /// In en, this message translates to:
  /// **'You can continue after 45 seconds with a weaker fix.'**
  String get gpsWeakHint;

  /// No description provided for @locationPermissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Location is needed'**
  String get locationPermissionTitle;

  /// No description provided for @locationPermissionBody.
  ///
  /// In en, this message translates to:
  /// **'We use your location only to mark the place you photograph.'**
  String get locationPermissionBody;

  /// No description provided for @locationServiceOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Location is off'**
  String get locationServiceOffTitle;

  /// No description provided for @locationServiceOffBody.
  ///
  /// In en, this message translates to:
  /// **'Turn on device location so the photo can be pinned to the right place.'**
  String get locationServiceOffBody;

  /// No description provided for @openSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get openSettings;

  /// No description provided for @cameraUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Camera unavailable on this device.'**
  String get cameraUnavailable;

  /// No description provided for @cameraPermissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Camera permission needed'**
  String get cameraPermissionTitle;

  /// No description provided for @cameraPermissionBody.
  ///
  /// In en, this message translates to:
  /// **'Allow camera access to photograph hidden gems.'**
  String get cameraPermissionBody;

  /// No description provided for @captureGuidance.
  ///
  /// In en, this message translates to:
  /// **'Do not photograph faces or private places.'**
  String get captureGuidance;

  /// No description provided for @addAnotherPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add another photo'**
  String get addAnotherPhoto;

  /// No description provided for @photoCount.
  ///
  /// In en, this message translates to:
  /// **'{count} of 3 photos'**
  String photoCount(int count);

  /// No description provided for @placeNameOptional.
  ///
  /// In en, this message translates to:
  /// **'Place name (optional)'**
  String get placeNameOptional;

  /// No description provided for @noteOptional.
  ///
  /// In en, this message translates to:
  /// **'Why is it special? (optional)'**
  String get noteOptional;

  /// No description provided for @sacredPrivate.
  ///
  /// In en, this message translates to:
  /// **'Sacred or private'**
  String get sacredPrivate;

  /// No description provided for @sacredPrivateHint.
  ///
  /// In en, this message translates to:
  /// **'An editor will review this carefully before it is public.'**
  String get sacredPrivateHint;

  /// No description provided for @reviewNotice.
  ///
  /// In en, this message translates to:
  /// **'An editor reviews this before it is public.'**
  String get reviewNotice;

  /// No description provided for @gotIt.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get gotIt;

  /// No description provided for @backgroundTipTitle.
  ///
  /// In en, this message translates to:
  /// **'Send gems in the background'**
  String get backgroundTipTitle;

  /// No description provided for @backgroundTipBody.
  ///
  /// In en, this message translates to:
  /// **'Allow Heritage to run in the background so pending gems upload even when the app is closed.'**
  String get backgroundTipBody;

  /// No description provided for @editorClearFlags.
  ///
  /// In en, this message translates to:
  /// **'Clear selected flags'**
  String get editorClearFlags;

  /// No description provided for @deletePendingGem.
  ///
  /// In en, this message translates to:
  /// **'Withdraw'**
  String get deletePendingGem;

  /// No description provided for @deletePendingConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this gem from the review queue? This cannot be undone.'**
  String get deletePendingConfirm;

  /// No description provided for @adjustPin.
  ///
  /// In en, this message translates to:
  /// **'Adjust pin'**
  String get adjustPin;

  /// No description provided for @adjustPinHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the map to move the pin onto the place you photographed.'**
  String get adjustPinHint;

  /// No description provided for @pinAdjusted.
  ///
  /// In en, this message translates to:
  /// **'Pin adjusted'**
  String get pinAdjusted;

  /// No description provided for @pinDistance.
  ///
  /// In en, this message translates to:
  /// **'Pin moved {metres} m'**
  String pinDistance(String metres);

  /// No description provided for @pinOnlineOnly.
  ///
  /// In en, this message translates to:
  /// **'Map tiles need an internet connection. Reconnect to adjust the pin.'**
  String get pinOnlineOnly;

  /// No description provided for @saveBanner.
  ///
  /// In en, this message translates to:
  /// **'Saved, will send automatically'**
  String get saveBanner;

  /// No description provided for @syncDraft.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get syncDraft;

  /// No description provided for @syncPending.
  ///
  /// In en, this message translates to:
  /// **'Pending sync'**
  String get syncPending;

  /// No description provided for @syncUploading.
  ///
  /// In en, this message translates to:
  /// **'Sending'**
  String get syncUploading;

  /// No description provided for @syncFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed, will retry'**
  String get syncFailed;

  /// No description provided for @syncRejected.
  ///
  /// In en, this message translates to:
  /// **'Could not send'**
  String get syncRejected;

  /// No description provided for @syncSent.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get syncSent;

  /// No description provided for @syncInReview.
  ///
  /// In en, this message translates to:
  /// **'In review'**
  String get syncInReview;

  /// No description provided for @syncPublished.
  ///
  /// In en, this message translates to:
  /// **'Published'**
  String get syncPublished;

  /// No description provided for @syncNotAccepted.
  ///
  /// In en, this message translates to:
  /// **'Not accepted'**
  String get syncNotAccepted;

  /// No description provided for @syncRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry now'**
  String get syncRetry;

  /// No description provided for @syncDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete draft'**
  String get syncDelete;

  /// No description provided for @syncRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh status'**
  String get syncRefresh;

  /// No description provided for @memories.
  ///
  /// In en, this message translates to:
  /// **'Memories'**
  String get memories;

  /// No description provided for @memoriesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No memories yet. Swipe down and take a photo.'**
  String get memoriesEmpty;

  /// No description provided for @sendNow.
  ///
  /// In en, this message translates to:
  /// **'Send now'**
  String get sendNow;

  /// No description provided for @categoryFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get categoryFood;

  /// No description provided for @categoryCraft.
  ///
  /// In en, this message translates to:
  /// **'Craft'**
  String get categoryCraft;

  /// No description provided for @manualEntryFallback.
  ///
  /// In en, this message translates to:
  /// **'Enter location manually instead'**
  String get manualEntryFallback;

  /// No description provided for @submittingPhoto.
  ///
  /// In en, this message translates to:
  /// **'Saving photo…'**
  String get submittingPhoto;

  /// No description provided for @gemSavedNoPhotos.
  ///
  /// In en, this message translates to:
  /// **'No saved photos found for this gem.'**
  String get gemSavedNoPhotos;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @gemSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search hidden gems...'**
  String get gemSearchHint;

  /// No description provided for @gemFilters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get gemFilters;

  /// No description provided for @gemFilterCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get gemFilterCategory;

  /// No description provided for @leaderboardTopTravelers.
  ///
  /// In en, this message translates to:
  /// **'Top travelers'**
  String get leaderboardTopTravelers;

  /// No description provided for @leaderboardViewAll.
  ///
  /// In en, this message translates to:
  /// **'View leaderboard'**
  String get leaderboardViewAll;

  /// No description provided for @calendarTitle.
  ///
  /// In en, this message translates to:
  /// **'Festival calendar'**
  String get calendarTitle;

  /// No description provided for @calendarClearFilter.
  ///
  /// In en, this message translates to:
  /// **'Show all festivals'**
  String get calendarClearFilter;

  /// No description provided for @calendarNoEventsOnDay.
  ///
  /// In en, this message translates to:
  /// **'No festivals on this day'**
  String get calendarNoEventsOnDay;

  /// No description provided for @calendarEventCount.
  ///
  /// In en, this message translates to:
  /// **'{count} festivals'**
  String calendarEventCount(int count);

  /// No description provided for @friendsTitle.
  ///
  /// In en, this message translates to:
  /// **'Friends'**
  String get friendsTitle;

  /// No description provided for @friendsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Travel together and share places.'**
  String get friendsSubtitle;

  /// No description provided for @addFriend.
  ///
  /// In en, this message translates to:
  /// **'Add friend'**
  String get addFriend;

  /// No description provided for @addFriendHint.
  ///
  /// In en, this message translates to:
  /// **'Name, nickname or email'**
  String get addFriendHint;

  /// No description provided for @incomingRequests.
  ///
  /// In en, this message translates to:
  /// **'Requests'**
  String get incomingRequests;

  /// No description provided for @noFriends.
  ///
  /// In en, this message translates to:
  /// **'No friends yet'**
  String get noFriends;

  /// No description provided for @noFriendsBody.
  ///
  /// In en, this message translates to:
  /// **'Add a friend to chat and share trips.'**
  String get noFriendsBody;

  /// No description provided for @accept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get accept;

  /// No description provided for @decline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get decline;

  /// No description provided for @removeFriend.
  ///
  /// In en, this message translates to:
  /// **'Remove friend'**
  String get removeFriend;

  /// No description provided for @chatTitle.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get chatTitle;

  /// No description provided for @noConversations.
  ///
  /// In en, this message translates to:
  /// **'No conversations yet'**
  String get noConversations;

  /// No description provided for @noConversationsBody.
  ///
  /// In en, this message translates to:
  /// **'Open a friend from Friends to start chatting.'**
  String get noConversationsBody;

  /// No description provided for @messageHint.
  ///
  /// In en, this message translates to:
  /// **'Write a message...'**
  String get messageHint;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @shareSite.
  ///
  /// In en, this message translates to:
  /// **'Share site'**
  String get shareSite;

  /// No description provided for @shareTrek.
  ///
  /// In en, this message translates to:
  /// **'Share trek'**
  String get shareTrek;

  /// No description provided for @shareEvent.
  ///
  /// In en, this message translates to:
  /// **'Share festival'**
  String get shareEvent;

  /// No description provided for @friendAdded.
  ///
  /// In en, this message translates to:
  /// **'Friend added.'**
  String get friendAdded;

  /// No description provided for @friendRequestSent.
  ///
  /// In en, this message translates to:
  /// **'Friend request sent.'**
  String get friendRequestSent;

  /// No description provided for @requestAccepted.
  ///
  /// In en, this message translates to:
  /// **'Friend request accepted.'**
  String get requestAccepted;

  /// No description provided for @requestDeclined.
  ///
  /// In en, this message translates to:
  /// **'Friend request declined.'**
  String get requestDeclined;

  /// No description provided for @friendRemoved.
  ///
  /// In en, this message translates to:
  /// **'Friend removed.'**
  String get friendRemoved;

  /// No description provided for @chatWithFriend.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get chatWithFriend;

  /// No description provided for @viewTrip.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get viewTrip;

  /// No description provided for @esewaTestMode.
  ///
  /// In en, this message translates to:
  /// **'eSewa test mode'**
  String get esewaTestMode;

  /// No description provided for @esewaTestModeBody.
  ///
  /// In en, this message translates to:
  /// **'Developer mode is on. Use eSewa ID 9711111111, password Nepal@123 and MPIN 1122.'**
  String get esewaTestModeBody;

  /// No description provided for @esewaAppMissing.
  ///
  /// In en, this message translates to:
  /// **'eSewa app not found. Opening web checkout instead.'**
  String get esewaAppMissing;

  /// No description provided for @shareTrip.
  ///
  /// In en, this message translates to:
  /// **'Share a place'**
  String get shareTrip;

  /// No description provided for @sharedTrip.
  ///
  /// In en, this message translates to:
  /// **'Shared place'**
  String get sharedTrip;

  /// No description provided for @openShared.
  ///
  /// In en, this message translates to:
  /// **'Open shared place'**
  String get openShared;

  /// No description provided for @esewaFlowIntent.
  ///
  /// In en, this message translates to:
  /// **'eSewa app'**
  String get esewaFlowIntent;

  /// No description provided for @esewaFlowEpay.
  ///
  /// In en, this message translates to:
  /// **'Web checkout'**
  String get esewaFlowEpay;

  /// No description provided for @developerFlowHint.
  ///
  /// In en, this message translates to:
  /// **'Choose how the developer checkout opens.'**
  String get developerFlowHint;

  /// No description provided for @locationOnboardingTitle.
  ///
  /// In en, this message translates to:
  /// **'Location makes the photo useful'**
  String get locationOnboardingTitle;

  /// No description provided for @locationOnboardingBody.
  ///
  /// In en, this message translates to:
  /// **'We read your location only when you take a photo. Editors use it as the starting pin and can move it later. Choose \"While using the app\".'**
  String get locationOnboardingBody;

  /// No description provided for @allowLocation.
  ///
  /// In en, this message translates to:
  /// **'Allow location'**
  String get allowLocation;

  /// No description provided for @maybeLater.
  ///
  /// In en, this message translates to:
  /// **'Maybe later'**
  String get maybeLater;

  /// No description provided for @previewLocationSaved.
  ///
  /// In en, this message translates to:
  /// **'Location saved'**
  String get previewLocationSaved;

  /// No description provided for @saveToPhone.
  ///
  /// In en, this message translates to:
  /// **'Save to phone'**
  String get saveToPhone;

  /// No description provided for @sendToHiddenGems.
  ///
  /// In en, this message translates to:
  /// **'Send to Hidden Gems'**
  String get sendToHiddenGems;

  /// No description provided for @sentToHiddenGems.
  ///
  /// In en, this message translates to:
  /// **'Sent to Hidden Gems. It will upload when you are online.'**
  String get sentToHiddenGems;

  /// No description provided for @discardPhotoTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard this photo?'**
  String get discardPhotoTitle;

  /// No description provided for @discardPhoto.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discardPhoto;

  /// No description provided for @photoSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved to your phone'**
  String get photoSaved;

  /// No description provided for @photoSaveDenied.
  ///
  /// In en, this message translates to:
  /// **'Allow photo access in Settings to save to your phone.'**
  String get photoSaveDenied;

  /// No description provided for @photoSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the photo. Try again.'**
  String get photoSaveFailed;

  /// No description provided for @capturePrivacyHint.
  ///
  /// In en, this message translates to:
  /// **'Do not photograph faces or private places.'**
  String get capturePrivacyHint;

  /// No description provided for @flash.
  ///
  /// In en, this message translates to:
  /// **'Flash'**
  String get flash;

  /// No description provided for @flipCamera.
  ///
  /// In en, this message translates to:
  /// **'Flip camera'**
  String get flipCamera;

  /// No description provided for @editorDetailsHint.
  ///
  /// In en, this message translates to:
  /// **'Fill in the details from the photo and move the pin if the photo was taken from a distance.'**
  String get editorDetailsHint;

  /// No description provided for @editorPlaceName.
  ///
  /// In en, this message translates to:
  /// **'Place name'**
  String get editorPlaceName;

  /// No description provided for @editorDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get editorDescription;

  /// No description provided for @editorPin.
  ///
  /// In en, this message translates to:
  /// **'Pin coordinates'**
  String get editorPin;

  /// No description provided for @editorDetailsRequired.
  ///
  /// In en, this message translates to:
  /// **'A name and category are required before publishing.'**
  String get editorDetailsRequired;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @markAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all as read'**
  String get markAllRead;

  /// No description provided for @noNotifications.
  ///
  /// In en, this message translates to:
  /// **'No notifications yet'**
  String get noNotifications;

  /// No description provided for @noNotificationsBody.
  ///
  /// In en, this message translates to:
  /// **'Friend requests, upcoming festivals and new heritage finds will appear here.'**
  String get noNotificationsBody;

  /// No description provided for @friendRequestNotificationTitle.
  ///
  /// In en, this message translates to:
  /// **'Friend request'**
  String get friendRequestNotificationTitle;

  /// No description provided for @friendRequestNotificationBody.
  ///
  /// In en, this message translates to:
  /// **'{name} wants to be your friend.'**
  String friendRequestNotificationBody(String name);

  /// No description provided for @friendAcceptedNotificationTitle.
  ///
  /// In en, this message translates to:
  /// **'Friend request accepted'**
  String get friendAcceptedNotificationTitle;

  /// No description provided for @friendAcceptedNotificationBody.
  ///
  /// In en, this message translates to:
  /// **'{name} accepted your friend request.'**
  String friendAcceptedNotificationBody(String name);

  /// No description provided for @upcomingFestivalNotificationTitle.
  ///
  /// In en, this message translates to:
  /// **'Upcoming festival'**
  String get upcomingFestivalNotificationTitle;

  /// No description provided for @festivalNotificationBody.
  ///
  /// In en, this message translates to:
  /// **'{name} · {city}'**
  String festivalNotificationBody(String name, String city);

  /// No description provided for @newHiddenGemNotificationTitle.
  ///
  /// In en, this message translates to:
  /// **'New hidden gem'**
  String get newHiddenGemNotificationTitle;

  /// No description provided for @newHiddenGemNotificationBody.
  ///
  /// In en, this message translates to:
  /// **'A new hidden gem was added: {name}.'**
  String newHiddenGemNotificationBody(String name);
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
      <String>['en', 'ne'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ne':
      return AppLocalizationsNe();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
