// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get home => 'Home';

  @override
  String get schedule => 'Schedule';

  @override
  String get feed => 'Feed';

  @override
  String get campus => 'Campus';

  @override
  String get settings => 'Settings';

  @override
  String get language => 'Language';

  @override
  String get profileNameTimeout =>
      'The save is still awaiting confirmation. Check the name before retrying.';

  @override
  String get profileNamePending =>
      'A previous save is still in progress. Try again when it completes.';

  @override
  String get profileNamePartial =>
      'The profile was saved, but the sign-in name could not be confirmed. You can retry.';

  @override
  String get profileNameSaveFailed =>
      'Could not save the name. Please try again.';

  @override
  String get profileTitle => 'Profile and settings';

  @override
  String offline(String date) {
    return 'Offline · data from $date';
  }

  @override
  String get unknownDate => 'unknown date';

  @override
  String cachedDate(String date) {
    return 'Cached data from $date';
  }

  @override
  String get sourceBundledDemo => 'Bundled demo data · not university data';

  @override
  String get sourceDemoApi =>
      'Demo data from the REST API · not university data';

  @override
  String get sourceApi => 'API data';

  @override
  String get sourceCachedDemoApi =>
      'Cached demo data from the REST API · not university data';

  @override
  String get sourceCachedApi => 'Cached API data';

  @override
  String get sourceDemoLabel => 'Demo data · sample content';

  @override
  String get sourceCachedDemoLabel => 'Demo data · saved on this device';

  @override
  String get sourceRefreshFailed => 'Could not refresh. Showing cached data.';

  @override
  String get notFound => 'Not found';

  @override
  String get backHome => 'Home';

  @override
  String get uiNewsAndEvents0 => 'News and events';

  @override
  String get uiNews1 => 'News';

  @override
  String get uiEvents2 => 'Events';

  @override
  String get uiSearchTheFeed3 => 'Search the feed';

  @override
  String get uiFavorites4 => 'Favorites';

  @override
  String get uiNoResults5 => 'No results';

  @override
  String get uiDetails6 => 'Details';

  @override
  String get uiRemoveFromFavorites7 => 'Remove from favorites';

  @override
  String get uiAddToFavorites8 => 'Add to favorites';

  @override
  String get uiSavedToFavorites9 => 'Saved to favorites';

  @override
  String get uiSaveToFavorites10 => 'Save to favorites';

  @override
  String get uiWeekStateManagement11 => 'Week 3: state management';

  @override
  String get uiSchedule12 => 'Schedule';

  @override
  String get uiStudyGroup13 => 'Study group';

  @override
  String get uiFreeDay14 => 'Free day';

  @override
  String get uiNoClassesOnThisDay15 => 'No classes on this day';

  @override
  String get uiCampusDirectory16 => 'Campus directory';

  @override
  String get uiBuildingsAndRooms17 => 'BUILDINGS AND ROOMS';

  @override
  String get uiFindYourClassroom18 => 'Find your classroom';

  @override
  String get uiSearchByBuildingFloorOrRoomNumber19 =>
      'Search by building, floor or room number.';

  @override
  String get uiBuildingFloorOrRoom20 => 'Building, floor or room';

  @override
  String get uiDemoDirectoryGoogleMapsIsPlannedForALaterStage21 =>
      'Demo directory. Google Maps is planned for a later stage.';

  @override
  String get uiNoClassroomsFound22 => 'No classrooms found';

  @override
  String get uiProfile23 => 'Profile';

  @override
  String get uiNextClass24 => 'Next class';

  @override
  String get uiNoClassesForTheSelectedGroup25 =>
      'No classes for the selected group';

  @override
  String get uiQuickAccess26 => 'Quick access';

  @override
  String get uiClasses27 => 'Classes';

  @override
  String get uiCampus28 => 'Campus';

  @override
  String get uiUpcomingEvents29 => 'Upcoming events';

  @override
  String get uiNoUpcomingEvents30 => 'No upcoming events';

  @override
  String get uiNoNews31 => 'No news';

  @override
  String get uiRegistration32 => 'Registration';

  @override
  String get uiSignIn33 => 'Sign in';

  @override
  String get uiYourStudyDayInOnePlace34 => 'Your study day in one place.';

  @override
  String get uiName35 => 'Name';

  @override
  String get uiEnterYourName36 => 'Enter your name';

  @override
  String get uiEnterAValidEmail37 => 'Enter a valid email';

  @override
  String get uiPassword38 => 'Password';

  @override
  String get uiShowPassword39 => 'Show password';

  @override
  String get uiHidePassword40 => 'Hide password';

  @override
  String get uiAtLeastCharacters41 => 'At least 6 characters';

  @override
  String get uiConfirmPassword42 => 'Confirm password';

  @override
  String get uiPasswordsDoNotMatch43 => 'Passwords do not match';

  @override
  String get uiCreateAccount44 => 'Create account';

  @override
  String get uiSignInNow45 => 'Sign in now';

  @override
  String get uiAlreadyHaveAnAccount46 => 'Already have an account';

  @override
  String get uiSignInWithGoogle47 => 'Sign in with Google';

  @override
  String get uiResetPassword48 => 'Reset password';

  @override
  String get uiIfTheAccountExistsAPasswordResetEmailHasBeenSent49 =>
      'If the account exists, a password reset email has been sent. Check your Inbox and Spam folders. If the email is in Spam, mark it as Not spam.';

  @override
  String get uiGuest50 => 'Guest';

  @override
  String get uiDemoMode51 => 'Demo mode';

  @override
  String get uiCouldNotLoadTheFirestoreProfile52 =>
      'Could not load the Firestore profile';

  @override
  String get uiNameNotSpecified53 => 'Name not specified';

  @override
  String get uiCancel54 => 'Cancel';

  @override
  String get uiSave55 => 'Save';

  @override
  String get uiEditName56 => 'Edit name';

  @override
  String get uiStudies57 => 'Studies';

  @override
  String get uiSelectedGroup58 => 'Selected group';

  @override
  String get uiApplication59 => 'Application';

  @override
  String get uiTheme60 => 'Theme';

  @override
  String get uiSystem61 => 'System';

  @override
  String get uiLight62 => 'Light';

  @override
  String get uiDark63 => 'Dark';

  @override
  String get uiPushNotifications64 => 'Push notifications';

  @override
  String get uiPushNotificationsUnavailable65 =>
      'Push notifications unavailable';

  @override
  String get uiConnectionIsNotConfiguredYet66 =>
      'Connection is not configured yet';

  @override
  String get uiInformation67 => 'Information';

  @override
  String get uiAbout68 => 'About';

  @override
  String get uiScheduleNewsAndCampusDirectoryDemoDataIsLabeled69 =>
      'Schedule, news and campus directory. Demo data is labeled.';

  @override
  String get uiSignOut70 => 'Sign out';

  @override
  String get uiExitDemo71 => 'Exit demo';

  @override
  String get uiCouldNotRefreshData72 => 'Could not refresh data';

  @override
  String get uiRetry73 => 'Retry';

  @override
  String get uiLoadingData74 => 'Loading data';

  @override
  String get uiDataSource75 => 'Data source';

  @override
  String get uiOk76 => 'OK';

  @override
  String get uiNotFound77 => 'Not found';

  @override
  String get uiThePageOrItemDoesNotExist78 => 'The page or item does not exist';

  @override
  String get uiGoHome79 => 'Go home';

  @override
  String get uiLoadingSettings80 => 'Loading settings?';

  @override
  String get uiCouldNotLoadLocalDataCheckStorageAccessAndTryAgain81 =>
      'Could not load local data. Check storage access and try again.';

  @override
  String get uiNow82 => 'Now';

  @override
  String get allItems => 'All';

  @override
  String get guest => 'guest';

  @override
  String get lecture => 'Lecture';

  @override
  String get practice => 'Practice';

  @override
  String get lab => 'Lab';

  @override
  String welcome(String name) {
    return 'Welcome, $name!';
  }

  @override
  String lessonCount(String count) {
    return 'Classes: $count';
  }

  @override
  String groupLabel(String group) {
    return 'Group $group';
  }

  @override
  String weekdayLabel(String day) {
    return 'Weekday: $day';
  }

  @override
  String roomLabel(String room) {
    return 'Room $room';
  }

  @override
  String floorLabel(String floor) {
    return 'Floor $floor';
  }

  @override
  String get designPalette => 'Color palette';

  @override
  String get designTypography => 'Typography';

  @override
  String get designButtons => 'Buttons';

  @override
  String get designSecondary => 'Secondary';

  @override
  String get designOutline => 'Outline';

  @override
  String get designTextAction => 'Text action';

  @override
  String get designDisabled => 'Disabled';

  @override
  String get designInputs => 'Input fields';

  @override
  String get designSearch => 'Search the campus';

  @override
  String get designFieldError => 'Check the room number';

  @override
  String get designCards => 'Cards';

  @override
  String get designLesson => 'Introduction to design';

  @override
  String get designTeacher => 'Alex Morgan';

  @override
  String get designTask => 'Prepare for the seminar';

  @override
  String get designNavigation => 'Navigation';

  @override
  String get designDialog => 'Dialog';

  @override
  String get designSheet => 'Bottom sheet';

  @override
  String get designLoading => 'Loading timetable';

  @override
  String get designOffline => 'Offline · saved timetable';

  @override
  String get designTitle => 'Component gallery';

  @override
  String get designLight => 'Light theme';

  @override
  String get designDark => 'Dark theme';

  @override
  String get designIntro => 'Your study day starts here';

  @override
  String get designIntroBody =>
      'Classes, events and campus places in one place.';

  @override
  String get designCardTitle => 'Group CS-221';

  @override
  String get designCardBody =>
      'The next class is in the main building. It starts in 20 minutes.';

  @override
  String get designCategories => 'Categories';

  @override
  String get designStudy => 'Studies';

  @override
  String get designEvents => 'Events';

  @override
  String get designPlaces => 'Buildings';

  @override
  String get designNews => 'News';

  @override
  String get designFilters => 'Filters and actions';

  @override
  String get designRoute => 'Directions';

  @override
  String get designSort => 'Sort';

  @override
  String get designMap => 'Map';

  @override
  String get designFavorite => 'Save to favorites';

  @override
  String get designShare => 'Share';

  @override
  String get designPhoto => 'Illustration of a graduate gathering';

  @override
  String get designBadge => 'Campus event';

  @override
  String get designListing => 'Graduate gathering';

  @override
  String get designLocation => 'Central square';

  @override
  String get designTime => '18:00';

  @override
  String get designStats => 'At a glance';

  @override
  String get designSeats => 'Seats';

  @override
  String get designFloor => 'Floor';

  @override
  String get designDuration => 'Minutes';

  @override
  String get designRoom => 'Room';

  @override
  String get designStates => 'Screen states';

  @override
  String get designEmptyTitle => 'All done for today';

  @override
  String get designEmptyBody => 'No new events yet. Check back later.';

  @override
  String get designErrorTitle => 'Could not load events';

  @override
  String get designErrorBody => 'Check your connection and try again.';

  @override
  String get designSheetHandle => 'Bottom sheet handle';

  @override
  String get designFeedback => 'Example action completed';

  @override
  String get imageNews => 'News illustration';

  @override
  String get imageEvent => 'Event illustration';

  @override
  String get imageBuilding => 'Building illustration';

  @override
  String get imageTeacher => 'Teacher avatar';

  @override
  String get imageSubject => 'Subject illustration';

  @override
  String get imageLoading => 'Loading image';

  @override
  String get navMap => 'Map';

  @override
  String get navProfile => 'Profile';

  @override
  String get shareContent => 'Share';

  @override
  String get sortContent => 'Sort';

  @override
  String get nextClass => 'Next class';

  @override
  String get todayClasses => 'Today';

  @override
  String get routeRoom => 'Directions';

  @override
  String get studyCategory => 'Study';

  @override
  String get sportCategory => 'Sport';

  @override
  String get scienceCategory => 'Science';

  @override
  String get filterContent => 'Filters';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get noNotifications => 'No new notifications';

  @override
  String get currentClass => 'In progress';

  @override
  String get weekLabel => 'Week';

  @override
  String get previousWeek => 'Previous week';

  @override
  String get nextWeek => 'Next week';

  @override
  String startsIn(String minutes) {
    return 'in $minutes min';
  }

  @override
  String readDuration(String minutes) {
    return '$minutes min';
  }

  @override
  String get copiedContent => 'Link copied';

  @override
  String get detailWhere => 'Location';

  @override
  String get detailTeacher => 'Teacher';

  @override
  String get detailSubject => 'Subject';

  @override
  String get detailNotes => 'Materials and notes';

  @override
  String get detailNext => 'Next classes in this subject';

  @override
  String get detailMaterials => 'Materials';

  @override
  String get detailSyllabus => 'Course syllabus';

  @override
  String get detailWeekly => 'Weekly schedule';

  @override
  String get detailSubjects => 'Teacher’s subjects';

  @override
  String get detailContact => 'Contacts';

  @override
  String get detailWrite => 'Email';

  @override
  String get detailCopyEmail => 'Copy email';

  @override
  String get detailMap => 'Show on map';

  @override
  String get detailRooms => 'Rooms';

  @override
  String get detailCredits => 'Credits';

  @override
  String get detailHours => 'Hours per week';

  @override
  String get detailAssessment => 'Assessment';

  @override
  String get detailDuration => 'Duration, min';

  @override
  String get detailTime => 'Time';

  @override
  String get detailFloors => 'Floors';

  @override
  String get detailCapacity => 'Capacity';

  @override
  String get detailFloor => 'Floor';

  @override
  String get detailOffice => 'Office';

  @override
  String get detailMissing => 'Not specified';

  @override
  String get detailNoMaterials => 'No materials yet';

  @override
  String get detailNoLessons => 'No classes yet';

  @override
  String detailRoom(String number) {
    return 'Room: $number';
  }

  @override
  String detailRoomSummary(String floor, String number) {
    return 'Floor $floor · Room $number';
  }

  @override
  String get detailDemoPlan => 'Demonstration campus plan';

  @override
  String get detailAddress => 'Address';

  @override
  String get detailCopy => 'Copy';

  @override
  String get detailPhoto => 'Cover';

  @override
  String get detailShare => 'Copy link';

  @override
  String get detailOfficeHours => 'Office hours';

  @override
  String get detailCount => 'Rooms';

  @override
  String detailRoomHint(String floor) {
    return 'Floor $floor, ask reception for directions';
  }

  @override
  String get pastClass => 'Class finished';

  @override
  String get articleAbout => 'About the event';

  @override
  String get articleOrganizer => 'Organizer';

  @override
  String get articlePrice => 'Admission';

  @override
  String get articleFree => 'Free';

  @override
  String get articleFacts => 'Key facts';

  @override
  String get noUpcomingEvents => 'No upcoming events';

  @override
  String get noUpcomingEventsHint => 'Scheduled events will appear here.';

  @override
  String get mapCampus => 'Campus plan';

  @override
  String get mapExpand => 'Expand map';

  @override
  String get mapBannerHint =>
      'Select a building on the plan or expand the map.';

  @override
  String get mapAllBuildings => 'All buildings';

  @override
  String get mapFreeOnly => 'Available now';

  @override
  String get mapFree => 'Available by timetable';

  @override
  String get mapOccupied => 'Class in progress';

  @override
  String get mapAvailabilityNote =>
      'Availability is based on the loaded timetable for all groups. Bookings and physical occupancy are not included.';

  @override
  String get mapCheckedAt => 'Status at';

  @override
  String get mapEmptyHint =>
      'Try another room or building, or turn off the availability filter.';

  @override
  String get mapResetFilters => 'Reset filters';

  @override
  String get mapClearSearch => 'Clear search';

  @override
  String get mapClose => 'Close';

  @override
  String get mapEquipment => 'Equipment';

  @override
  String get mapTodaySchedule => 'Classes in this room today';

  @override
  String get mapNextClass => 'Next class';

  @override
  String get mapLessonDetails => 'Class details';

  @override
  String get mapFreeCount => 'Available by timetable';

  @override
  String get mapNoBuildings => 'No buildings added yet';

  @override
  String get tasksTitle => 'Personal tasks';

  @override
  String get tasksAdd => 'Add';

  @override
  String get tasksNew => 'New task';

  @override
  String get tasksName => 'Task title';

  @override
  String get tasksNameRequired => 'Enter a task title';

  @override
  String get tasksNotes => 'Note (optional)';

  @override
  String get tasksPickDate => 'Choose a date';

  @override
  String get tasksClearDate => 'Remove date';

  @override
  String get tasksNoDate => 'No due date';

  @override
  String get tasksOverdue => 'Overdue';

  @override
  String get tasksSaving => 'Saving…';

  @override
  String get tasksEdit => 'Edit';

  @override
  String get tasksDelete => 'Delete';

  @override
  String get tasksDeleteConfirm => 'Delete task?';

  @override
  String get tasksActions => 'Task actions';

  @override
  String get tasksComplete => 'Mark completion';

  @override
  String get tasksOpen => 'Open';

  @override
  String get tasksDone => 'Completed';

  @override
  String get tasksEmpty => 'Add a personal task or deadline';

  @override
  String get tasksLocalHint => 'Saved on this device';

  @override
  String get tasksLoadError => 'Could not load tasks';

  @override
  String get tasksSaveError => 'Could not save the task. Try again.';

  @override
  String get tasksShowAll => 'Show all tasks';

  @override
  String get tasksCollapse => 'Show less';

  @override
  String get homeLessonDetails => 'Class details';

  @override
  String get homeNoRemainingClasses => 'No more classes today';

  @override
  String get homeCampusNews => 'On campus';

  @override
  String homeStartsInHours(String hours, String minutes) {
    return 'in $hours h $minutes min';
  }

  @override
  String homeTomorrowAt(String time) {
    return 'tomorrow at $time';
  }

  @override
  String get feedOldestFirst => 'Earliest first';

  @override
  String get feedLoadMore => 'Load more';

  @override
  String get feedNewestFirst => 'Latest first';

  @override
  String get firebaseStartupTimeout =>
      'Firebase is not responding. Check your internet connection and restart the app.';

  @override
  String get mapOpenOsm => 'Open OpenStreetMap';

  @override
  String get mapTilesFailed =>
      'Some map tiles are unavailable. Open the campus plan.';

  @override
  String get mapAvailabilityUnknown => 'Insufficient timetable data';

  @override
  String get mapOpenGoogle => 'Open Google Maps';

  @override
  String get mapGoogleUnavailable =>
      'Google Maps is unavailable. Return to the campus plan.';

  @override
  String get mapAlmauLocation =>
      'AlmaU — 227 Rozybakiev Street, Almaty. Other buildings are on the campus plan.';

  @override
  String get mapCenterCampus => 'Center the map on campus';

  @override
  String get mapLocateMe => 'My location';

  @override
  String get mapLocationDenied =>
      'Location access was denied. Check the app or site permissions.';

  @override
  String get mapLocationUnavailable =>
      'Could not get your location. Check that location services are enabled.';

  @override
  String get taskPhoto => 'Task photo';

  @override
  String get taskTakePhoto => 'Take photo';

  @override
  String get taskRemovePhoto => 'Remove photo';

  @override
  String get taskDeviceUnsupported =>
      'Camera, sensor and battery are available in the Android app.';

  @override
  String get taskCameraDenied =>
      'Camera access denied. Check your Android permissions.';

  @override
  String get taskCameraUnavailable => 'Camera unavailable.';

  @override
  String get taskCameraTooLarge =>
      'Photo exceeds 1 MiB. Try taking another photo.';

  @override
  String get taskDeviceLevel => 'The phone is level.';

  @override
  String get taskDeviceTilted => 'Level the phone for an overhead photo.';

  @override
  String get taskSensorWaiting => 'Waiting for the accelerometer…';

  @override
  String get taskSensorUnavailable => 'Accelerometer unavailable.';

  @override
  String get taskBattery => 'Battery';

  @override
  String get taskBatteryUnavailable => 'Battery level unavailable.';
}
