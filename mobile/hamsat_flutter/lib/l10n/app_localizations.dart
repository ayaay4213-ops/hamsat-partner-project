import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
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
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @arabic.
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get arabic;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @voiceRooms.
  ///
  /// In en, this message translates to:
  /// **'Voice rooms'**
  String get voiceRooms;

  /// No description provided for @createRoom.
  ///
  /// In en, this message translates to:
  /// **'Create room'**
  String get createRoom;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @mostActive.
  ///
  /// In en, this message translates to:
  /// **'Most active'**
  String get mostActive;

  /// No description provided for @newest.
  ///
  /// In en, this message translates to:
  /// **'Newest'**
  String get newest;

  /// No description provided for @allCountries.
  ///
  /// In en, this message translates to:
  /// **'All countries'**
  String get allCountries;

  /// No description provided for @discoverHamsat.
  ///
  /// In en, this message translates to:
  /// **'Discover HAMSAT'**
  String get discoverHamsat;

  /// No description provided for @gifts.
  ///
  /// In en, this message translates to:
  /// **'Gifts'**
  String get gifts;

  /// No description provided for @wallet.
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get wallet;

  /// No description provided for @store.
  ///
  /// In en, this message translates to:
  /// **'Store'**
  String get store;

  /// No description provided for @members.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get members;

  /// No description provided for @agencies.
  ///
  /// In en, this message translates to:
  /// **'Agencies'**
  String get agencies;

  /// No description provided for @safety.
  ///
  /// In en, this message translates to:
  /// **'Safety'**
  String get safety;

  /// No description provided for @rooms.
  ///
  /// In en, this message translates to:
  /// **'Rooms'**
  String get rooms;

  /// No description provided for @moments.
  ///
  /// In en, this message translates to:
  /// **'Moments'**
  String get moments;

  /// No description provided for @messages.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get messages;

  /// No description provided for @myProfile.
  ///
  /// In en, this message translates to:
  /// **'My profile'**
  String get myProfile;

  /// No description provided for @welcomeTagline.
  ///
  /// In en, this message translates to:
  /// **'A space for connection and beauty'**
  String get welcomeTagline;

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

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @signInToHamsat.
  ///
  /// In en, this message translates to:
  /// **'Sign in to HAMSAT'**
  String get signInToHamsat;

  /// No description provided for @introHeadline.
  ///
  /// In en, this message translates to:
  /// **'Where voices meet hearts'**
  String get introHeadline;

  /// No description provided for @introSubline.
  ///
  /// In en, this message translates to:
  /// **'Voice rooms · New friends · Moments that stay'**
  String get introSubline;

  /// No description provided for @videoFallback.
  ///
  /// In en, this message translates to:
  /// **'You can continue while HAMSAT loads.'**
  String get videoFallback;

  /// No description provided for @startNow.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get startNow;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @emailHint.
  ///
  /// In en, this message translates to:
  /// **'name@example.com'**
  String get emailHint;

  /// No description provided for @emailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get emailInvalid;

  /// No description provided for @passwordMinLength.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 8 characters.'**
  String get passwordMinLength;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @invalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Email or password is incorrect. If your older account has no password, use “Forgot password?” to set one.'**
  String get invalidCredentials;

  /// No description provided for @emailAlreadyRegistered.
  ///
  /// In en, this message translates to:
  /// **'This email is already registered. Sign in or use “Forgot password?” to set a password for your existing account.'**
  String get emailAlreadyRegistered;

  /// No description provided for @weakPassword.
  ///
  /// In en, this message translates to:
  /// **'Choose a stronger password with at least 8 characters.'**
  String get weakPassword;

  /// No description provided for @rateLimit.
  ///
  /// In en, this message translates to:
  /// **'Too many requests. Wait a moment and try again.'**
  String get rateLimit;

  /// No description provided for @authUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unable to connect to sign-in. Please try again.'**
  String get authUnavailable;

  /// No description provided for @signupNeedsConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Your account was created. Check your email to confirm it for the first time.'**
  String get signupNeedsConfirmation;

  /// No description provided for @signupSuccess.
  ///
  /// In en, this message translates to:
  /// **'Your account was created successfully. Welcome to HAMSAT.'**
  String get signupSuccess;

  /// No description provided for @resetEmailRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your email first so we can send a password reset link.'**
  String get resetEmailRequired;

  /// No description provided for @resetSent.
  ///
  /// In en, this message translates to:
  /// **'We sent a password reset link. Use it once, then sign in with your email and password.'**
  String get resetSent;

  /// No description provided for @resetUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unable to send the reset link. Please try again.'**
  String get resetUnavailable;

  /// No description provided for @authDescription.
  ///
  /// In en, this message translates to:
  /// **'Sign in to HAMSAT with your email and password. Your email address will not appear as your public name.'**
  String get authDescription;

  /// No description provided for @createAccountAction.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccountAction;

  /// No description provided for @signInAction.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInAction;

  /// No description provided for @recoveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Set a new password'**
  String get recoveryTitle;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get confirmPassword;

  /// No description provided for @passwordMismatch.
  ///
  /// In en, this message translates to:
  /// **'The passwords do not match.'**
  String get passwordMismatch;

  /// No description provided for @passwordSaved.
  ///
  /// In en, this message translates to:
  /// **'Your password is saved. You can now sign in with your email and password.'**
  String get passwordSaved;

  /// No description provided for @passwordSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to save your password. Please try again.'**
  String get passwordSaveFailed;

  /// No description provided for @savePasswordAction.
  ///
  /// In en, this message translates to:
  /// **'Save password'**
  String get savePasswordAction;

  /// No description provided for @notificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTitle;

  /// No description provided for @markAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all as read'**
  String get markAllRead;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @noNotifications.
  ///
  /// In en, this message translates to:
  /// **'No notifications yet.'**
  String get noNotifications;

  /// No description provided for @notificationRead.
  ///
  /// In en, this message translates to:
  /// **'Notification marked as read.'**
  String get notificationRead;

  /// No description provided for @roomNotificationFallback.
  ///
  /// In en, this message translates to:
  /// **'HAMSAT room'**
  String get roomNotificationFallback;

  /// No description provided for @roomNotificationNotFound.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find the room linked to this notification.'**
  String get roomNotificationNotFound;

  /// No description provided for @loginRequired.
  ///
  /// In en, this message translates to:
  /// **'Please sign in first.'**
  String get loginRequired;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @profileSettings.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get profileSettings;

  /// No description provided for @displayName.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get displayName;

  /// No description provided for @enterDisplayName.
  ///
  /// In en, this message translates to:
  /// **'Enter a display name'**
  String get enterDisplayName;

  /// No description provided for @username.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get username;

  /// No description provided for @chooseUsernameNoEmail.
  ///
  /// In en, this message translates to:
  /// **'Choose a username without an email address'**
  String get chooseUsernameNoEmail;

  /// No description provided for @bio.
  ///
  /// In en, this message translates to:
  /// **'About you'**
  String get bio;

  /// No description provided for @country.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get country;

  /// No description provided for @changeAvatar.
  ///
  /// In en, this message translates to:
  /// **'Change profile photo'**
  String get changeAvatar;

  /// No description provided for @avatarSelected.
  ///
  /// In en, this message translates to:
  /// **'Profile photo selected'**
  String get avatarSelected;

  /// No description provided for @changeCover.
  ///
  /// In en, this message translates to:
  /// **'Change profile cover'**
  String get changeCover;

  /// No description provided for @coverSelected.
  ///
  /// In en, this message translates to:
  /// **'Cover image selected'**
  String get coverSelected;

  /// No description provided for @saveProfile.
  ///
  /// In en, this message translates to:
  /// **'Save profile'**
  String get saveProfile;

  /// No description provided for @createVoiceRoom.
  ///
  /// In en, this message translates to:
  /// **'Create voice room'**
  String get createVoiceRoom;

  /// No description provided for @roomName.
  ///
  /// In en, this message translates to:
  /// **'Room name'**
  String get roomName;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @membersTooltip.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get membersTooltip;

  /// No description provided for @notificationsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTooltip;

  /// No description provided for @defaultMember.
  ///
  /// In en, this message translates to:
  /// **'Member'**
  String get defaultMember;

  /// No description provided for @walletBalance.
  ///
  /// In en, this message translates to:
  /// **'Your wallet balance'**
  String get walletBalance;

  /// No description provided for @defaultRoom.
  ///
  /// In en, this message translates to:
  /// **'HAMSAT room'**
  String get defaultRoom;

  /// No description provided for @voiceRoom.
  ///
  /// In en, this message translates to:
  /// **'Voice room'**
  String get voiceRoom;

  /// No description provided for @noRoomsVisible.
  ///
  /// In en, this message translates to:
  /// **'No rooms are visible right now'**
  String get noRoomsVisible;

  /// No description provided for @homeLoadError.
  ///
  /// In en, this message translates to:
  /// **'Unable to load HAMSAT data'**
  String get homeLoadError;

  /// No description provided for @walletTitle.
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get walletTitle;

  /// No description provided for @dailyRewardClaimed.
  ///
  /// In en, this message translates to:
  /// **'Daily reward claimed.'**
  String get dailyRewardClaimed;

  /// No description provided for @walletLoadError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load wallet'**
  String get walletLoadError;

  /// No description provided for @coinsBalance.
  ///
  /// In en, this message translates to:
  /// **'Coins balance'**
  String get coinsBalance;

  /// No description provided for @claimDailyReward.
  ///
  /// In en, this message translates to:
  /// **'Claim daily reward'**
  String get claimDailyReward;

  /// No description provided for @dailyRewardClaimedToday.
  ///
  /// In en, this message translates to:
  /// **'Today\'s reward claimed'**
  String get dailyRewardClaimedToday;

  /// No description provided for @latestTransactions.
  ///
  /// In en, this message translates to:
  /// **'Recent transactions'**
  String get latestTransactions;

  /// No description provided for @noTransactions.
  ///
  /// In en, this message translates to:
  /// **'No transactions yet.'**
  String get noTransactions;

  /// No description provided for @walletTransactionFallback.
  ///
  /// In en, this message translates to:
  /// **'Wallet transaction'**
  String get walletTransactionFallback;

  /// No description provided for @storeAndInventory.
  ///
  /// In en, this message translates to:
  /// **'Store & inventory'**
  String get storeAndInventory;

  /// No description provided for @confirmPurchase.
  ///
  /// In en, this message translates to:
  /// **'Confirm purchase'**
  String get confirmPurchase;

  /// No description provided for @purchasePrompt.
  ///
  /// In en, this message translates to:
  /// **'Purchase {itemName} for {price} Coins?'**
  String purchasePrompt(String itemName, String price);

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @purchaseSuccess.
  ///
  /// In en, this message translates to:
  /// **'Purchase successful.'**
  String get purchaseSuccess;

  /// No description provided for @itemEquipped.
  ///
  /// In en, this message translates to:
  /// **'Item equipped.'**
  String get itemEquipped;

  /// No description provided for @itemUnequipped.
  ///
  /// In en, this message translates to:
  /// **'Item unequipped.'**
  String get itemUnequipped;

  /// No description provided for @shopTab.
  ///
  /// In en, this message translates to:
  /// **'Store'**
  String get shopTab;

  /// No description provided for @inventoryTab.
  ///
  /// In en, this message translates to:
  /// **'My inventory'**
  String get inventoryTab;

  /// No description provided for @noAvailableItems.
  ///
  /// In en, this message translates to:
  /// **'No items are available right now.'**
  String get noAvailableItems;

  /// No description provided for @itemFallback.
  ///
  /// In en, this message translates to:
  /// **'Item'**
  String get itemFallback;

  /// No description provided for @owned.
  ///
  /// In en, this message translates to:
  /// **'Owned'**
  String get owned;

  /// No description provided for @buy.
  ///
  /// In en, this message translates to:
  /// **'Buy'**
  String get buy;

  /// No description provided for @noInventoryItems.
  ///
  /// In en, this message translates to:
  /// **'You haven\'t collected any items yet.'**
  String get noInventoryItems;

  /// No description provided for @equip.
  ///
  /// In en, this message translates to:
  /// **'Equip'**
  String get equip;

  /// No description provided for @unequipTooltip.
  ///
  /// In en, this message translates to:
  /// **'Unequip item'**
  String get unequipTooltip;

  /// No description provided for @messagesTitle.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get messagesTitle;

  /// No description provided for @noConversations.
  ///
  /// In en, this message translates to:
  /// **'No conversations yet.'**
  String get noConversations;

  /// No description provided for @startConversation.
  ///
  /// In en, this message translates to:
  /// **'Start a conversation'**
  String get startConversation;

  /// No description provided for @usernameOrHamsatId.
  ///
  /// In en, this message translates to:
  /// **'Username or HAMSAT ID'**
  String get usernameOrHamsatId;

  /// No description provided for @continueAction.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueAction;

  /// No description provided for @blockMemberTitle.
  ///
  /// In en, this message translates to:
  /// **'Block this member?'**
  String get blockMemberTitle;

  /// No description provided for @unblockMemberTitle.
  ///
  /// In en, this message translates to:
  /// **'Unblock this member?'**
  String get unblockMemberTitle;

  /// No description provided for @blockDescription.
  ///
  /// In en, this message translates to:
  /// **'This member won\'t be able to message you while blocked.'**
  String get blockDescription;

  /// No description provided for @unblockDescription.
  ///
  /// In en, this message translates to:
  /// **'This member will be able to contact you according to your privacy settings.'**
  String get unblockDescription;

  /// No description provided for @blockMemberAction.
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get blockMemberAction;

  /// No description provided for @unblockMemberAction.
  ///
  /// In en, this message translates to:
  /// **'Unblock member'**
  String get unblockMemberAction;

  /// No description provided for @memberBlocked.
  ///
  /// In en, this message translates to:
  /// **'Member blocked.'**
  String get memberBlocked;

  /// No description provided for @memberUnblocked.
  ///
  /// In en, this message translates to:
  /// **'Member unblocked.'**
  String get memberUnblocked;

  /// No description provided for @dmPrivacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Message privacy'**
  String get dmPrivacyTitle;

  /// No description provided for @whoCanMessage.
  ///
  /// In en, this message translates to:
  /// **'Who can message me'**
  String get whoCanMessage;

  /// No description provided for @everyone.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get everyone;

  /// No description provided for @friendsOnly.
  ///
  /// In en, this message translates to:
  /// **'Friends only'**
  String get friendsOnly;

  /// No description provided for @nobody.
  ///
  /// In en, this message translates to:
  /// **'Nobody'**
  String get nobody;

  /// No description provided for @showOnlineStatus.
  ///
  /// In en, this message translates to:
  /// **'Show online status'**
  String get showOnlineStatus;

  /// No description provided for @readReceipts.
  ///
  /// In en, this message translates to:
  /// **'Read receipts'**
  String get readReceipts;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @privacySaved.
  ///
  /// In en, this message translates to:
  /// **'Message privacy saved.'**
  String get privacySaved;

  /// No description provided for @deleteForMe.
  ///
  /// In en, this message translates to:
  /// **'Delete for me'**
  String get deleteForMe;

  /// No description provided for @deleteForBoth.
  ///
  /// In en, this message translates to:
  /// **'Delete for everyone (within 5 minutes)'**
  String get deleteForBoth;

  /// No description provided for @reportMessage.
  ///
  /// In en, this message translates to:
  /// **'Report message'**
  String get reportMessage;

  /// No description provided for @reportMessageTitle.
  ///
  /// In en, this message translates to:
  /// **'Report a message'**
  String get reportMessageTitle;

  /// No description provided for @reason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get reason;

  /// No description provided for @spamOrFraud.
  ///
  /// In en, this message translates to:
  /// **'Spam or fraud'**
  String get spamOrFraud;

  /// No description provided for @abuseOrHarassment.
  ///
  /// In en, this message translates to:
  /// **'Abuse or harassment'**
  String get abuseOrHarassment;

  /// No description provided for @inappropriateContent.
  ///
  /// In en, this message translates to:
  /// **'Inappropriate content'**
  String get inappropriateContent;

  /// No description provided for @otherReason.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get otherReason;

  /// No description provided for @additionalDetails.
  ///
  /// In en, this message translates to:
  /// **'Additional details'**
  String get additionalDetails;

  /// No description provided for @sendReport.
  ///
  /// In en, this message translates to:
  /// **'Submit report'**
  String get sendReport;

  /// No description provided for @imageTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Image must be no larger than 5 MB.'**
  String get imageTooLarge;

  /// No description provided for @closeRoomBeforeVoiceRecord.
  ///
  /// In en, this message translates to:
  /// **'Close or minimize the voice room before recording a voice message so room audio isn\'t affected.'**
  String get closeRoomBeforeVoiceRecord;

  /// No description provided for @microphonePermissionRequired.
  ///
  /// In en, this message translates to:
  /// **'Microphone permission is required to record a voice message.'**
  String get microphonePermissionRequired;

  /// No description provided for @blockedBanner.
  ///
  /// In en, this message translates to:
  /// **'This member is blocked. Unblock them to resume messaging.'**
  String get blockedBanner;

  /// No description provided for @messageOptions.
  ///
  /// In en, this message translates to:
  /// **'Message options'**
  String get messageOptions;

  /// No description provided for @recordingVoiceMessage.
  ///
  /// In en, this message translates to:
  /// **'Recording voice message…'**
  String get recordingVoiceMessage;

  /// No description provided for @stopAndSendRecording.
  ///
  /// In en, this message translates to:
  /// **'Stop and send recording'**
  String get stopAndSendRecording;

  /// No description provided for @recordVoiceMessage.
  ///
  /// In en, this message translates to:
  /// **'Record a voice message'**
  String get recordVoiceMessage;

  /// No description provided for @attachImage.
  ///
  /// In en, this message translates to:
  /// **'Attach image'**
  String get attachImage;

  /// No description provided for @attachVoiceMessage.
  ///
  /// In en, this message translates to:
  /// **'Attach voice message'**
  String get attachVoiceMessage;

  /// No description provided for @messagingBlockedHint.
  ///
  /// In en, this message translates to:
  /// **'Messaging is disabled because of the block'**
  String get messagingBlockedHint;

  /// No description provided for @writeMessage.
  ///
  /// In en, this message translates to:
  /// **'Write a message'**
  String get writeMessage;

  /// No description provided for @voiceMessagePlaybackFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t play the voice message.'**
  String get voiceMessagePlaybackFailed;

  /// No description provided for @imageMessagePreview.
  ///
  /// In en, this message translates to:
  /// **'📷 Image'**
  String get imageMessagePreview;

  /// No description provided for @voiceMessagePreview.
  ///
  /// In en, this message translates to:
  /// **'🎙️ Voice message'**
  String get voiceMessagePreview;

  /// No description provided for @momentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Moments'**
  String get momentsTitle;

  /// No description provided for @loadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get loadMore;

  /// No description provided for @categoryAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get categoryAll;

  /// No description provided for @categoryEntertainment.
  ///
  /// In en, this message translates to:
  /// **'Entertainment'**
  String get categoryEntertainment;

  /// No description provided for @categoryDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily life'**
  String get categoryDaily;

  /// No description provided for @categoryTravel.
  ///
  /// In en, this message translates to:
  /// **'Travel'**
  String get categoryTravel;

  /// No description provided for @categoryMusic.
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get categoryMusic;

  /// No description provided for @categoryLove.
  ///
  /// In en, this message translates to:
  /// **'Love'**
  String get categoryLove;

  /// No description provided for @categoryHumor.
  ///
  /// In en, this message translates to:
  /// **'Humor'**
  String get categoryHumor;

  /// No description provided for @categoryGaming.
  ///
  /// In en, this message translates to:
  /// **'Gaming'**
  String get categoryGaming;

  /// No description provided for @categoryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get categoryOther;

  /// No description provided for @tabTrending.
  ///
  /// In en, this message translates to:
  /// **'Trending'**
  String get tabTrending;

  /// No description provided for @tabLatest.
  ///
  /// In en, this message translates to:
  /// **'Latest'**
  String get tabLatest;

  /// No description provided for @tabFollowing.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get tabFollowing;

  /// No description provided for @tabSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get tabSaved;

  /// No description provided for @viewsLabel.
  ///
  /// In en, this message translates to:
  /// **'Views'**
  String get viewsLabel;

  /// No description provided for @editedLabel.
  ///
  /// In en, this message translates to:
  /// **' · Edited'**
  String get editedLabel;

  /// No description provided for @saveMoment.
  ///
  /// In en, this message translates to:
  /// **'Save moment'**
  String get saveMoment;

  /// No description provided for @removeSavedMoment.
  ///
  /// In en, this message translates to:
  /// **'Remove from saved'**
  String get removeSavedMoment;

  /// No description provided for @newMoment.
  ///
  /// In en, this message translates to:
  /// **'New moment'**
  String get newMoment;

  /// No description provided for @momentBodyHint.
  ///
  /// In en, this message translates to:
  /// **'Write what you want to share... #hashtag'**
  String get momentBodyHint;

  /// No description provided for @optionalLocation.
  ///
  /// In en, this message translates to:
  /// **'Location (optional)'**
  String get optionalLocation;

  /// No description provided for @supportedMediaFormats.
  ///
  /// In en, this message translates to:
  /// **'Supported formats: JPG, PNG, WEBP, MP4, WEBM, MOV.'**
  String get supportedMediaFormats;

  /// No description provided for @videoTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Video must be no larger than 50 MB.'**
  String get videoTooLarge;

  /// No description provided for @addPhotoOrVideo.
  ///
  /// In en, this message translates to:
  /// **'Add photo or video'**
  String get addPhotoOrVideo;

  /// No description provided for @selectedMediaPrefix.
  ///
  /// In en, this message translates to:
  /// **'Selected: '**
  String get selectedMediaPrefix;

  /// No description provided for @whoCanView.
  ///
  /// In en, this message translates to:
  /// **'Who can view'**
  String get whoCanView;

  /// No description provided for @audienceEveryone.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get audienceEveryone;

  /// No description provided for @audienceFollowers.
  ///
  /// In en, this message translates to:
  /// **'Followers'**
  String get audienceFollowers;

  /// No description provided for @audienceFriends.
  ///
  /// In en, this message translates to:
  /// **'Friends'**
  String get audienceFriends;

  /// No description provided for @audiencePrivate.
  ///
  /// In en, this message translates to:
  /// **'Only me'**
  String get audiencePrivate;

  /// No description provided for @commentsLabel.
  ///
  /// In en, this message translates to:
  /// **'Comments'**
  String get commentsLabel;

  /// No description provided for @commentsDisabled.
  ///
  /// In en, this message translates to:
  /// **'Turn off comments'**
  String get commentsDisabled;

  /// No description provided for @addTextOrMedia.
  ///
  /// In en, this message translates to:
  /// **'Add text, a photo, or a video before publishing.'**
  String get addTextOrMedia;

  /// No description provided for @continuePublishing.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continuePublishing;

  /// No description provided for @unsupportedFileFormat.
  ///
  /// In en, this message translates to:
  /// **'Unsupported file format.'**
  String get unsupportedFileFormat;

  /// No description provided for @momentPublished.
  ///
  /// In en, this message translates to:
  /// **'Moment published.'**
  String get momentPublished;

  /// No description provided for @addComment.
  ///
  /// In en, this message translates to:
  /// **'Add comment'**
  String get addComment;

  /// No description provided for @writeComment.
  ///
  /// In en, this message translates to:
  /// **'Write a comment'**
  String get writeComment;

  /// No description provided for @commentsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Comments are unavailable on this moment.'**
  String get commentsUnavailable;

  /// No description provided for @editText.
  ///
  /// In en, this message translates to:
  /// **'Edit text'**
  String get editText;

  /// No description provided for @deleteMoment.
  ///
  /// In en, this message translates to:
  /// **'Delete moment'**
  String get deleteMoment;

  /// No description provided for @hideMemberMoments.
  ///
  /// In en, this message translates to:
  /// **'Hide this member\'s posts'**
  String get hideMemberMoments;

  /// No description provided for @reportMoment.
  ///
  /// In en, this message translates to:
  /// **'Report moment'**
  String get reportMoment;

  /// No description provided for @deleteMomentConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete moment?'**
  String get deleteMomentConfirm;

  /// No description provided for @deleteMomentBody.
  ///
  /// In en, this message translates to:
  /// **'This post will be deleted from HAMSAT.'**
  String get deleteMomentBody;

  /// No description provided for @editMoment.
  ///
  /// In en, this message translates to:
  /// **'Edit moment'**
  String get editMoment;

  /// No description provided for @emptyMoments.
  ///
  /// In en, this message translates to:
  /// **'There are no moments in this section yet.'**
  String get emptyMoments;

  /// No description provided for @reportComment.
  ///
  /// In en, this message translates to:
  /// **'Report comment'**
  String get reportComment;

  /// No description provided for @commentReportSent.
  ///
  /// In en, this message translates to:
  /// **'Comment report sent.'**
  String get commentReportSent;

  /// No description provided for @reportFlutterDetails.
  ///
  /// In en, this message translates to:
  /// **'Report from the Flutter app'**
  String get reportFlutterDetails;

  /// No description provided for @signInRequired.
  ///
  /// In en, this message translates to:
  /// **'Please sign in first.'**
  String get signInRequired;

  /// No description provided for @categoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get categoryLabel;

  /// No description provided for @sendAction.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get sendAction;

  /// No description provided for @giftCategoryFixed.
  ///
  /// In en, this message translates to:
  /// **'Fixed gifts'**
  String get giftCategoryFixed;

  /// No description provided for @giftCategoryLucky.
  ///
  /// In en, this message translates to:
  /// **'Lucky gifts'**
  String get giftCategoryLucky;

  /// No description provided for @giftCategoryCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom gifts'**
  String get giftCategoryCustom;

  /// No description provided for @giftCategoryLuxury.
  ///
  /// In en, this message translates to:
  /// **'Luxury gifts'**
  String get giftCategoryLuxury;

  /// No description provided for @giftCategoryGeneric.
  ///
  /// In en, this message translates to:
  /// **'Gifts'**
  String get giftCategoryGeneric;

  /// No description provided for @giftRecipientHint.
  ///
  /// In en, this message translates to:
  /// **'Enter the recipient username or HAMSAT ID.'**
  String get giftRecipientHint;

  /// No description provided for @giftMemberNotFound.
  ///
  /// In en, this message translates to:
  /// **'Member not found.'**
  String get giftMemberNotFound;

  /// No description provided for @giftConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm gift'**
  String get giftConfirmTitle;

  /// No description provided for @giftConfirmPrompt.
  ///
  /// In en, this message translates to:
  /// **'Send {gift} to {recipient} for {price} Coins?'**
  String giftConfirmPrompt(Object gift, Object price, Object recipient);

  /// No description provided for @giftSend.
  ///
  /// In en, this message translates to:
  /// **'Send gift'**
  String get giftSend;

  /// No description provided for @giftSent.
  ///
  /// In en, this message translates to:
  /// **'Gift sent.'**
  String get giftSent;

  /// No description provided for @giftTitle.
  ///
  /// In en, this message translates to:
  /// **'Gifts'**
  String get giftTitle;

  /// No description provided for @giftRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get giftRetry;

  /// No description provided for @giftRecipientLabel.
  ///
  /// In en, this message translates to:
  /// **'Recipient: username or HAMSAT ID'**
  String get giftRecipientLabel;

  /// No description provided for @giftRecipientPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'username or HAMSAT-000123'**
  String get giftRecipientPlaceholder;

  /// No description provided for @giftEmptyCategory.
  ///
  /// In en, this message translates to:
  /// **'No gifts are currently available.'**
  String get giftEmptyCategory;

  /// No description provided for @giftFallbackName.
  ///
  /// In en, this message translates to:
  /// **'Gift'**
  String get giftFallbackName;

  /// No description provided for @blockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Blocked users'**
  String get blockedTitle;

  /// No description provided for @unblockConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Unblock user?'**
  String get unblockConfirmTitle;

  /// No description provided for @unblockConfirmPrompt.
  ///
  /// In en, this message translates to:
  /// **'Unblock {name}?'**
  String unblockConfirmPrompt(Object name);

  /// No description provided for @keepBlocked.
  ///
  /// In en, this message translates to:
  /// **'Keep blocked'**
  String get keepBlocked;

  /// No description provided for @unblockAction.
  ///
  /// In en, this message translates to:
  /// **'Unblock'**
  String get unblockAction;

  /// No description provided for @unblockedSuccess.
  ///
  /// In en, this message translates to:
  /// **'User unblocked.'**
  String get unblockedSuccess;

  /// No description provided for @blockedEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your block list is empty.'**
  String get blockedEmpty;

  /// No description provided for @blockedRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get blockedRetry;

  /// No description provided for @safetyDetailsRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter the request details first.'**
  String get safetyDetailsRequired;

  /// No description provided for @safetyInvalidMemberId.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid HAMSAT member ID.'**
  String get safetyInvalidMemberId;

  /// No description provided for @safetyInvalidRoomId.
  ///
  /// In en, this message translates to:
  /// **'Enter the room number, e.g. ROOM-000123.'**
  String get safetyInvalidRoomId;

  /// No description provided for @safetyRoomNotFound.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find this room.'**
  String get safetyRoomNotFound;

  /// No description provided for @safetySubmitted.
  ///
  /// In en, this message translates to:
  /// **'Your request was sent to the HAMSAT team. Thank you for helping us.'**
  String get safetySubmitted;

  /// No description provided for @safetyTitle.
  ///
  /// In en, this message translates to:
  /// **'Help & Safety'**
  String get safetyTitle;

  /// No description provided for @safetyHeading.
  ///
  /// In en, this message translates to:
  /// **'We\'re here to help'**
  String get safetyHeading;

  /// No description provided for @safetyIntro.
  ///
  /// In en, this message translates to:
  /// **'Send a report or feedback. It will be sent to our review system.'**
  String get safetyIntro;

  /// No description provided for @safetyRequestType.
  ///
  /// In en, this message translates to:
  /// **'Request type'**
  String get safetyRequestType;

  /// No description provided for @safetyFeedbackOption.
  ///
  /// In en, this message translates to:
  /// **'Feedback or suggestion'**
  String get safetyFeedbackOption;

  /// No description provided for @safetyMemberReportOption.
  ///
  /// In en, this message translates to:
  /// **'Report a member'**
  String get safetyMemberReportOption;

  /// No description provided for @safetyRoomReportOption.
  ///
  /// In en, this message translates to:
  /// **'Report a room'**
  String get safetyRoomReportOption;

  /// No description provided for @safetyMemberId.
  ///
  /// In en, this message translates to:
  /// **'Member HAMSAT ID'**
  String get safetyMemberId;

  /// No description provided for @safetyRoomNumber.
  ///
  /// In en, this message translates to:
  /// **'Room number'**
  String get safetyRoomNumber;

  /// No description provided for @safetyTechnicalIssue.
  ///
  /// In en, this message translates to:
  /// **'Technical issue'**
  String get safetyTechnicalIssue;

  /// No description provided for @safetySuggestion.
  ///
  /// In en, this message translates to:
  /// **'Improvement suggestion'**
  String get safetySuggestion;

  /// No description provided for @safetyDetailsHint.
  ///
  /// In en, this message translates to:
  /// **'Describe what happened or share your suggestion...'**
  String get safetyDetailsHint;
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
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
