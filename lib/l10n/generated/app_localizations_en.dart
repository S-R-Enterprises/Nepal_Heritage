// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Nepal Heritage';

  @override
  String get tagline => 'Explore · Discover · Preserve';

  @override
  String get welcomeHeadline =>
      'Discover Nepal\'s Heritage, One Journey at a Time';

  @override
  String get welcomeBody =>
      'Find heritage sites, hidden gems and festivals across Nepal. Book tickets, collect stamps and travel with respect.';

  @override
  String get getStarted => 'Get Started';

  @override
  String get login => 'Log in';

  @override
  String get register => 'Register';

  @override
  String get skip => 'Skip';

  @override
  String get next => 'Next';

  @override
  String get back => 'Back';

  @override
  String get onboardingOneTitle => 'Explore living heritage';

  @override
  String get onboardingOneBody =>
      'Seven monument zones, ancient temples and quiet courtyards — all in your pocket.';

  @override
  String get onboardingTwoTitle => 'Find hidden gems';

  @override
  String get onboardingTwoBody =>
      'Follow local tips to viewpoints, eateries and trails that guidebooks miss.';

  @override
  String get onboardingThreeTitle => 'Travel that gives back';

  @override
  String get onboardingThreeBody =>
      'Every verified visit earns XP, badges and a place on the leaderboard.';

  @override
  String get signIn => 'Sign in';

  @override
  String get createAccount => 'Create account';

  @override
  String get welcomeBack => 'Welcome back';

  @override
  String get joinUs => 'Join Nepal Heritage';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get confirmPassword => 'Confirm password';

  @override
  String get passwordsDoNotMatch => 'Passwords do not match';

  @override
  String get fullName => 'Full name';

  @override
  String get country => 'Country';

  @override
  String get phoneOptional => 'Phone (optional)';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get signInWithGoogle => 'Continue with Google';

  @override
  String get noAccount => 'New here?';

  @override
  String get haveAccount => 'Already have an account?';

  @override
  String get or => 'or';

  @override
  String get emailRequired => 'Enter your email';

  @override
  String get emailInvalid => 'Enter a valid email';

  @override
  String get passwordRequired => 'Enter your password';

  @override
  String get passwordShort => 'Use at least 8 characters';

  @override
  String get nameRequired => 'Enter your name';

  @override
  String get countryRequired => 'Choose your country';

  @override
  String get authError => 'Sign-in failed. Check your details and try again.';

  @override
  String get resetEmailSent => 'Password reset email sent.';

  @override
  String get home => 'Home';

  @override
  String get gems => 'Gems';

  @override
  String get festivals => 'Festivals';

  @override
  String get tickets => 'Tickets';

  @override
  String get profile => 'Profile';

  @override
  String helloName(String name) {
    return 'Hello, $name';
  }

  @override
  String get discover => 'Discover Nepal\'s Heritage';

  @override
  String get searchHint => 'Search places, treks, festivals...';

  @override
  String get yourProgress => 'Your progress';

  @override
  String levelLine(int level, String name) {
    return 'Level $level · $name';
  }

  @override
  String xpProgress(int xp, int next) {
    return '$xp / $next XP';
  }

  @override
  String get leaderboard => 'Leaderboard';

  @override
  String get buyTickets => 'Buy Tickets';

  @override
  String get seeAll => 'See all';

  @override
  String get verified => 'Verified';

  @override
  String get heritageSites => 'Heritage Sites';

  @override
  String get trekkingRoutes => 'Trekking Routes';

  @override
  String get upcomingFestival => 'Upcoming festival';

  @override
  String get hiddenGems => 'Hidden Gems';

  @override
  String get gemsNearby => 'Gems nearby';

  @override
  String get nearMe => 'Near me';

  @override
  String get locationDenied =>
      'Location permission is needed to show gems near you.';

  @override
  String distanceAway(String km) {
    return '$km km away';
  }

  @override
  String get viewDetails => 'View details';

  @override
  String get search => 'Search';

  @override
  String get all => 'All';

  @override
  String get sites => 'Heritage';

  @override
  String get treks => 'Trekking';

  @override
  String get events => 'Events';

  @override
  String get noResults => 'Nothing matched your search.';

  @override
  String get retry => 'Try again';

  @override
  String get genericError => 'Something went wrong. Please try again.';

  @override
  String get networkError => 'You appear to be offline. Check your connection.';

  @override
  String get about => 'About';

  @override
  String get highlights => 'Highlights';

  @override
  String get nearbyHotels => 'Nearby hotels';

  @override
  String get entryPrices => 'Entry prices';

  @override
  String ticketCapacity(int count) {
    return 'Daily capacity: $count';
  }

  @override
  String get locallyOwned => 'Locally owned';

  @override
  String get sponsored => 'Sponsored';

  @override
  String get licenseVerified => 'Licence verified';

  @override
  String get visitWebsite => 'Visit website';

  @override
  String priceFrom(String price) {
    return 'From Rs $price';
  }

  @override
  String get bookNow => 'Book now';

  @override
  String get bookingSoon => 'Ticket booking opens in the next phase.';

  @override
  String get unesco => 'UNESCO Heritage';

  @override
  String get planTrip => 'Plan my festival trip';

  @override
  String get schedule => 'Schedule';

  @override
  String dayNumber(int day) {
    return 'Day $day';
  }

  @override
  String festivalDates(String start, String end) {
    return '$start – $end';
  }

  @override
  String get city => 'City';

  @override
  String get difficulty => 'Difficulty';

  @override
  String get duration => 'Duration';

  @override
  String daysCount(int days) {
    return '$days days';
  }

  @override
  String get dayCount => '1 day';

  @override
  String get region => 'Region';

  @override
  String get difficultyEasy => 'Easy';

  @override
  String get difficultyModerate => 'Moderate';

  @override
  String get difficultyHard => 'Hard';

  @override
  String get submitGem => 'Submit a gem';

  @override
  String get submitGemBody =>
      'Share a place worth preserving. An editor reviews every submission before it goes public.';

  @override
  String get gemName => 'Place name';

  @override
  String get gemDescription => 'Why is it special?';

  @override
  String get category => 'Category';

  @override
  String get location => 'Location';

  @override
  String get pickOnMap => 'Tap the map to place a pin';

  @override
  String get latitude => 'Latitude';

  @override
  String get longitude => 'Longitude';

  @override
  String get latitudeRequired => 'Enter a latitude between -90 and 90';

  @override
  String get longitudeRequired => 'Enter a longitude between -180 and 180';

  @override
  String get descriptionTooShort => 'Please write at least 20 characters';

  @override
  String get photoRequired => 'Add at least one photo';

  @override
  String get photoUploadFailed => 'Photo upload failed. Please try again.';

  @override
  String get photos => 'Photos';

  @override
  String get addPhoto => 'Add photo';

  @override
  String get remove => 'Remove';

  @override
  String get submit => 'Submit';

  @override
  String get submitting => 'Submitting...';

  @override
  String get gemSubmitted => 'Thank you! Your gem is waiting for review.';

  @override
  String get mySubmissions => 'My submissions';

  @override
  String get statusPending => 'Pending';

  @override
  String get statusApproved => 'Approved';

  @override
  String get statusRejected => 'Rejected';

  @override
  String get statusNeedsChanges => 'Needs changes';

  @override
  String get noGems => 'No hidden gems here yet.';

  @override
  String get categories => 'Categories';

  @override
  String get categoryViewpoint => 'Viewpoint';

  @override
  String get categoryTemple => 'Temple';

  @override
  String get categoryEatery => 'Eatery';

  @override
  String get categoryTrail => 'Trail';

  @override
  String get categoryOther => 'Other';

  @override
  String get myTickets => 'My tickets';

  @override
  String get noTickets => 'No tickets yet.';

  @override
  String get noTicketsBody =>
      'Your QR tickets will appear here after a booking.';

  @override
  String get travelPassport => 'Travel Passport';

  @override
  String get passportStamps => 'Passport stamps';

  @override
  String get noStamps => 'Your passport is waiting for its first stamp.';

  @override
  String get recentActivity => 'Recent activity';

  @override
  String get myBadges => 'My badges';

  @override
  String get noBadges =>
      'No badges yet. Scan your first visit to start collecting.';

  @override
  String get statsVisits => 'Visits';

  @override
  String get statsSites => 'Sites';

  @override
  String get statsBadges => 'Badges';

  @override
  String get statsTreks => 'Treks';

  @override
  String get allTravelers => 'All travellers';

  @override
  String get yourRank => 'Your rank';

  @override
  String get notOptedIn => 'Turn on the leaderboard in your profile to join.';

  @override
  String xpLabel(int xp) {
    return '$xp XP';
  }

  @override
  String get xpPoints => 'XP';

  @override
  String get memberRole => 'Member';

  @override
  String get profileSettings => 'Profile settings';

  @override
  String get nickname => 'Nickname';

  @override
  String get nicknameHint => 'Shown on the leaderboard';

  @override
  String get language => 'Language';

  @override
  String get english => 'English';

  @override
  String get nepali => 'Nepali';

  @override
  String get leaderboardOptIn => 'Show me on the leaderboard';

  @override
  String get save => 'Save';

  @override
  String get saved => 'Saved';

  @override
  String get signOut => 'Sign out';

  @override
  String get signOutConfirm => 'Sign out of Nepal Heritage?';

  @override
  String get deleteAccount => 'Delete account';

  @override
  String get deleteAccountConfirm =>
      'This removes your personal data and cannot be undone. Continue?';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get accountDeleted => 'Your account has been deleted.';

  @override
  String get setupTitle => 'Connect Firebase';

  @override
  String get setupBody =>
      'Add your Firebase project configuration, then restart the app. See README.md for the exact steps.';

  @override
  String get firebaseNotConfigured =>
      'Firebase is not configured on this build.';

  @override
  String get configError => 'Configuration required';

  @override
  String points(int points) {
    return '+$points XP';
  }

  @override
  String get seeOnMap => 'Open in maps';

  @override
  String coordinates(String lat, String lng) {
    return '$lat, $lng';
  }

  @override
  String byName(String name) {
    return 'By $name';
  }

  @override
  String get reviewNote => 'Reviewer note';

  @override
  String get invalidCredentials => 'Email or password is incorrect.';

  @override
  String get emailInUse => 'An account already exists with this email.';

  @override
  String get weakPassword => 'Choose a stronger password.';

  @override
  String get tooManyRequests => 'Too many attempts. Try again later.';

  @override
  String get signInDisabled => 'This sign-in method is not enabled.';

  @override
  String get bookTickets => 'Book tickets';

  @override
  String get visitDate => 'Visit date';

  @override
  String get chooseDate => 'Choose date';

  @override
  String get ticketCategoryNepali => 'Nepali';

  @override
  String get ticketCategorySaarc => 'SAARC';

  @override
  String get ticketCategoryForeign => 'Foreign';

  @override
  String get ticketType => 'Ticket type';

  @override
  String get quantity => 'Quantity';

  @override
  String ticketsSelected(int count) {
    return '$count tickets';
  }

  @override
  String get total => 'Total';

  @override
  String get priceNote => 'The server confirms the final price before payment.';

  @override
  String get noTicketsForCategory =>
      'No tickets are available for your country category at this site.';

  @override
  String get continueToPayment => 'Continue to payment';

  @override
  String get bookingSummary => 'Booking summary';

  @override
  String get selectAtLeastOne => 'Choose at least one ticket.';

  @override
  String get bookUpTo90Days => 'You can book up to 90 days ahead.';

  @override
  String holdNotice(int minutes) {
    return 'Tickets are held for $minutes minutes while you pay.';
  }

  @override
  String holdExpiresIn(String time) {
    return 'Hold expires in $time';
  }

  @override
  String get holdExpired => 'This hold has expired. Please book again.';

  @override
  String get payment => 'Payment';

  @override
  String get choosePayment => 'Choose a payment method';

  @override
  String payNow(String amount) {
    return 'Pay $amount';
  }

  @override
  String get payWithEsewa => 'Pay with eSewa';

  @override
  String get payWithKhalti => 'Pay with Khalti';

  @override
  String get demoPaymentTitle => 'Demo payment';

  @override
  String get demoPaymentBody =>
      'Payments are running in demo mode. No money will be charged.';

  @override
  String get confirmTestPayment => 'Confirm test payment';

  @override
  String get realPaymentNote =>
      'Complete the payment in the browser, then return here to confirm.';

  @override
  String get confirmPayment => 'I have paid — confirm';

  @override
  String get paymentSuccess => 'Payment successful';

  @override
  String get paymentSuccessBody =>
      'Your tickets are ready. Show the QR code at the entrance.';

  @override
  String get viewTicket => 'View ticket';

  @override
  String get viewAllTickets => 'All tickets';

  @override
  String get paymentNotConfirmed => 'Payment not confirmed yet';

  @override
  String get bookingCancelled => 'Booking cancelled';

  @override
  String get bookingExpired => 'Booking expired';

  @override
  String get cancelBooking => 'Cancel booking';

  @override
  String get cancelBookingConfirm => 'Release these held tickets?';

  @override
  String get keepBooking => 'Keep booking';

  @override
  String bookingRef(int id) {
    return 'Booking #$id';
  }

  @override
  String get statusAwaitingPayment => 'Awaiting payment';

  @override
  String get statusPaid => 'Paid';

  @override
  String get statusExpired => 'Expired';

  @override
  String get statusCancelled => 'Cancelled';

  @override
  String get statusRefunded => 'Refunded';

  @override
  String get statusValid => 'Valid';

  @override
  String get statusUsed => 'Used';

  @override
  String get yourTickets => 'Your tickets';

  @override
  String get bookingHistory => 'Booking history';

  @override
  String get noBookings => 'No bookings yet.';

  @override
  String get noBookingsBody =>
      'Book a ticket to a heritage site and your QR ticket will appear here.';

  @override
  String ticketsCount(int count) {
    return '$count tickets';
  }

  @override
  String get showQr => 'Show this QR code at the entrance.';

  @override
  String ticketValidOn(String date) {
    return 'Valid on $date';
  }

  @override
  String ticketUsedOn(String date) {
    return 'Used on $date';
  }

  @override
  String get ticketLabel => 'Ticket';

  @override
  String get bookingLabel => 'Booking';

  @override
  String get offlineTicket => 'Offline copy';

  @override
  String get offlineTicketBody =>
      'You are offline. This saved ticket may not reflect the latest status.';

  @override
  String get offlineBookings => 'Showing saved bookings. Connect to refresh.';

  @override
  String get presentQr => 'Present this code at the entrance.';

  @override
  String get bookAgain => 'Book again';

  @override
  String get siteLabel => 'Heritage site';

  @override
  String get paymentMethod => 'Payment method';

  @override
  String get demoMode => 'Demo mode';

  @override
  String get amountDue => 'Amount due';

  @override
  String get processingPayment => 'Processing payment...';

  @override
  String paidOn(String date) {
    return 'Paid $date';
  }

  @override
  String get validFor => 'Valid for';

  @override
  String get scanQrHint => 'Keep your screen bright when scanning.';

  @override
  String get bookingDetails => 'Booking details';

  @override
  String get resumePayment => 'Complete payment';

  @override
  String get paymentCancelled => 'Payment was cancelled.';

  @override
  String get paymentExpired => 'The payment hold expired.';

  @override
  String get checkAgain => 'Check again';

  @override
  String get decreaseQuantity => 'Remove one';

  @override
  String get increaseQuantity => 'Add one';

  @override
  String get scannerTitle => 'Scan tickets';

  @override
  String get scannerHint => 'Point the camera at the visitor\'s QR ticket.';

  @override
  String get scannerChecking => 'Checking ticket...';

  @override
  String get scannerTorch => 'Torch';

  @override
  String get scannerManualTitle => 'Enter a code';

  @override
  String get scannerCodeLabel => 'Ticket code or link';

  @override
  String get scannerCodeHint => 'Paste the text from the QR code';

  @override
  String get scannerSubmit => 'Check ticket';

  @override
  String get scannerNext => 'Scan next';

  @override
  String get scannerCameraUnavailable =>
      'Camera unavailable. Enter the ticket code below.';

  @override
  String get scannerValidTitle => 'Valid ticket';

  @override
  String get scannerValidDescription =>
      'Welcome in. This visit was added to the visitor\'s passport.';

  @override
  String get scannerInvalidTitle => 'Not a valid ticket';

  @override
  String get scannerInvalidDescription =>
      'This code is not a Nepal Heritage ticket.';

  @override
  String get scannerAlreadyUsedTitle => 'Already used';

  @override
  String get scannerAlreadyUsedDescription =>
      'This ticket has already been scanned.';

  @override
  String get scannerWrongSiteTitle => 'Wrong site';

  @override
  String get scannerWrongSiteDescription =>
      'This ticket belongs to another heritage site.';

  @override
  String get scannerExpiredTitle => 'Expired';

  @override
  String get scannerExpiredDescription => 'The visit date has passed.';

  @override
  String get scannerNotYetValidTitle => 'Not valid yet';

  @override
  String get scannerNotYetValidDescription =>
      'This ticket is for a future visit date.';

  @override
  String get scannerCancelledTitle => 'Cancelled';

  @override
  String get scannerCancelledDescription =>
      'This ticket or booking was cancelled.';

  @override
  String get scannerNotPaidTitle => 'Not paid';

  @override
  String get scannerNotPaidDescription => 'This booking has not been paid for.';

  @override
  String scannerXpEarned(int points) {
    return '$points XP awarded';
  }

  @override
  String scannerLevelUp(String name) {
    return 'Level up: $name';
  }

  @override
  String scannerBadgeEarned(String name) {
    return 'New badge: $name';
  }

  @override
  String get scannerDailyLimit =>
      'Daily XP limit reached. The visit was still recorded.';

  @override
  String get scannerNoXp => 'No new XP for this visit.';

  @override
  String get periodThisMonth => 'This month';

  @override
  String get periodSeason => 'Last 90 days';

  @override
  String get periodAllTime => 'All time';

  @override
  String leaderboardYourRank(int rank) {
    return 'Your rank: #$rank';
  }

  @override
  String get leaderboardUnranked => 'No rank yet. Earn XP to join the board.';
}
