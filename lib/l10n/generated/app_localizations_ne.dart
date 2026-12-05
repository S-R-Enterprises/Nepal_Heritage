// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Nepali (`ne`).
class AppLocalizationsNe extends AppLocalizations {
  AppLocalizationsNe([String locale = 'ne']) : super(locale);

  @override
  String get appTitle => 'नेपाल हेरिटेज';

  @override
  String get tagline => 'अन्वेषण · खोज · संरक्षण';

  @override
  String get welcomeHeadline => 'नेपालको सम्पदा चिन्नुहोस्, एक यात्रामा';

  @override
  String get welcomeBody =>
      'नेपालभरका सम्पदा स्थल, लुकेका रत्न र चाडपर्व खोज्नुहोस्। टिकट बुक गर्नुहोस्, छाप संकलन गर्नुहोस् र सम्मानका साथ यात्रा गर्नुहोस्।';

  @override
  String get getStarted => 'सुरु गर्नुहोस्';

  @override
  String get login => 'लग इन';

  @override
  String get register => 'दर्ता';

  @override
  String get skip => 'छोड्नुहोस्';

  @override
  String get next => 'अर्को';

  @override
  String get back => 'पछाडि';

  @override
  String get backToHiddenGems => 'लुकेका रत्नमा फर्कनुहोस्';

  @override
  String get onboardingOneTitle => 'जीवित सम्पदा अन्वेषण गर्नुहोस्';

  @override
  String get onboardingOneBody =>
      'सात सम्पदा क्षेत्र, प्राचीन मन्दिर र शान्त आँगन — सबै तपाईंको खल्तीमा।';

  @override
  String get onboardingTwoTitle => 'लुकेका रत्न भेट्नुहोस्';

  @override
  String get onboardingTwoBody =>
      'गाइडबुकले नभेट्ने दृश्य बिन्दु, भोजनालय र ट्रेलसम्म स्थानीय सुझाव पछ्याउनुहोस्।';

  @override
  String get onboardingThreeTitle => 'फिर्ता दिने यात्रा';

  @override
  String get onboardingThreeBody =>
      'प्रत्येक प्रमाणित भ्रमणले XP, ब्याज र लिडरबोर्डमा स्थान कमाउँछ।';

  @override
  String get signIn => 'साइन इन';

  @override
  String get createAccount => 'खाता बनाउनुहोस्';

  @override
  String get welcomeBack => 'स्वागत छ';

  @override
  String get joinUs => 'नेपाल हेरिटेजमा सामेल हुनुहोस्';

  @override
  String get email => 'इमेल';

  @override
  String get password => 'पासवर्ड';

  @override
  String get showPassword => 'पासवर्ड देखाउनुहोस्';

  @override
  String get hidePassword => 'पासवर्ड लुकाउनुहोस्';

  @override
  String get confirmPassword => 'पासवर्ड पुष्टि गर्नुहोस्';

  @override
  String get passwordsDoNotMatch => 'पासवर्डहरू मिलेनन्';

  @override
  String get fullName => 'पूरा नाम';

  @override
  String get country => 'देश';

  @override
  String get phoneOptional => 'फोन (वैकल्पिक)';

  @override
  String get forgotPassword => 'पासवर्ड बिर्सनुभयो?';

  @override
  String get signInWithGoogle => 'Google बाट जारी राख्नुहोस्';

  @override
  String get signInWithFacebook => 'Facebook बाट जारी राख्नुहोस्';

  @override
  String get noAccount => 'नयाँ हुनुहुन्छ?';

  @override
  String get haveAccount => 'पहिले नै खाता छ?';

  @override
  String get or => 'वा';

  @override
  String get emailRequired => 'इमेल लेख्नुहोस्';

  @override
  String get emailInvalid => 'मान्य इमेल लेख्नुहोस्';

  @override
  String get passwordRequired => 'पासवर्ड लेख्नुहोस्';

  @override
  String get passwordShort => 'कम्तीमा ८ अक्षर प्रयोग गर्नुहोस्';

  @override
  String get nameRequired => 'नाम लेख्नुहोस्';

  @override
  String get countryRequired => 'देश छान्नुहोस्';

  @override
  String get authError =>
      'साइन इन असफल भयो। विवरण जाँच गरी पुनः प्रयास गर्नुहोस्।';

  @override
  String get resetEmailSent => 'पासवर्ड रिसेट इमेल पठाइयो।';

  @override
  String get home => 'गृह';

  @override
  String get gems => 'रत्न';

  @override
  String get festivals => 'चाडपर्व';

  @override
  String get tickets => 'टिकट';

  @override
  String get profile => 'प्रोफाइल';

  @override
  String helloName(String name) {
    return 'नमस्ते, $name';
  }

  @override
  String get discover => 'नेपालको सम्पदा चिन्नुहोस्';

  @override
  String get searchHint => 'स्थल, ट्रेक, चाडपर्व खोज्नुहोस्...';

  @override
  String get yourProgress => 'तपाईंको प्रगति';

  @override
  String levelLine(int level, String name) {
    return 'स्तर $level · $name';
  }

  @override
  String xpProgress(int xp, int next) {
    return '$xp / $next XP';
  }

  @override
  String get leaderboard => 'लिडरबोर्ड';

  @override
  String get leaderboardEmpty =>
      'अहिले कुनै क्रमाङ्क छैन — XP कमाउन अन्वेषण सुरु गर्नुहोस्!';

  @override
  String get leaderboardOptInHint =>
      'यहाँ आफ्नो स्थान हेर्न प्रगतिमा सहमति दिनुहोस्।';

  @override
  String get leaderboardUnavailable => 'लिडरबोर्ड अहिले उपलब्ध छैन।';

  @override
  String get buyTickets => 'टिकट किन्नुहोस्';

  @override
  String get seeAll => 'सबै हेर्नुहोस्';

  @override
  String get verified => 'प्रमाणित';

  @override
  String get heritageSites => 'सम्पदा स्थल';

  @override
  String get trekkingRoutes => 'ट्रेकिङ मार्ग';

  @override
  String get upcomingFestival => 'आगामी चाड';

  @override
  String get hiddenGems => 'लुकेका रत्न';

  @override
  String get gemsNearby => 'नजिकका रत्न';

  @override
  String get nearMe => 'मेरो नजिक';

  @override
  String get locationDenied => 'नजिकका रत्न देखाउन लोकेशन अनुमति आवश्यक छ।';

  @override
  String distanceAway(String km) {
    return '$km किमी टाढा';
  }

  @override
  String get viewDetails => 'विवरण हेर्नुहोस्';

  @override
  String get search => 'खोज';

  @override
  String get all => 'सबै';

  @override
  String get sites => 'सम्पदा';

  @override
  String get treks => 'ट्रेकिङ';

  @override
  String get events => 'कार्यक्रम';

  @override
  String get noResults => 'तपाईंको खोजसँग केही मिलेन।';

  @override
  String get retry => 'पुनः प्रयास';

  @override
  String get genericError => 'केही गडबड भयो। कृपया पुनः प्रयास गर्नुहोस्।';

  @override
  String get networkError =>
      'सर्भरसम्म पुग्न सकिएन। जडान जाँच गरी फेरि प्रयास गर्नुहोस्।';

  @override
  String get about => 'बारेमा';

  @override
  String get highlights => 'मुख्य आकर्षण';

  @override
  String get nearbyHotels => 'नजिकका होटल';

  @override
  String get entryPrices => 'प्रवेश शुल्क';

  @override
  String ticketCapacity(int count) {
    return 'दैनिक क्षमता: $count';
  }

  @override
  String get locallyOwned => 'स्थानीय स्वामित्व';

  @override
  String get sponsored => 'प्रायोजित';

  @override
  String get licenseVerified => 'इजाजतपत्र प्रमाणित';

  @override
  String get visitWebsite => 'वेबसाइट हेर्नुहोस्';

  @override
  String priceFrom(String price) {
    return 'रु $price देखि';
  }

  @override
  String get bookNow => 'अहिले बुक गर्नुहोस्';

  @override
  String get bookingSoon => 'टिकट बुकिङ अर्को चरणमा खुल्नेछ।';

  @override
  String get unesco => 'युनेस्को सम्पदा';

  @override
  String get heritageDurbarSquare => 'दरबार क्षेत्र';

  @override
  String get heritageStupa => 'स्तूप';

  @override
  String get heritageTemple => 'मन्दिर';

  @override
  String get heritagePalace => 'दरबार';

  @override
  String get heritageMonastery => 'गुम्बा';

  @override
  String get heritageFort => 'किल्ला';

  @override
  String get heritageMuseum => 'संग्रहालय';

  @override
  String get heritageOther => 'सम्पदा स्थल';

  @override
  String get planTrip => 'चाड यात्रा योजना बनाउनुहोस्';

  @override
  String get schedule => 'तालिका';

  @override
  String dayNumber(int day) {
    return 'दिन $day';
  }

  @override
  String festivalDates(String start, String end) {
    return '$start – $end';
  }

  @override
  String get city => 'सहर';

  @override
  String get difficulty => 'कठिनाई';

  @override
  String get duration => 'अवधि';

  @override
  String daysCount(int days) {
    return '$days दिन';
  }

  @override
  String get dayCount => '१ दिन';

  @override
  String get region => 'क्षेत्र';

  @override
  String get difficultyEasy => 'सजिलो';

  @override
  String get difficultyModerate => 'मध्यम';

  @override
  String get difficultyHard => 'कठिन';

  @override
  String get submitGem => 'रत्न पेश गर्नुहोस्';

  @override
  String get submitGemBody =>
      'संरक्षण गर्न लायक स्थान साझा गर्नुहोस्। प्रकाशन अघि सम्पादकले प्रत्येक पेशकश समीक्षा गर्छन्।';

  @override
  String get gemName => 'स्थानको नाम';

  @override
  String get gemDescription => 'यो किन विशेष छ?';

  @override
  String get category => 'श्रेणी';

  @override
  String get location => 'स्थान';

  @override
  String get pickOnMap => 'पिन राख्न नक्सामा ट्याप गर्नुहोस्';

  @override
  String get latitude => 'अक्षांश';

  @override
  String get longitude => 'देशान्तर';

  @override
  String get latitudeRequired => '-90 देखि 90 बीचको अक्षांश राख्नुहोस्';

  @override
  String get longitudeRequired => '-180 देखि 180 बीचको देशान्तर राख्नुहोस्';

  @override
  String get descriptionTooShort => 'कम्तीमा २० अक्षर लेख्नुहोस्';

  @override
  String get photoRequired => 'कम्तीमा एउटा फोटो थप्नुहोस्';

  @override
  String get photoUploadFailed => 'फोटो अपलोड भएन। फेरि प्रयास गर्नुहोस्।';

  @override
  String get photos => 'फोटोहरू';

  @override
  String get addPhoto => 'फोटो थप्नुहोस्';

  @override
  String get remove => 'हटाउनुहोस्';

  @override
  String get submit => 'पेश गर्नुहोस्';

  @override
  String get submitting => 'पेश गर्दै...';

  @override
  String get gemSubmitted => 'धन्यवाद! तपाईंको रत्न समीक्षाको प्रतीक्षामा छ।';

  @override
  String get mySubmissions => 'मेरा पेशकशहरू';

  @override
  String get statusPending => 'विचाराधीन';

  @override
  String get statusApproved => 'स्वीकृत';

  @override
  String get statusRejected => 'अस्वीकृत';

  @override
  String get statusNeedsChanges => 'सुधार आवश्यक';

  @override
  String get noGems => 'यहाँ अझै लुकेका रत्न छैनन्।';

  @override
  String get categories => 'श्रेणीहरू';

  @override
  String get categoryViewpoint => 'दृश्य बिन्दु';

  @override
  String get categoryTemple => 'मन्दिर';

  @override
  String get categoryEatery => 'भोजनालय';

  @override
  String get categoryTrail => 'ट्रेल';

  @override
  String get categoryOther => 'अन्य';

  @override
  String get myTickets => 'मेरा टिकट';

  @override
  String get noTickets => 'अझै टिकट छैन।';

  @override
  String get noTicketsBody => 'बुकिङ पछि तपाईंका QR टिकट यहाँ देखिनेछन्।';

  @override
  String get travelPassport => 'यात्रा पासपोर्ट';

  @override
  String get passportStamps => 'पासपोर्ट छापहरू';

  @override
  String get noStamps => 'तपाईंको पासपोर्ट पहिलो छापको प्रतीक्षामा छ।';

  @override
  String get recentActivity => 'हालैका गतिविधिहरू';

  @override
  String get myBadges => 'मेरा ब्याज';

  @override
  String get noBadges =>
      'अझै ब्याज छैन। संकलन सुरु गर्न पहिलो भ्रमण स्क्यान गर्नुहोस्।';

  @override
  String get statsVisits => 'भ्रमण';

  @override
  String get statsSites => 'स्थल';

  @override
  String get statsBadges => 'ब्याज';

  @override
  String get statsTreks => 'ट्रेक';

  @override
  String get allTravelers => 'सबै यात्री';

  @override
  String get yourRank => 'तपाईंको स्थान';

  @override
  String get notOptedIn => 'सामेल हुन प्रोफाइलमा लिडरबोर्ड खोल्नुहोस्।';

  @override
  String xpLabel(int xp) {
    return '$xp XP';
  }

  @override
  String get xpPoints => 'XP';

  @override
  String get memberRole => 'सदस्य';

  @override
  String get profileSettings => 'प्रोफाइल सेटिङ';

  @override
  String get nickname => 'उपनाम';

  @override
  String get nicknameHint => 'लिडरबोर्डमा देखिने';

  @override
  String get language => 'भाषा';

  @override
  String get english => 'अंग्रेजी';

  @override
  String get nepali => 'नेपाली';

  @override
  String get leaderboardOptIn => 'मलाई लिडरबोर्डमा देखाउनुहोस्';

  @override
  String get save => 'सुरक्षित गर्नुहोस्';

  @override
  String get saved => 'सुरक्षित भयो';

  @override
  String get signOut => 'साइन आउट';

  @override
  String get signOutConfirm => 'नेपाल हेरिटेजबाट साइन आउट गर्ने?';

  @override
  String get adminGemReviewFlags => 'समीक्षा गर्ने संकेतहरू';

  @override
  String signOutUnsentWarning(int count) {
    return '$count वटा जेमहरू सिङ्क हुन बाँकी छन्। तपाईं फेरि साइन इन नगरेसम्म तिनीहरू यसै उपकरणमा रहनेछन्।';
  }

  @override
  String get deleteAccount => 'खाता मेट्नुहोस्';

  @override
  String get deleteAccountConfirm =>
      'यसले तपाईंको व्यक्तिगत डाटा हटाउँछ र फिर्ता गर्न सकिँदैन। जारी राख्ने?';

  @override
  String get cancel => 'रद्द गर्नुहोस्';

  @override
  String get delete => 'मेट्नुहोस्';

  @override
  String get accountDeleted => 'तपाईंको खाता मेटियो।';

  @override
  String get setupTitle => 'Firebase जडान गर्नुहोस्';

  @override
  String get setupBody =>
      'आफ्नो Firebase प्रोजेक्ट कन्फिगरेसन थप्नुहोस्, त्यसपछि एप पुनः सुरु गर्नुहोस्। ठ्याक्कै चरणहरू README.md मा हेर्नुहोस्।';

  @override
  String get firebaseNotConfigured => 'यो बिल्डमा Firebase कन्फिगर गरिएको छैन।';

  @override
  String get configError => 'कन्फिगरेसन आवश्यक';

  @override
  String points(int points) {
    return '+$points XP';
  }

  @override
  String get seeOnMap => 'नक्सामा खोल्नुहोस्';

  @override
  String coordinates(String lat, String lng) {
    return '$lat, $lng';
  }

  @override
  String byName(String name) {
    return '$name द्वारा';
  }

  @override
  String get reviewNote => 'समीक्षकको टिप्पणी';

  @override
  String get invalidCredentials => 'इमेल वा पासवर्ड मिलेन।';

  @override
  String get emailInUse => 'यो इमेलमा पहिले नै खाता छ।';

  @override
  String get weakPassword => 'अझ बलियो पासवर्ड छान्नुहोस्।';

  @override
  String get tooManyRequests => 'धेरै प्रयास भयो। पछि पुनः प्रयास गर्नुहोस्।';

  @override
  String get signInDisabled => 'यो साइन इन विधि सक्षम गरिएको छैन।';

  @override
  String get bookTickets => 'टिकट बुक गर्नुहोस्';

  @override
  String get visitDate => 'भ्रमण मिति';

  @override
  String get chooseDate => 'मिति छान्नुहोस्';

  @override
  String get ticketCategoryNepali => 'नेपाली';

  @override
  String get ticketCategorySaarc => 'सार्क';

  @override
  String get ticketCategoryForeign => 'विदेशी';

  @override
  String get ticketType => 'टिकट प्रकार';

  @override
  String get quantity => 'संख्या';

  @override
  String ticketsSelected(int count) {
    return '$count टिकट';
  }

  @override
  String get total => 'जम्मा';

  @override
  String get priceNote => 'भुक्तानी अघि सर्भरले अन्तिम मूल्य पुष्टि गर्छ।';

  @override
  String get noTicketsForCategory =>
      'यो स्थलमा तपाईंको देश श्रेणीका लागि टिकट उपलब्ध छैन।';

  @override
  String get continueToPayment => 'भुक्तानीमा जानुहोस्';

  @override
  String get bookingSummary => 'बुकिङ सारांश';

  @override
  String get selectAtLeastOne => 'कम्तीमा एउटा टिकट छान्नुहोस्।';

  @override
  String get bookUpTo90Days => 'तपाईं ९० दिन अगाडिसम्म बुक गर्न सक्नुहुन्छ।';

  @override
  String holdNotice(int minutes) {
    return 'भुक्तानी गर्दासम्म टिकट $minutes मिनेटका लागि रोकिन्छ।';
  }

  @override
  String holdExpiresIn(String time) {
    return 'रोकावट $time मा सकिन्छ';
  }

  @override
  String get holdExpired => 'यो रोकावट सकियो। कृपया पुनः बुक गर्नुहोस्।';

  @override
  String get payment => 'भुक्तानी';

  @override
  String get choosePayment => 'भुक्तानी विधि छान्नुहोस्';

  @override
  String payNow(String amount) {
    return '$amount तिर्नुहोस्';
  }

  @override
  String get payWithEsewa => 'eSewa बाट तिर्नुहोस्';

  @override
  String get payWithKhalti => 'Khalti बाट तिर्नुहोस्';

  @override
  String get demoPaymentTitle => 'डेमो भुक्तानी';

  @override
  String get demoPaymentBody => 'भुक्तानी डेमो मोडमा छ। कुनै पैसा लाग्ने छैन।';

  @override
  String get confirmTestPayment => 'डेमो भुक्तानी पुष्टि गर्नुहोस्';

  @override
  String get realPaymentNote =>
      'ब्राउजरमा भुक्तानी पूरा गरेर यहाँ फर्केर पुष्टि गर्नुहोस्।';

  @override
  String get confirmPayment => 'मैले तिरें — पुष्टि गर्नुहोस्';

  @override
  String get paymentSuccess => 'भुक्तानी सफल भयो';

  @override
  String get paymentSuccessBody =>
      'तपाईंका टिकट तयार छन्। प्रवेशद्वारमा QR कोड देखाउनुहोस्।';

  @override
  String get viewTicket => 'टिकट हेर्नुहोस्';

  @override
  String get viewAllTickets => 'सबै टिकट';

  @override
  String get paymentNotConfirmed => 'भुक्तानी अझै पुष्टि भएको छैन';

  @override
  String get bookingCancelled => 'बुकिङ रद्द भयो';

  @override
  String get bookingExpired => 'बुकिङको समय सकियो';

  @override
  String get cancelBooking => 'बुकिङ रद्द गर्नुहोस्';

  @override
  String get cancelBookingConfirm => 'यी रोकिएका टिकट छोड्ने?';

  @override
  String get keepBooking => 'बुकिङ राख्नुहोस्';

  @override
  String bookingRef(int id) {
    return 'बुकिङ #$id';
  }

  @override
  String get statusAwaitingPayment => 'भुक्तानी बाँकी';

  @override
  String get statusPaid => 'भुक्तानी भयो';

  @override
  String get statusExpired => 'समय सकियो';

  @override
  String get statusCancelled => 'रद्द भयो';

  @override
  String get statusRefunded => 'फिर्ता भयो';

  @override
  String get statusValid => 'मान्य';

  @override
  String get statusUsed => 'प्रयोग भयो';

  @override
  String get yourTickets => 'तपाईंका टिकट';

  @override
  String get bookingHistory => 'बुकिङ इतिहास';

  @override
  String get noBookings => 'अझै बुकिङ छैन।';

  @override
  String get noBookingsBody =>
      'कुनै सम्पदा स्थलको टिकट बुक गर्नुहोस्, तपाईंको QR टिकट यहाँ देखिनेछ।';

  @override
  String ticketsCount(int count) {
    return '$count टिकट';
  }

  @override
  String get showQr => 'प्रवेशद्वारमा यो QR कोड देखाउनुहोस्।';

  @override
  String ticketValidOn(String date) {
    return '$date मा मान्य';
  }

  @override
  String ticketUsedOn(String date) {
    return '$date मा प्रयोग भयो';
  }

  @override
  String get ticketLabel => 'टिकट';

  @override
  String get bookingLabel => 'बुकिङ';

  @override
  String get offlineTicket => 'अफलाइन प्रतिलिपि';

  @override
  String get offlineTicketBody =>
      'तपाईं अफलाइन हुनुहुन्छ। यो सुरक्षित टिकटले नवीनतम स्थिति देखाउन नसक्ने हुन सक्छ।';

  @override
  String get offlineBookings =>
      'सुरक्षित बुकिङ देखाइँदै। ताजा गर्न जडान गर्नुहोस्।';

  @override
  String get presentQr => 'प्रवेशद्वारमा यो कोड देखाउनुहोस्।';

  @override
  String get bookAgain => 'पुनः बुक गर्नुहोस्';

  @override
  String get siteLabel => 'सम्पदा स्थल';

  @override
  String get paymentMethod => 'भुक्तानी विधि';

  @override
  String get demoMode => 'डेमो मोड';

  @override
  String get amountDue => 'तिर्नुपर्ने रकम';

  @override
  String get processingPayment => 'भुक्तानी प्रक्रियामा...';

  @override
  String paidOn(String date) {
    return '$date मा भुक्तानी भयो';
  }

  @override
  String get validFor => 'यसका लागि मान्य';

  @override
  String get scanQrHint => 'स्क्यान गर्दा स्क्रिन उज्यालो राख्नुहोस्।';

  @override
  String get bookingDetails => 'बुकिङ विवरण';

  @override
  String get resumePayment => 'भुक्तानी पूरा गर्नुहोस्';

  @override
  String get paymentCancelled => 'भुक्तानी रद्द भयो।';

  @override
  String get paymentExpired => 'भुक्तानीको समय सकियो।';

  @override
  String get checkAgain => 'फेरि जाँच्नुहोस्';

  @override
  String get decreaseQuantity => 'एक घटाउनुहोस्';

  @override
  String get increaseQuantity => 'एक थप्नुहोस्';

  @override
  String get scannerTitle => 'टिकट स्क्यान';

  @override
  String get scannerHint => 'आगन्तुकको QR टिकटतर्फ क्यामेरा सोझ्याउनुहोस्।';

  @override
  String get scannerChecking => 'टिकट जाँचिँदैछ...';

  @override
  String get scannerTorch => 'टर्च';

  @override
  String get scannerManualTitle => 'कोड प्रविष्ट गर्नुहोस्';

  @override
  String get scannerCodeLabel => 'टिकट कोड वा लिंक';

  @override
  String get scannerCodeHint => 'QR कोडको पाठ यहाँ टाँस्नुहोस्';

  @override
  String get scannerSubmit => 'टिकट जाँच्नुहोस्';

  @override
  String get scannerNext => 'अर्को स्क्यान';

  @override
  String get scannerCameraUnavailable =>
      'क्यामेरा उपलब्ध छैन। तल टिकट कोड प्रविष्ट गर्नुहोस्।';

  @override
  String get scannerValidTitle => 'मान्य टिकट';

  @override
  String get scannerValidDescription =>
      'स्वागत छ। यो भ्रमण आगन्तुकको पासपोर्टमा जोडियो।';

  @override
  String get scannerInvalidTitle => 'अमान्य टिकट';

  @override
  String get scannerInvalidDescription => 'यो कोड नेपाल हेरिटेजको टिकट होइन।';

  @override
  String get scannerAlreadyUsedTitle => 'पहिले नै प्रयोग भइसकेको';

  @override
  String get scannerAlreadyUsedDescription =>
      'यो टिकट पहिले नै स्क्यान गरिएको छ।';

  @override
  String get scannerWrongSiteTitle => 'गलत स्थल';

  @override
  String get scannerWrongSiteDescription => 'यो टिकट अर्को सम्पदा स्थलको हो।';

  @override
  String get scannerExpiredTitle => 'म्याद सकिएको';

  @override
  String get scannerExpiredDescription => 'भ्रमणको मिति बितिसकेको छ।';

  @override
  String get scannerNotYetValidTitle => 'अझै मान्य छैन';

  @override
  String get scannerNotYetValidDescription =>
      'यो टिकट भविष्यको भ्रमण मितिको हो।';

  @override
  String get scannerCancelledTitle => 'रद्द गरिएको';

  @override
  String get scannerCancelledDescription => 'यो टिकट वा बुकिङ रद्द गरिएको छ।';

  @override
  String get scannerNotPaidTitle => 'भुक्तानी नभएको';

  @override
  String get scannerNotPaidDescription => 'यो बुकिङको भुक्तानी भएको छैन।';

  @override
  String scannerXpEarned(int points) {
    return '$points XP प्राप्त';
  }

  @override
  String scannerLevelUp(String name) {
    return 'स्तर बढ्यो: $name';
  }

  @override
  String scannerBadgeEarned(String name) {
    return 'नयाँ ब्याज: $name';
  }

  @override
  String get scannerDailyLimit => 'आजको XP सीमा पुग्यो। भ्रमण भने दर्ता भयो।';

  @override
  String get scannerNoXp => 'यो भ्रमणबाट नयाँ XP प्राप्त भएन।';

  @override
  String get periodThisMonth => 'यो महिना';

  @override
  String get periodSeason => 'पछिल्लो ९० दिन';

  @override
  String get periodAllTime => 'सबै समय';

  @override
  String leaderboardYourRank(int rank) {
    return 'तपाईंको स्थान: #$rank';
  }

  @override
  String get leaderboardUnranked =>
      'अझै स्थान छैन। लिडरबोर्डमा आउन XP कमाउनुहोस्।';

  @override
  String get edit => 'सम्पादन';

  @override
  String get requiredField => 'आवश्यक छ';

  @override
  String get invalidNumber => 'मान्य संख्या लेख्नुहोस्';

  @override
  String get saveChanges => 'परिवर्तन सुरक्षित गर्नुहोस्';

  @override
  String get savedChanges => 'परिवर्तन सुरक्षित भयो।';

  @override
  String get operatorSitesTitle => 'मेरा सम्पदा स्थल';

  @override
  String get operatorSitesSubtitle =>
      'तपाईंलाई तोकिएका स्थलका विवरण र टिकट मूल्य व्यवस्थापन गर्नुहोस्।';

  @override
  String get operatorAllSitesNote => 'सबै सम्पदा स्थल व्यवस्थापन गर्नुहोस्।';

  @override
  String get operatorNoSites => 'कुनै स्थल तोकिएको छैन';

  @override
  String get operatorNoSitesBody =>
      'तपाईंको सञ्चालक खातालाई सम्पदा स्थलसँग जोड्न प्रशासकलाई भन्नुहोस्।';

  @override
  String get operatorSiteTitle => 'स्थल विवरण';

  @override
  String get operatorNoTicketTypes =>
      'अझै टिकट प्रकार छैन। आगन्तुकले बुक गर्न सकून् भनेर एउटा थप्नुहोस्।';

  @override
  String operatorTicketTypeCount(int count) {
    return '$count टिकट प्रकार';
  }

  @override
  String operatorVisitsToday(int count) {
    return 'आज $count भ्रमण';
  }

  @override
  String operatorVisitsTotal(int count) {
    return 'जम्मा $count भ्रमण';
  }

  @override
  String get operatorScanLog => 'स्क्यान लग';

  @override
  String get operatorScansTitle => 'हालका स्क्यान';

  @override
  String get operatorScansEmpty => 'अझै स्क्यान छैन';

  @override
  String get operatorScansEmptyBody =>
      'तपाईंका स्थलमा स्क्यान गरिएका टिकट यहाँ देखिनेछन्।';

  @override
  String operatorScannedBy(String name) {
    return '$name द्वारा स्क्यान गरियो';
  }

  @override
  String get ticketTypes => 'टिकट प्रकार';

  @override
  String get ticketTypeAdd => 'टिकट प्रकार थप्नुहोस्';

  @override
  String get ticketTypeEdit => 'टिकट प्रकार सम्पादन';

  @override
  String get ticketTypeName => 'टिकट नाम';

  @override
  String get ticketTypeCategory => 'आगन्तुक वर्ग';

  @override
  String get ticketTypePrice => 'मूल्य (रु)';

  @override
  String get ticketTypeCapacity => 'दैनिक क्षमता (वैकल्पिक)';

  @override
  String get ticketTypeCapacityHint => 'असीमितका लागि खाली छोड्नुहोस्';

  @override
  String ticketTypeCapacityValue(int count) {
    return 'क्षमता: $count';
  }

  @override
  String get ticketTypeUnlimited => 'असीमित';

  @override
  String get ticketTypeActive => 'सक्रिय';

  @override
  String get ticketTypeInactive => 'निष्क्रिय';

  @override
  String get ticketTypeCreated => 'टिकट प्रकार सिर्जना भयो।';

  @override
  String get ticketTypeUpdated => 'टिकट प्रकार अद्यावधिक भयो।';

  @override
  String get editListing => 'सूची सम्पादन';

  @override
  String get editListingTitle => 'सम्पदा स्थल सम्पादन';

  @override
  String get siteName => 'स्थलको नाम';

  @override
  String get siteNameNe => 'स्थलको नाम (नेपाली)';

  @override
  String get siteDescription => 'विवरण';

  @override
  String get siteDescriptionNe => 'विवरण (नेपाली)';

  @override
  String get siteAddress => 'ठेगाना';

  @override
  String get siteActive => 'प्रकाशित';

  @override
  String get adminConsole => 'प्रशासन कन्सोल';

  @override
  String get adminConsoleSubtitle =>
      'पेशकश समीक्षा गर्नुहोस्, सञ्चालक व्यवस्थापन गर्नुहोस् र प्लेटफर्म स्वस्थ राख्नुहोस्।';

  @override
  String get adminSummaryPendingGems => 'पर्खाइमा रत्न';

  @override
  String get adminSummaryBookingsToday => 'आजका बुकिङ';

  @override
  String get adminSummaryRevenueToday => 'आजको आम्दानी';

  @override
  String get adminSummaryOperators => 'सञ्चालक';

  @override
  String get adminGems => 'लुकेका रत्न';

  @override
  String get adminGemsSubtitle => 'आगन्तुक पेशकश समीक्षा गर्नुहोस्';

  @override
  String get adminSites => 'सम्पदा स्थलहरू';

  @override
  String get adminSitesSubtitle => 'प्रत्येक स्थलको तस्बिर अपलोड गर्नुहोस्';

  @override
  String get adminSiteSearchHint => 'स्थल खोज्नुहोस्...';

  @override
  String get adminSiteNoSites => 'कुनै सम्पदा स्थल भेटिएन।';

  @override
  String get adminSiteAddPhoto => 'तस्बिर थप्नुहोस्';

  @override
  String get adminSitePhotos => 'तस्बिरहरू';

  @override
  String get adminSiteNoPhotos => 'अहिले कुनै तस्बिर छैन।';

  @override
  String get adminSitePhotoAdded => 'तस्बिर अपलोड भयो।';

  @override
  String get adminSitePhotoRemoved => 'तस्बिर हटाइयो।';

  @override
  String get adminGemQueueEmpty => 'यो सूचीमा कुनै रत्न छैन।';

  @override
  String get adminGemSearchHint => 'रत्न खोज्नुहोस्...';

  @override
  String adminGemBy(String name) {
    return '$name द्वारा';
  }

  @override
  String get adminGemApprove => 'स्वीकृत गर्नुहोस्';

  @override
  String get adminGemReject => 'अस्वीकृत गर्नुहोस्';

  @override
  String get adminGemNeedsChanges => 'परिवर्तन आवश्यक';

  @override
  String get adminGemApproved => 'रत्न स्वीकृत भयो र XP प्रदान गरियो।';

  @override
  String get adminGemRejected => 'रत्न अस्वीकृत भयो।';

  @override
  String get adminGemNeedsChangesDone => 'परिवर्तनका लागि फिर्ता पठाइयो।';

  @override
  String get adminGemReviewBody =>
      'पेश गर्ने व्यक्तिका लागि टिप्पणी थप्नुहोस्। अस्वीकृति र परिवर्तन अनुरोधका लागि छोटो व्याख्या आवश्यक छ।';

  @override
  String get adminGemReviewNote => 'समीक्षा टिप्पणी';

  @override
  String get adminGemReviewNoteHint =>
      'पेश गर्ने व्यक्तिका लागि वैकल्पिक जानकारी';

  @override
  String get adminGemReviewNoteRequired =>
      'के परिवर्तन आवश्यक छ व्याख्या गर्नुहोस् (कम्तीमा ३ अक्षर)।';

  @override
  String get adminConfirmDecision => 'पुष्टि गर्नुहोस्';

  @override
  String get adminBookings => 'बुकिङ';

  @override
  String get adminBookingsSubtitle =>
      'बुकिङ खोज्नुहोस् र फिर्ता जारी गर्नुहोस्';

  @override
  String get adminBookingSearchHint => 'बुकिङ, इमेल वा नामले खोज्नुहोस्';

  @override
  String get adminNoBookings => 'कुनै बुकिङ भेटिएन।';

  @override
  String adminBookingRef(int id) {
    return 'बुकिङ #$id';
  }

  @override
  String adminBookingTickets(int used, int total) {
    return '$total मध्ये $used टिकट प्रयोग भयो';
  }

  @override
  String get adminBookingRefund => 'बुकिङ फिर्ता गर्नुहोस्';

  @override
  String adminRefundTitle(int id) {
    return 'बुकिङ #$id फिर्ता गर्नुहोस्';
  }

  @override
  String adminRefundBody(String amount) {
    return '$amount फिर्ता गर्ने र यो बुकिङका सबै मान्य टिकट रद्द गर्ने?';
  }

  @override
  String get adminRefundReason => 'फिर्ताको कारण';

  @override
  String get adminRefundReasonHint =>
      'यो बुकिङ किन फिर्ता गरिँदैछ व्याख्या गर्नुहोस्';

  @override
  String get adminRefundDone => 'बुकिङ फिर्ता भयो।';

  @override
  String get adminUsers => 'प्रयोगकर्ता';

  @override
  String get adminUsersSubtitle =>
      'यात्री, सञ्चालक र प्रशासक भूमिका व्यवस्थापन गर्नुहोस्';

  @override
  String get adminUserSearchHint => 'नाम वा इमेलले खोज्नुहोस्';

  @override
  String get adminNoUsers => 'कुनै प्रयोगकर्ता भेटिएन।';

  @override
  String get adminRole => 'भूमिका';

  @override
  String get adminRoleTraveler => 'यात्री';

  @override
  String get adminRoleOperator => 'सञ्चालक';

  @override
  String get adminRoleAdmin => 'प्रशासक';

  @override
  String get adminRoleUpdated => 'भूमिका अद्यावधिक भयो।';

  @override
  String get adminEvents => 'चाडपर्व';

  @override
  String get adminEventsSubtitle => 'चाडपर्व विवरण सम्पादन गर्नुहोस्';

  @override
  String get adminEventSearchHint => 'चाडपर्व खोज्नुहोस्...';

  @override
  String get adminNoEvents => 'कुनै चाडपर्व भेटिएन।';

  @override
  String get adminEventEditTitle => 'चाडपर्व सम्पादन';

  @override
  String get adminEventName => 'चाडपर्वको नाम';

  @override
  String get adminEventNameNe => 'चाडपर्वको नाम (नेपाली)';

  @override
  String get adminEventDescription => 'विवरण';

  @override
  String get adminEventNepaliDate => 'नेपाली मिति पाठ';

  @override
  String get adminEventVerifiedBy => 'प्रमाणित गर्ने';

  @override
  String get adminEventVerifiedByHint => 'अप्रमाणित देखाउन खाली छोड्नुहोस्';

  @override
  String adminEventVerifiedByValue(String name) {
    return '$name द्वारा प्रमाणित';
  }

  @override
  String get adminEventUnverified => 'प्रमाणित छैन';

  @override
  String get adminEventActive => 'प्रकाशित';

  @override
  String get adminEventUpdated => 'चाडपर्व अद्यावधिक भयो।';

  @override
  String get adminHotels => 'होटेल';

  @override
  String get adminHotelsSubtitle => 'होटेल इजाजतपत्र प्रमाणित गर्नुहोस्';

  @override
  String get adminHotelsUnverifiedOnly => 'प्रमाणीकरण आवश्यक';

  @override
  String get adminHotelsAll => 'सबै होटेल';

  @override
  String get adminNoHotels => 'कुनै होटेल भेटिएन।';

  @override
  String get adminHotelUnverified => 'अप्रमाणित';

  @override
  String get adminHotelVerify => 'इजाजतपत्र प्रमाणित गर्नुहोस्';

  @override
  String get adminHotelUnverify => 'प्रमाणीकरण हटाउनुहोस्';

  @override
  String get adminHotelVerifiedDone => 'होटेल प्रमाणित भयो।';

  @override
  String get adminHotelUnverifiedDone => 'प्रमाणीकरण हटाइयो।';

  @override
  String get adminAudit => 'अडिट लग';

  @override
  String get adminAuditSubtitle => 'प्रत्येक सञ्चालक र प्रशासक कार्य';

  @override
  String get adminAuditSearchHint => 'कार्य, व्यक्ति वा लक्ष्य खोज्नुहोस्';

  @override
  String get adminNoAudit => 'कुनै अडिट प्रविष्टि भेटिएन।';

  @override
  String adminAuditBy(String name) {
    return '$name द्वारा';
  }

  @override
  String get adminAuditSystem => 'प्रणाली';

  @override
  String adminAuditTarget(String type, int id) {
    return '$type #$id';
  }

  @override
  String get gemCaptureTitle => 'रत्न क्याप्चर गर्नुहोस्';

  @override
  String get gemDetailsTitle => 'रत्नको विवरण';

  @override
  String get gpsLocating => 'स्थान खोजिँदै…';

  @override
  String gpsAccuracy(String metres) {
    return '±$metres मि';
  }

  @override
  String gpsGood(String metres) {
    return 'स्थान तयार (±$metres मि)';
  }

  @override
  String gpsWeak(String metres) {
    return 'कमजोर स्थान (±$metres मि)';
  }

  @override
  String get gpsMoveOutside => 'शुद्धताका लागि खुला ठाउँमा जानुहोस्।';

  @override
  String get gpsWeakContinue => 'कमजोर स्थानसँगै जारी राख्नुहोस्';

  @override
  String get gpsWeakHint =>
      '४५ सेकेण्डपछि कमजोर स्थानसँगै जारी राख्न सक्नुहुन्छ।';

  @override
  String get locationPermissionTitle => 'स्थान आवश्यक छ';

  @override
  String get locationPermissionBody =>
      'तपाईंले फोटो खिचेको ठाउँ चिन्ह लगाउन मात्र हामी स्थान प्रयोग गर्छौं।';

  @override
  String get locationServiceOffTitle => 'स्थान बन्द छ';

  @override
  String get locationServiceOffBody =>
      'फोटो सही ठाउँमा राख्न उपकरणको स्थान खोल्नुहोस्।';

  @override
  String get openSettings => 'सेटिङ खोल्नुहोस्';

  @override
  String get cameraUnavailable => 'यो उपकरणमा क्यामेरा उपलब्ध छैन।';

  @override
  String get cameraPermissionTitle => 'क्यामेरा अनुमति आवश्यक छ';

  @override
  String get cameraPermissionBody =>
      'लुकेका रत्नको फोटो खिच्न क्यामेरा अनुमति दिनुहोस्।';

  @override
  String get captureGuidance =>
      'मानिसको अनुहार वा निजी ठाउँको फोटो नखिच्नुहोस्।';

  @override
  String get addAnotherPhoto => 'अर्को फोटो थप्नुहोस्';

  @override
  String photoCount(int count) {
    return '३ मध्ये $count फोटो';
  }

  @override
  String get placeNameOptional => 'स्थानको नाम (वैकल्पिक)';

  @override
  String get noteOptional => 'यो किन विशेष छ? (वैकल्पिक)';

  @override
  String get sacredPrivate => 'पवित्र वा निजी';

  @override
  String get sacredPrivateHint =>
      'सार्वजनिक गर्नुअघि सम्पादकले यसलाई विशेष ध्यानले हेर्नेछन्।';

  @override
  String get reviewNotice => 'सार्वजनिक हुनुअघि सम्पादकले समीक्षा गर्छन्।';

  @override
  String get gotIt => 'बुझियो';

  @override
  String get backgroundTipTitle => 'रत्नहरू पृष्ठभूमिमा पठाउनुहोस्';

  @override
  String get backgroundTipBody =>
      'एप बन्द भएको बेला पनि बाँकी रत्नहरू अपलोड हुन heritage लाई पृष्ठभूमिमा चल्न दिनुहोस्।';

  @override
  String get editorClearFlags => 'चयन गरिएका फ्ल्याग हटाउनुहोस्';

  @override
  String get deletePendingGem => 'फिर्ता लिनुहोस्';

  @override
  String get deletePendingConfirm =>
      'यो रत्न समीक्षा सूचीबाट मेट्ने? यो फर्काउन सकिँदैन।';

  @override
  String get adjustPin => 'पिन समायोजन';

  @override
  String get adjustPinHint =>
      'तपाईंले फोटो खिचेको ठाउँमा पिन ल्याउन नक्सामा ट्याप गर्नुहोस्।';

  @override
  String get pinAdjusted => 'पिन समायोजित भयो';

  @override
  String pinDistance(String metres) {
    return 'पिन $metres मि सारियो';
  }

  @override
  String get pinOnlineOnly =>
      'नक्साका टाइलहरूका लागि इन्टरनेट चाहिन्छ। पिन समायोजन गर्न फेरि जडान गर्नुहोस्।';

  @override
  String get saveBanner => 'सुरक्षित भयो, स्वतः पठाइनेछ';

  @override
  String get syncDraft => 'ड्राफ्ट';

  @override
  String get syncPending => 'पठाउन बाँकी';

  @override
  String get syncUploading => 'पठाउँदै';

  @override
  String get syncFailed => 'असफल, फेरि प्रयास हुनेछ';

  @override
  String get syncRejected => 'पठाउन सकिएन';

  @override
  String get syncSent => 'पठाइयो';

  @override
  String get syncInReview => 'समीक्षाधीन';

  @override
  String get syncPublished => 'प्रकाशित';

  @override
  String get syncNotAccepted => 'स्वीकार गरिएन';

  @override
  String get syncRetry => 'अहिले पुनः प्रयास';

  @override
  String get syncDelete => 'ड्राफ्ट मेट्नुहोस्';

  @override
  String get syncRefresh => 'स्थिति ताजा गर्नुहोस्';

  @override
  String get memories => 'सम्झनाहरू';

  @override
  String get memoriesEmpty => 'अझै सम्झना छैन। फोटो खिच्न तल स्वाइप गर्नुहोस्।';

  @override
  String get sendNow => 'अहिले पठाउनुहोस्';

  @override
  String get categoryFood => 'भोजन';

  @override
  String get categoryCraft => 'हस्तकला';

  @override
  String get manualEntryFallback => 'स्थान म्यानुअल रूपमा राख्नुहोस्';

  @override
  String get submittingPhoto => 'फोटो सुरक्षित गर्दै…';

  @override
  String get gemSavedNoPhotos => 'यो रत्नका लागि कुनै फोटो भेटिएन।';

  @override
  String get clear => 'खाली गर्नुहोस्';

  @override
  String get gemSearchHint => 'लुकेका रत्न खोज्नुहोस्...';

  @override
  String get gemFilters => 'फिल्टर';

  @override
  String get gemFilterCategory => 'श्रेणी';

  @override
  String get leaderboardTopTravelers => 'शीर्ष यात्री';

  @override
  String get leaderboardViewAll => 'लिडरबोर्ड हेर्नुहोस्';

  @override
  String get calendarTitle => 'चाडपर्व क्यालेण्डर';

  @override
  String get calendarClearFilter => 'सबै चाडपर्व देखाउनुहोस्';

  @override
  String get calendarNoEventsOnDay => 'यस दिन कुनै चाडपर्व छैन';

  @override
  String calendarEventCount(int count) {
    return '$count चाडपर्व';
  }

  @override
  String get friendsTitle => 'साथीहरू';

  @override
  String get friendsSubtitle => 'सँगै यात्रा गर्नुहोस् र स्थल बाँड्नुहोस्।';

  @override
  String get addFriend => 'साथी थप्नुहोस्';

  @override
  String get addFriendHint => 'नाम, उपनाम वा इमेल';

  @override
  String get incomingRequests => 'अनुरोधहरू';

  @override
  String get noFriends => 'अझै साथी छैन';

  @override
  String get noFriendsBody => 'कुरा गर्न र यात्रा बाँड्न साथी थप्नुहोस्।';

  @override
  String get accept => 'स्वीकार गर्नुहोस्';

  @override
  String get decline => 'अस्वीकार गर्नुहोस्';

  @override
  String get removeFriend => 'साथी हटाउनुहोस्';

  @override
  String get chatTitle => 'सन्देशहरू';

  @override
  String get noConversations => 'अझै कुराकानी छैन';

  @override
  String get noConversationsBody =>
      'कुराकानी सुरु गर्न साथीहरूबाट साथी खोल्नुहोस्।';

  @override
  String get messageHint => 'सन्देश लेख्नुहोस्...';

  @override
  String get send => 'पठाउनुहोस्';

  @override
  String get shareSite => 'स्थल बाँड्नुहोस्';

  @override
  String get shareTrek => 'ट्रेक बाँड्नुहोस्';

  @override
  String get shareEvent => 'चाडपर्व बाँड्नुहोस्';

  @override
  String get friendAdded => 'साथी थपियो।';

  @override
  String get friendRequestSent => 'साथी अनुरोध पठाइयो।';

  @override
  String get requestAccepted => 'साथी अनुरोध स्वीकार गरियो।';

  @override
  String get requestDeclined => 'साथी अनुरोध अस्वीकार गरियो।';

  @override
  String get friendRemoved => 'साथी हटाइयो।';

  @override
  String get chatWithFriend => 'कुराकानी';

  @override
  String get viewTrip => 'खोल्नुहोस्';

  @override
  String get esewaTestMode => 'eSewa परीक्षण मोड';

  @override
  String get esewaTestModeBody =>
      'डेभलपर मोड सक्रिय छ। eSewa ID 9711111111, पासवर्ड Nepal@123 र MPIN 1122 प्रयोग गर्नुहोस्।';

  @override
  String get esewaAppMissing => 'eSewa एप भेटिएन। वेब चेकआउट खोल्दै।';

  @override
  String get shareTrip => 'स्थल बाँड्नुहोस्';

  @override
  String get sharedTrip => 'बाँडिएको स्थल';

  @override
  String get openShared => 'बाँडिएको स्थल खोल्नुहोस्';

  @override
  String get esewaFlowIntent => 'eSewa एप';

  @override
  String get esewaFlowEpay => 'वेब चेकआउट';

  @override
  String get developerFlowHint => 'डेभलपर चेकआउट कसरी खोल्ने चयन गर्नुहोस्।';

  @override
  String get locationOnboardingTitle => 'स्थानले तस्बिरलाई उपयोगी बनाउँछ';

  @override
  String get locationOnboardingBody =>
      'तपाईंले तस्बिर खिच्दा मात्र हामी स्थान पढ्छौं। सम्पादकले यसलाई सुरुवाती पिनको रूपमा प्रयोग गर्छन् र आवश्यक परे सार्न सक्छन्। \"एप प्रयोग गर्दा\" छान्नुहोस्।';

  @override
  String get allowLocation => 'स्थान अनुमति दिनुहोस्';

  @override
  String get maybeLater => 'पछि गरौं';

  @override
  String get previewLocationSaved => 'स्थान सुरक्षित गरियो';

  @override
  String get saveToPhone => 'फोनमा सुरक्षित गर्नुहोस्';

  @override
  String get sendToHiddenGems => 'लुकेका गमहरूमा पठाउनुहोस्';

  @override
  String get sentToHiddenGems =>
      'लुकेका गमहरूमा पठाइयो। अनलाइन हुँदा स्वतः अपलोड हुन्छ।';

  @override
  String get discardPhotoTitle => 'यो तस्बिर हटाउने?';

  @override
  String get discardPhoto => 'हटाउनुहोस्';

  @override
  String get photoSaved => 'फोनमा सुरक्षित गरियो';

  @override
  String get photoSaveDenied =>
      'फोनमा सुरक्षित गर्न सेटिङमा फोटो पहुँच अनुमति दिनुहोस्।';

  @override
  String get photoSaveFailed =>
      'तस्बिर सुरक्षित गर्न सकिएन। फेरि प्रयास गर्नुहोस्।';

  @override
  String get capturePrivacyHint =>
      'अनुहार र निजी ठाउँहरूको तस्बिर नखिच्नुहोस्।';

  @override
  String get flash => 'फ्ल्यास';

  @override
  String get flipCamera => 'क्यामेरा फ्लिप गर्नुहोस्';

  @override
  String get editorDetailsHint =>
      'तस्बिर हेरेर विवरण भर्नुहोस् र तस्बिर टाढाबाट खिचिएको भए पिन सार्नुहोस्।';

  @override
  String get editorPlaceName => 'स्थानको नाम';

  @override
  String get editorDescription => 'विवरण';

  @override
  String get editorPin => 'पिनको निर्देशांक';

  @override
  String get editorDetailsRequired => 'प्रकाशित गर्न नाम र श्रेणी आवश्यक छ।';

  @override
  String get notifications => 'सूचनाहरू';

  @override
  String get markAllRead => 'सबै पढिएको चिन्ह लगाउनुहोस्';

  @override
  String get noNotifications => 'अहिलेसम्म कुनै सूचना छैन';

  @override
  String get noNotificationsBody =>
      'मित्र अनुरोध, आउँदो चाडपर्व र नयाँ हेरिटेज अपडेट यहाँ देखिनेछन्।';

  @override
  String get friendRequestNotificationTitle => 'मित्र अनुरोध';

  @override
  String friendRequestNotificationBody(String name) {
    return '$name तपाईंको मित्र बन्न चाहनुहुन्छ।';
  }

  @override
  String get friendAcceptedNotificationTitle => 'मित्र अनुरोध स्वीकृत';

  @override
  String friendAcceptedNotificationBody(String name) {
    return '$name ले तपाईंको मित्र अनुरोध स्वीकार गर्नुभयो।';
  }

  @override
  String get upcomingFestivalNotificationTitle => 'आउँदो चाडपर्व';

  @override
  String festivalNotificationBody(String name, String city) {
    return '$name · $city';
  }

  @override
  String get newHiddenGemNotificationTitle => 'नयाँ लुकेको रत्न';

  @override
  String newHiddenGemNotificationBody(String name) {
    return 'नयाँ लुकेको रत्न थपियो: $name।';
  }
}
