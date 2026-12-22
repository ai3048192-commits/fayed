// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Life for Others';

  @override
  String get appFullName => 'Life for Others | حياة لغيرك';

  @override
  String get tagline => 'Your surplus is someone else\'s lifeline.';

  @override
  String get commonContinue => 'Continue';

  @override
  String get commonNext => 'Next';

  @override
  String get commonBack => 'Back';

  @override
  String get commonSkip => 'Skip';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonConfirm => 'Confirm';

  @override
  String get commonSave => 'Save';

  @override
  String get commonSubmit => 'Submit';

  @override
  String get commonRetry => 'Try again';

  @override
  String get commonClose => 'Close';

  @override
  String get commonSeeAll => 'See all';

  @override
  String get commonOptional => 'Optional';

  @override
  String get commonRequiredField => 'This field is required';

  @override
  String get commonLoading => 'Loading…';

  @override
  String get commonYes => 'Yes';

  @override
  String get commonNo => 'No';

  @override
  String get commonShowPassword => 'Show password';

  @override
  String get commonHidePassword => 'Hide password';

  @override
  String get commonCamera => 'Camera';

  @override
  String get commonGallery => 'Gallery';

  @override
  String get commonDone => 'Done';

  @override
  String get errorGeneric => 'Something went wrong. Please try again.';

  @override
  String get errorNetwork =>
      'Couldn\'t connect. Check your internet and try again.';

  @override
  String get errorPermission => 'You don\'t have permission to do this.';

  @override
  String get errorRateLimited => 'You can send a new request in a few minutes.';

  @override
  String get errorAuthInvalid => 'Incorrect email or password.';

  @override
  String get errorTooManyAttempts =>
      'Too many attempts. Wait a moment and try again.';

  @override
  String get errorEmailInUse =>
      'Couldn\'t create an account with this email. Try signing in or resetting your password.';

  @override
  String get errorOtpInvalid => 'The code is incorrect or has expired.';

  @override
  String get errorPhoneInUse =>
      'This phone number is linked to another account.';

  @override
  String get errorEmailNotConfirmed =>
      'Please confirm your email first. Open the message we sent you, then sign in.';

  @override
  String get offlineTitle => 'No internet connection';

  @override
  String get offlineBody =>
      'Some data may be out of date. We\'ll retry automatically when you\'re back online.';

  @override
  String get configMissingTitle => 'App not configured yet';

  @override
  String get configMissingBody =>
      'Server connection settings are missing for this build. See mobile/README.md.';

  @override
  String get onboarding1Title => 'Your surplus medicine, someone\'s hope';

  @override
  String get onboarding1Body =>
      'Donate medicines you no longer need instead of letting them expire in a drawer.';

  @override
  String get onboarding2Title => 'Reviewed by a licensed pharmacist';

  @override
  String get onboarding2Body =>
      'Every medicine is checked and approved by a licensed pharmacy before it becomes available.';

  @override
  String get onboarding3Title => 'Reaching those who truly need it';

  @override
  String get onboarding3Body =>
      'Requests are reviewed carefully, and pick-up happens only at an approved facility.';

  @override
  String get onboardingStart => 'Get started';

  @override
  String get authLoginTitle => 'Welcome back';

  @override
  String get authLoginSubtitle =>
      'Sign in to follow your donations and requests';

  @override
  String get authEmail => 'Email';

  @override
  String get authPassword => 'Password';

  @override
  String get authLogin => 'Sign in';

  @override
  String get authNoAccount => 'Don\'t have an account?';

  @override
  String get authCreateAccount => 'Create account';

  @override
  String get authHaveAccount => 'Already have an account?';

  @override
  String get authForgotPassword => 'Forgot password?';

  @override
  String get authResetSent =>
      'If this email is registered, you\'ll receive a reset link.';

  @override
  String get authCheckEmail =>
      'Account created. We sent a confirmation email; open it, then sign in.';

  @override
  String get authRegisterTitle => 'Create a new account';

  @override
  String get authRegisterSubtitle => 'A small step towards a big good';

  @override
  String get authFullName => 'Full name';

  @override
  String get authConfirmPassword => 'Confirm password';

  @override
  String get authPasswordHint =>
      'At least 12 characters. A memorable phrase works well.';

  @override
  String get authPasswordTooShort => 'Password must be at least 12 characters.';

  @override
  String get authPasswordCommon =>
      'This password is too common. Choose a stronger one.';

  @override
  String get authPasswordMismatch => 'Passwords don\'t match.';

  @override
  String get authEmailInvalid => 'Enter a valid email address.';

  @override
  String get authAcceptTerms => 'I agree to the Terms and Privacy Policy';

  @override
  String get authMustAcceptTerms =>
      'You must accept the Terms and Privacy Policy.';

  @override
  String get authLogout => 'Sign out';

  @override
  String get authLogoutConfirm => 'Do you want to sign out?';

  @override
  String get roleChooseTitle => 'How would you like to take part?';

  @override
  String get roleChooseSubtitle =>
      'You can switch between donor and beneficiary later.';

  @override
  String get roleDonor => 'Donor';

  @override
  String get roleDonorDesc => 'I have surplus medicines to donate';

  @override
  String get roleBeneficiary => 'Beneficiary';

  @override
  String get roleBeneficiaryDesc => 'I need a medicine I can\'t afford';

  @override
  String get rolePharmacist => 'Pharmacist / Pharmacy';

  @override
  String get rolePharmacistDesc =>
      'Licensed facility that receives and reviews medicines';

  @override
  String get roleDoctor => 'Medical consultant';

  @override
  String get roleDoctorDesc => 'Medical review of referred requests';

  @override
  String get roleCharity => 'Charity';

  @override
  String get roleCharityDesc => 'Helps with verification and distribution';

  @override
  String get roleAdmin => 'Administration';

  @override
  String get roleProfessionalNote =>
      'Professional accounts are activated only after the admin reviews your documents.';

  @override
  String get governorate => 'Governorate';

  @override
  String get governorateChoose => 'Choose governorate';

  @override
  String get otpTitle => 'Verify your phone';

  @override
  String get otpSubtitle =>
      'We verify your number to protect the platform from fake requests.';

  @override
  String get otpPhone => 'Mobile number';

  @override
  String get otpPhoneHint => 'e.g. 01012345678';

  @override
  String get otpPhoneInvalid => 'Enter a valid Egyptian mobile number.';

  @override
  String get otpSend => 'Send code';

  @override
  String get otpCode => 'Verification code';

  @override
  String otpSentTo(String phone) {
    return 'We sent a 6-digit code to $phone';
  }

  @override
  String get otpVerify => 'Verify';

  @override
  String get otpResend => 'Resend code';

  @override
  String otpResendIn(int seconds) {
    return 'Resend in ${seconds}s';
  }

  @override
  String get otpVerified => 'Phone number verified';

  @override
  String get otpRequiredTitle => 'Phone verification required';

  @override
  String get otpRequiredBody =>
      'To submit a request or donation, please verify your phone number first.';

  @override
  String get pendingTitle => 'Your account is under review';

  @override
  String get pendingBody =>
      'Thanks for joining. The admin team will review your professional details and documents, and we\'ll notify you once activated.';

  @override
  String get pendingCompleteProfile => 'Complete professional details';

  @override
  String get pendingStepsTitle => 'Steps to activate your account';

  @override
  String get pendingStepAccount => 'Create your account and pick its type';

  @override
  String get pendingStepAccountDesc =>
      'Email, name, governorate and account type';

  @override
  String get pendingStepProfile => 'Professional details and license';

  @override
  String get pendingStepProfileDesc =>
      'Specialty, syndicate number, workplace and a photo of your card or license';

  @override
  String get pendingStepFacility => 'Register the pharmacy / charity';

  @override
  String get pendingStepFacilityDesc =>
      'Name, governorate, address, phone and facility license number';

  @override
  String get pendingStepReview => 'Admin review and activation';

  @override
  String get pendingStepReviewDesc =>
      'The admin checks your documents and activates the account; you get a notification';

  @override
  String get pendingStepDone => 'Done';

  @override
  String get pendingStepStart => 'Start';

  @override
  String get pendingStepEdit => 'Edit';

  @override
  String get pendingStepWaiting => 'In review';

  @override
  String get suspendedTitle => 'Account suspended';

  @override
  String get suspendedBody =>
      'This account has been suspended. Contact support for more information.';

  @override
  String get navHome => 'Home';

  @override
  String get navSearch => 'Search';

  @override
  String get navMyRequests => 'Requests';

  @override
  String get navNotifications => 'Alerts';

  @override
  String get navAccount => 'Account';

  @override
  String get navDonate => 'Donate';

  @override
  String get navMyDonations => 'Donations';

  @override
  String get navDashboard => 'Dashboard';

  @override
  String get navTasks => 'Tasks';

  @override
  String get navHistory => 'History';

  @override
  String get navAdmin => 'Admin';

  @override
  String homeGreeting(String name) {
    return 'Hello, $name';
  }

  @override
  String get homeMessageBeneficiary =>
      'We\'re here to help you reach your medicine safely.';

  @override
  String get homeMessageDonor => 'Your next donation may help someone heal.';

  @override
  String get homeSearchHint => 'Search by medicine name or active ingredient';

  @override
  String get homeNeedMedicine => 'I need medicine';

  @override
  String get homeNeedMedicineSub => 'Submit a request for review';

  @override
  String get homeHaveSurplus => 'I have surplus medicine';

  @override
  String get homeHaveSurplusSub => 'Donate via an approved facility';

  @override
  String get homeServices => 'All services';

  @override
  String get homeLocationUnset => 'Choose your governorate';

  @override
  String get homeBanner1Title => 'Your spare medicine';

  @override
  String get homeBanner1Accent => 'can save a life';

  @override
  String get homeBanner1Sub =>
      'Donate sealed medicines through an approved pharmacy';

  @override
  String get homeBanner1Cta => 'Donate now';

  @override
  String get homeBanner2Title => 'Need a medicine?';

  @override
  String get homeBanner2Accent => 'Request it free';

  @override
  String get homeBanner2Sub =>
      'Submit a request and a licensed pharmacist reviews it';

  @override
  String get homeBanner2Cta => 'Request';

  @override
  String get homeBanner3Title => 'Nearest pharmacy';

  @override
  String get homeBanner3Accent => 'near you';

  @override
  String get homeBanner3Sub =>
      'Find drop-off and pick-up points in your governorate';

  @override
  String get homeBanner3Cta => 'Open map';

  @override
  String get homePerkFree => 'Totally free';

  @override
  String get homePerkVerified => 'Pharmacist review';

  @override
  String get homePerkSafe => 'Safe & trusted';

  @override
  String get homeAvailable => 'Approved & available';

  @override
  String get homeFacilities => 'Participating facilities';

  @override
  String get homeLatestUpdates => 'Latest updates';

  @override
  String get homeHowItWorks => 'How does Life for Others work?';

  @override
  String get how1 =>
      'Register your donation and hand it to an approved pharmacy';

  @override
  String get how2 => 'A pharmacist checks expiry, packaging and storage';

  @override
  String get how3 => 'Only approved medicines are shown to beneficiaries';

  @override
  String get how4 =>
      'Requests are reviewed and collected from the approved facility';

  @override
  String get homeImpact => 'Platform impact';

  @override
  String get homeImpactAvailable => 'available medicines';

  @override
  String get homeImpactFacilities => 'approved facilities';

  @override
  String get homeNoUpdates => 'No updates yet';

  @override
  String get searchTitle => 'Find a medicine';

  @override
  String get searchHint => 'Medicine name or active ingredient';

  @override
  String get searchAllGovernorates => 'All governorates';

  @override
  String get searchNoResults => 'No matching results';

  @override
  String get searchNoResultsBody =>
      'No approved medicine matches right now. Submit a request and we\'ll notify you when it\'s available.';

  @override
  String get searchRequestInstead => 'Request this medicine';

  @override
  String get searchEmptyCatalog => 'No approved medicines available yet';

  @override
  String get searchEmptyCatalogBody =>
      'Medicines appear here only after a licensed pharmacy checks and approves them.';

  @override
  String get medicineDetails => 'Medicine details';

  @override
  String get medicineName => 'Medicine name';

  @override
  String get medicineNameHint => 'e.g. Concor 5mg';

  @override
  String get activeIngredient => 'Active ingredient';

  @override
  String get strength => 'Strength';

  @override
  String get strengthHint => 'e.g. 500 mg';

  @override
  String get dosageForm => 'Dosage form';

  @override
  String get quantity => 'Quantity (packs)';

  @override
  String get category => 'Category';

  @override
  String get expiry => 'Expiry date';

  @override
  String get expiryMonth => 'Month';

  @override
  String get expiryYear => 'Year';

  @override
  String get expiryTooSoon =>
      'Expiry must be at least two months after the current month.';

  @override
  String get availableAt => 'Available at';

  @override
  String get approvedByFacility =>
      'Checked and approved by a licensed facility';

  @override
  String get medicalDisclaimer =>
      'Don\'t use any medicine without consulting a doctor. Dispensing happens only through a pharmacist at an approved facility.';

  @override
  String get requestThisMedicine => 'Request this medicine';

  @override
  String get reportProblem => 'Report a problem';

  @override
  String get formTablets => 'Tablets';

  @override
  String get formCapsules => 'Capsules';

  @override
  String get formSyrup => 'Syrup';

  @override
  String get formInjection => 'Injection';

  @override
  String get formCream => 'Cream / ointment';

  @override
  String get formDrops => 'Drops';

  @override
  String get formInhaler => 'Inhaler';

  @override
  String get formOther => 'Other';

  @override
  String get donateTitle => 'New donation';

  @override
  String get donateStepMedicine => 'Medicine';

  @override
  String get donateStepPhotos => 'Photos';

  @override
  String get donateStepDropoff => 'Drop-off';

  @override
  String get donateStepReview => 'Review';

  @override
  String get donateRulesTitle => 'Before you donate';

  @override
  String get donateRule1 => 'Original, sealed pack with intact strips';

  @override
  String get donateRule2 => 'At least two months until expiry';

  @override
  String get donateRule3 =>
      'No opened liquids or medicines needing constant refrigeration';

  @override
  String get donateRule4 => 'Donations are free — no payment of any kind';

  @override
  String get donateRulesAccept =>
      'I confirm the medicine meets these conditions';

  @override
  String get storageNote => 'Storage notes';

  @override
  String get storageNoteHint =>
      'e.g. Kept at room temperature away from sunlight';

  @override
  String get photosHint =>
      'Add 1 to 4 clear photos of the pack and expiry date';

  @override
  String get photosAdd => 'Add photo';

  @override
  String get photosRequired => 'Add at least one photo';

  @override
  String get photoTooLarge => 'Image is larger than 5 MB';

  @override
  String get dropoffHint =>
      'Choose the approved pharmacy or facility you\'ll hand the medicine to. No person-to-person handover.';

  @override
  String get dropoffNone => 'No approved facilities in this governorate yet';

  @override
  String get donateSubmit => 'Submit donation for review';

  @override
  String get donateSuccessTitle => 'Donation submitted';

  @override
  String get donateSuccessBody =>
      'The pharmacy will review your details. Hand the medicine to the chosen facility when asked.';

  @override
  String get myDonations => 'My donations';

  @override
  String get myDonationsEmpty => 'No donations yet';

  @override
  String get myDonationsEmptyBody =>
      'Start your first donation and follow it step by step.';

  @override
  String get donationDetails => 'Donation details';

  @override
  String get withdrawDonation => 'Withdraw donation';

  @override
  String get withdrawConfirm => 'Withdraw this donation?';

  @override
  String get requestTitle => 'Request a medicine';

  @override
  String get requestStepMedicine => 'Medicine';

  @override
  String get requestStepPrescription => 'Prescription';

  @override
  String get requestStepContact => 'Contact';

  @override
  String get requestStepFacility => 'Pick-up facility';

  @override
  String get requestForSomeoneElse => 'I\'m requesting for someone else';

  @override
  String get patientName => 'Patient name';

  @override
  String get relation => 'Relationship';

  @override
  String get notes => 'Notes';

  @override
  String get notesHint => 'Anything that helps reviewers';

  @override
  String get requiresPrescription => 'This medicine requires a prescription';

  @override
  String get prescriptionHint =>
      'Upload a clear photo of the prescription (up to 3 files). Only the specialists assigned to your request can see it.';

  @override
  String get prescriptionAdd => 'Upload prescription';

  @override
  String get prescriptionRequired =>
      'A prescription is required for this medicine';

  @override
  String get contactName => 'Full name';

  @override
  String get contactAddress => 'Address (area)';

  @override
  String get contactPrivacy =>
      'Your contact details are hidden from the doctor and shown only to the pharmacist handling your request.';

  @override
  String get facilityChoose => 'Choose a pick-up facility';

  @override
  String get requestSubmit => 'Submit request';

  @override
  String get requestSuccessTitle => 'Request submitted';

  @override
  String get requestSuccessBody =>
      'A specialist will review your request. Follow its status in \"Requests\".';

  @override
  String get myRequests => 'My requests';

  @override
  String get myRequestsEmpty => 'No requests yet';

  @override
  String get myRequestsEmptyBody =>
      'When you submit a request, you\'ll follow it here.';

  @override
  String get requestDetails => 'Request details';

  @override
  String get requestTimeline => 'Updates';

  @override
  String get approvedPickupBody =>
      'Your request is approved. The medicine is dispensed only by the pharmacist at the selected approved facility, on presenting ID.';

  @override
  String get cancelRequest => 'Cancel request';

  @override
  String get cancelRequestConfirm => 'Cancel this request?';

  @override
  String get infoRequested => 'More information requested';

  @override
  String get infoResponse => 'Your reply';

  @override
  String get sendResponse => 'Send reply';

  @override
  String get rejectionReason => 'Reason for rejection';

  @override
  String get appeal => 'Appeal';

  @override
  String get appealReason => 'Reason for appeal';

  @override
  String get appealHint =>
      'Explain why the decision should be reviewed (at least 10 characters)';

  @override
  String get appealSent => 'Appeal sent. The admin team will review it.';

  @override
  String get appealUsed => 'The appeal for this request has been used';

  @override
  String get statusSubmitted => 'Submitted';

  @override
  String get statusUnderReview => 'Under review';

  @override
  String get statusNeedsInfo => 'Info needed';

  @override
  String get statusMedicalReview => 'Medical review';

  @override
  String get statusPharmacyReview => 'Pharmacy review';

  @override
  String get statusApproved => 'Approved';

  @override
  String get statusRejected => 'Rejected';

  @override
  String get statusAppealed => 'Appeal under review';

  @override
  String get statusFulfilled => 'Dispensed';

  @override
  String get statusCancelled => 'Cancelled';

  @override
  String get statusAccepted => 'Accepted';

  @override
  String get statusReceived => 'Received at pharmacy';

  @override
  String get statusAvailable => 'Available';

  @override
  String get statusDispensed => 'Dispensed';

  @override
  String get statusWithdrawn => 'Withdrawn';

  @override
  String get statusWithdrawnByFacility => 'Unlisted';

  @override
  String get statusPending => 'Pending';

  @override
  String get statusActive => 'Active';

  @override
  String get statusSuspended => 'Suspended';

  @override
  String get staffDashboard => 'Dashboard';

  @override
  String get staffQueueNew => 'New';

  @override
  String get staffQueueInReview => 'In review';

  @override
  String get staffQueueNeedsInfo => 'Info needed';

  @override
  String get staffQueueDone => 'Completed';

  @override
  String get staffTotalAssigned => 'Total assigned to you';

  @override
  String get staffRequests => 'Medicine requests';

  @override
  String get staffDonations => 'Incoming donations';

  @override
  String get staffNoTasks => 'No tasks right now';

  @override
  String get staffNoTasksBody =>
      'Requests and donations assigned to you will appear here.';

  @override
  String get staffHistoryEmpty => 'No history yet';

  @override
  String get reviewRequest => 'Review request';

  @override
  String get reviewDonation => 'Review donation';

  @override
  String get reviewDocuments => 'Medical documents';

  @override
  String get reviewNoDocuments => 'No documents attached';

  @override
  String get reviewDocumentLoadFailed => 'Couldn\'t display document';

  @override
  String get reviewInternalNotes => 'Internal professional notes';

  @override
  String get reviewAddNote => 'Add note';

  @override
  String get reviewNoteHint =>
      'Visible to reviewers only, never to the beneficiary';

  @override
  String get reviewRiskFlags => 'Signals needing attention';

  @override
  String get riskDuplicatePrescription =>
      'The same prescription image was used in another request';

  @override
  String get riskManyRequests => 'Many recent requests from the same account';

  @override
  String get riskNoPrescription =>
      'Prescription-only medicine without attachments';

  @override
  String get riskNone =>
      'No automatic risk signals. The final decision rests with the reviewer.';

  @override
  String get riskAutoNote =>
      'Signals are advisory only. No request is ever approved automatically.';

  @override
  String get actionStartReview => 'Start review';

  @override
  String get actionApprove => 'Approve';

  @override
  String get actionApproveMedical => 'Approve medical review';

  @override
  String get actionReject => 'Reject';

  @override
  String get actionRequestInfo => 'Request more information';

  @override
  String get actionSendToDoctor => 'Refer for medical review';

  @override
  String get actionSendToPharmacy => 'Send to pharmacy review';

  @override
  String get actionFulfil => 'Record dispensing';

  @override
  String get actionAccept => 'Accept donation';

  @override
  String get actionMarkReceived => 'Confirm receipt';

  @override
  String get actionMakeAvailable => 'Make available';

  @override
  String get actionUnlist => 'Unlist';

  @override
  String get actionReasonHint =>
      'State the reason clearly (at least 5 characters)';

  @override
  String get actionInfoHint => 'What do you need from the beneficiary?';

  @override
  String get actionDone => 'Status updated';

  @override
  String get dispensingDisabled =>
      'Actual dispensing is not yet enabled on the platform pending legal and medical approval.';

  @override
  String get doctorScopeNote =>
      'Medical review does not include diagnosis or prescribing, and does not authorise dispensing.';

  @override
  String get checksTitle => 'Pharmacist checks';

  @override
  String get checkExpiry => 'Expiry verified with sufficient time left';

  @override
  String get checkPackaging => 'Original, intact packaging';

  @override
  String get checkStorage => 'Appropriate storage conditions';

  @override
  String get checkNotRestricted => 'Not a restricted or controlled medicine';

  @override
  String get batchNumber => 'Batch number';

  @override
  String get checksRequired => 'All checks must be confirmed before accepting';

  @override
  String get adminTitle => 'Administration';

  @override
  String get adminMobileNote =>
      'This is a lightweight view for quick follow-up. The full admin dashboard is on the web.';

  @override
  String get adminPendingAccounts => 'Accounts awaiting approval';

  @override
  String get adminPendingFacilities => 'Facilities awaiting approval';

  @override
  String get adminNoPending => 'No accounts awaiting approval';

  @override
  String get adminAwaitingDoctor => 'Requests awaiting a doctor';

  @override
  String get adminAppeals => 'Appeals';

  @override
  String get adminActivate => 'Activate';

  @override
  String get adminRejectAccount => 'Reject';

  @override
  String get adminSuspend => 'Suspend';

  @override
  String get adminAssignDoctor => 'Assign to doctor';

  @override
  String get adminChooseDoctor => 'Choose a doctor';

  @override
  String get adminFacility => 'Facility';

  @override
  String get adminStatUsers => 'Users';

  @override
  String get adminStatOpenRequests => 'Open requests';

  @override
  String get adminStatDonations => 'Donations';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get notificationsEmpty => 'No notifications';

  @override
  String get notificationsEmptyBody =>
      'We\'ll let you know here about any update to your requests and donations.';

  @override
  String get notificationsMarkAllRead => 'Mark all as read';

  @override
  String get profileTitle => 'My account';

  @override
  String get profileEdit => 'Edit details';

  @override
  String get profilePhone => 'Phone';

  @override
  String get profilePhoneNotVerified => 'Not verified';

  @override
  String get profileVerifyPhone => 'Verify phone';

  @override
  String profileSwitchRole(String role) {
    return 'Switch to $role';
  }

  @override
  String get profileProfessional => 'Professional details';

  @override
  String get profileDeleteAccount => 'Request account & data deletion';

  @override
  String get profileDeleteConfirm =>
      'A request to delete your account and data will be sent to the admin team and carried out within 30 days under our data retention policy. Are you sure?';

  @override
  String get profileDeleteRequested => 'Account deletion request received';

  @override
  String get profileSaved => 'Details saved';

  @override
  String get professionalTitle => 'Professional details';

  @override
  String get professionalSpecialty => 'Specialty';

  @override
  String get professionalLicense => 'License / syndicate number';

  @override
  String get professionalWorkplace => 'Workplace';

  @override
  String get professionalYears => 'Years of experience';

  @override
  String get professionalBio => 'Short bio';

  @override
  String get professionalLinks => 'Professional links';

  @override
  String get professionalLicenseFiles => 'License documents';

  @override
  String get professionalLicenseFilesHint =>
      'Photo or PDF of your syndicate card or license. Visible to admins only.';

  @override
  String get professionalVerified => 'Verified';

  @override
  String get professionalNotVerified => 'Awaiting verification';

  @override
  String get professionalLockedNote =>
      'License details can\'t be edited after verification. Contact the admin team for corrections.';

  @override
  String get facilityRegisterTitle => 'Register facility';

  @override
  String get facilityName => 'Pharmacy / facility name';

  @override
  String get facilityAddress => 'Address';

  @override
  String get facilityPhone => 'Facility phone';

  @override
  String get facilityLicense => 'Facility license number';

  @override
  String get facilityTypePharmacy => 'Pharmacy';

  @override
  String get facilityTypeCharity => 'Charity';

  @override
  String get facilitySubmitted => 'Facility details sent for review';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsTheme => 'Appearance';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get settingsNotifications => 'Notification preferences';

  @override
  String get notifRequestUpdates => 'Request updates';

  @override
  String get notifDonationUpdates => 'Donation updates';

  @override
  String get notifAvailability => 'Requested medicine available';

  @override
  String get notifAdmin => 'Important admin notices';

  @override
  String get supportTitle => 'Help & support';

  @override
  String get supportFaq1Q =>
      'Can I hand a medicine directly to someone in need?';

  @override
  String get supportFaq1A =>
      'No. For patient safety, handover and dispensing happen only through a licensed pharmacy or facility after checks.';

  @override
  String get supportFaq2Q => 'Why was my donation rejected?';

  @override
  String get supportFaq2A =>
      'A medicine is rejected if expiry is too close, packaging isn\'t intact or storage is unsuitable. You\'ll find the reason in the donation details.';

  @override
  String get supportFaq3Q => 'Who can see my prescription?';

  @override
  String get supportFaq3A =>
      'Only the specialists assigned to your request (the pharmacist and/or reviewing doctor) and admins when needed.';

  @override
  String get supportFaq4Q => 'Is the service free?';

  @override
  String get supportFaq4A =>
      'Yes. Life for Others is a charitable initiative and no payment of any kind is allowed.';

  @override
  String get supportReport => 'Report a problem';

  @override
  String get reportTitle => 'Report a problem';

  @override
  String get reportType => 'Report type';

  @override
  String get reportTypeMedicine => 'Suspicious medicine';

  @override
  String get reportTypeFacility => 'Facility';

  @override
  String get reportTypeRequest => 'Request or operation';

  @override
  String get reportTypeApp => 'App problem';

  @override
  String get reportReason => 'Subject';

  @override
  String get reportDetails => 'Details';

  @override
  String get reportSent => 'Report sent. Thank you for helping.';

  @override
  String get aboutTitle => 'About Life for Others';

  @override
  String get aboutBody =>
      'Life for Others is a community initiative to reduce medicine waste and deliver safe surplus medicines to those who need them, through licensed pharmacies and facilities, with specialist review.';

  @override
  String get aboutNotPharmacy =>
      'Life for Others is not an online pharmacy, does not sell medicines, and does not allow person-to-person exchange.';

  @override
  String aboutVersion(String version) {
    return 'Version $version';
  }

  @override
  String get legalTerms => 'Terms & Conditions';

  @override
  String get legalPrivacy => 'Privacy Policy';

  @override
  String get legalMedical => 'Medical disclaimer';

  @override
  String get legalDraftNote =>
      'Initial draft — requires legal review before launch.';

  @override
  String get legalTermsBody =>
      '1. Life for Others is a charitable coordination platform and does not sell medicines.\n2. Offering or requesting any payment is prohibited.\n3. Medicines are received, checked and dispensed only through licensed facilities.\n4. The platform and approved facilities may reject any medicine or request that doesn\'t meet the rules.\n5. Providing false information or documents is prohibited and may lead to suspension.\n6. Users may appeal a rejected request once.';

  @override
  String get legalPrivacyBody =>
      'We collect the minimum data needed to run the service: name, verified phone number, governorate, medicine details, and prescriptions when needed.\n\nPrescriptions and medical documents are stored privately and are accessible only to the specialists assigned to your request and admins when needed. The reviewing doctor cannot see your contact details.\n\nEvery sensitive action is recorded in an audit log.\n\nYou can request deletion of your account and data from \"My account\"; it\'s carried out within 30 days, keeping only records required by law.';

  @override
  String get legalMedicalBody =>
      'Information in this app is not medical advice. Don\'t use any medicine without consulting a doctor. Medical review in Life for Others is limited to checking a request\'s suitability and does not include diagnosis or prescribing.';

  @override
  String get adminAdd => 'Add';

  @override
  String get adminAll => 'All';

  @override
  String get adminAnswerAr => 'Answer (Arabic)';

  @override
  String get adminAnswerEn => 'Answer (English)';

  @override
  String get adminBanApprove => 'Confirm ban';

  @override
  String get adminBanReject => 'Reject';

  @override
  String adminBanRequestedBy(String name) {
    return 'Requested by: $name';
  }

  @override
  String get adminBanRequests => 'Ban requests';

  @override
  String get adminBanUser => 'Ban';

  @override
  String get adminBannedEmails => 'Banned emails';

  @override
  String get adminBansHint =>
      'Requests from doctors and pharmacists, banned emails, ban a user';

  @override
  String get adminBansTitle => 'Bans';

  @override
  String get adminBodyAr => 'Body (Arabic)';

  @override
  String get adminBodyEn => 'Body (English)';

  @override
  String get adminContactHint => 'Phone, WhatsApp, email and address';

  @override
  String get adminCoordsHint =>
      'Copy the coordinates from Google Maps (long-press the place).';

  @override
  String get adminDelete => 'Delete';

  @override
  String get adminEdit => 'Edit';

  @override
  String get adminEditPage => 'Edit page';

  @override
  String get adminFeedbackHint => 'Read and answer complaints and suggestions';

  @override
  String get adminHasCoords => 'On map';

  @override
  String get adminHelpHint => 'Add, edit, reorder and hide';

  @override
  String get adminHidden => 'Hidden';

  @override
  String get adminLatitude => 'Latitude';

  @override
  String get adminLocationsHint =>
      'Coordinates and opening hours of facilities';

  @override
  String get adminLongitude => 'Longitude';

  @override
  String get adminManageHint =>
      'Content, complaints, bans, locations, contact details';

  @override
  String get adminManageTitle => 'Manage the app';

  @override
  String get adminNoBanned => 'No banned emails';

  @override
  String get adminNoCoords => 'No coordinates';

  @override
  String get adminOpenReference => 'Open request/donation';

  @override
  String get adminPagesHint =>
      'About us, about the app, privacy, security, terms';

  @override
  String get adminPagesTitle => 'Content pages';

  @override
  String get adminPublished => 'Published (visible to users)';

  @override
  String get adminQuestionAr => 'Question (Arabic)';

  @override
  String get adminQuestionEn => 'Question (English)';

  @override
  String get adminReviewHint => 'Pending accounts, facilities and requests';

  @override
  String get adminSearchUsers => 'Search by name or email';

  @override
  String get adminSortOrder => 'Order';

  @override
  String get adminStatBanRequests => 'Ban requests';

  @override
  String get adminStatBanned => 'Banned';

  @override
  String get adminStatFeedback => 'Open messages';

  @override
  String get adminStatusActive => 'Active';

  @override
  String get adminStatusPending => 'Pending';

  @override
  String get adminStatusRejected => 'Rejected';

  @override
  String get adminStatusSuspended => 'Suspended';

  @override
  String get adminTitleAr => 'Title (Arabic)';

  @override
  String get adminTitleEn => 'Title (English)';

  @override
  String get adminUnban => 'Lift ban';

  @override
  String get adminUsers => 'Users';

  @override
  String get authEmailBanned =>
      'This email is banned from registering on Life for Others.';

  @override
  String get banRequestHint => 'Explain why (e.g. forged prescription)';

  @override
  String get banRequestSend => 'Send to admin';

  @override
  String get banRequestSent => 'Ban request sent to the admin';

  @override
  String get banRequestTitle => 'Request a user ban';

  @override
  String get feedbackAdminReply => 'Admin reply';

  @override
  String get feedbackComplaint => 'Complaint';

  @override
  String get feedbackLoginBody =>
      'Sign in to send a complaint or suggestion and follow the reply. You can also reach us from \"Contact us\".';

  @override
  String get feedbackLoginTitle => 'Sign in first';

  @override
  String get feedbackMessage => 'Message';

  @override
  String get feedbackMessageHint =>
      'Write the details (at least 10 characters)';

  @override
  String get feedbackMine => 'My messages';

  @override
  String get feedbackNone => 'No messages';

  @override
  String get feedbackSent => 'Sent. We will reply soon.';

  @override
  String get feedbackStatusClosed => 'Resolved';

  @override
  String get feedbackStatusInProgress => 'In progress';

  @override
  String get feedbackStatusOpen => 'New';

  @override
  String get feedbackSuggestion => 'Suggestion';

  @override
  String get feedbackTitle => 'Complaints & suggestions';

  @override
  String get infoAboutUs => 'About us';

  @override
  String get infoAddress => 'Address';

  @override
  String get infoAllGovernorates => 'All governorates';

  @override
  String get infoCall => 'Call';

  @override
  String get infoCharity => 'Charity';

  @override
  String get infoContact => 'Contact us';

  @override
  String get infoContactEmpty =>
      'Contact details are not added yet. You can send a message from \"Complaints & suggestions\".';

  @override
  String get infoContactIntro =>
      'We are happy to hear from you about any question or problem.';

  @override
  String get infoFaq => 'FAQ';

  @override
  String get infoGuide => 'App guide';

  @override
  String get infoGuideIntro => 'Simple steps to use Life for Others.';

  @override
  String get infoHubTitle => 'About Life for Others & help';

  @override
  String get infoLocations => 'Locations';

  @override
  String get infoNoLocations => 'No locations';

  @override
  String get infoNoLocationsBody =>
      'No approved pharmacies or charities in this governorate yet.';

  @override
  String get infoNothingYet => 'Nothing here yet';

  @override
  String get infoOpenMap => 'Map';

  @override
  String get infoPharmacy => 'Pharmacy';

  @override
  String get infoPrivacySecurity => 'Privacy & security';

  @override
  String get infoSecurity => 'Security';

  @override
  String get infoSecurityBody =>
      'Your data is encrypted in transit, every user sees only their own data, and medical files are stored privately.';

  @override
  String get infoStillNeedHelp => 'Didn\'t find your answer? Contact us';

  @override
  String infoUpdatedAt(String date) {
    return 'Last updated: $date';
  }

  @override
  String get infoWebsite => 'Website';

  @override
  String get infoWhatsapp => 'WhatsApp';

  @override
  String get infoWorkingHours => 'Opening hours';

  @override
  String get profileChoosePhoto => 'Choose photo';

  @override
  String get profilePhotoSaved => 'Photo saved';

  @override
  String get profileRemovePhoto => 'Remove photo';

  @override
  String get profileTakePhoto => 'Take photo';

  @override
  String get settingsNotificationSound => 'Notification sound';

  @override
  String get settingsNotificationSoundHint =>
      'Play a sound when a new notification arrives';

  @override
  String get infoCannotOpen => 'Couldn\'t open the link on this device';

  @override
  String get engagementSection => 'Giving & impact';

  @override
  String get commonEdit => 'Edit';

  @override
  String get settingsTextSize => 'Text size';

  @override
  String get textSizeNormal => 'Normal';

  @override
  String get textSizeLarge => 'Large';

  @override
  String get textSizeLargest => 'Extra large';

  @override
  String get textSizeHint =>
      'Makes text bigger across the app for easier reading.';

  @override
  String get maintenanceTitle => 'Under maintenance';

  @override
  String get maintenanceBody =>
      'We are improving the app and will be back soon. Thank you for your patience.';

  @override
  String get updateRequiredTitle => 'Update required';

  @override
  String get updateRequiredBody =>
      'This version is no longer supported. Please update to continue.';

  @override
  String get updateNow => 'Update now';

  @override
  String get updateAvailable => 'A new version is available. Tap to update.';

  @override
  String get featurePausedTitle => 'Temporarily paused';

  @override
  String get featurePausedDonations =>
      'New donations are paused for now. Please try again later.';

  @override
  String get featurePausedRequests =>
      'New medicine requests are paused for now. Please try again later.';

  @override
  String get featurePausedRegistration => 'New sign-ups are paused for now.';

  @override
  String get impactTitle => 'Your impact';

  @override
  String impactHeroPatients(int count) {
    return 'Your donations reached $count patients 💚';
  }

  @override
  String impactHeroBoxes(int count) {
    return '$count boxes of yours were accepted 💚';
  }

  @override
  String get impactHeroEmpty =>
      'Your first donated box can change someone’s day';

  @override
  String get impactHeroSub =>
      'Every sound box reaches a patient instead of being thrown away.';

  @override
  String get impactBoxes => 'Boxes accepted';

  @override
  String get impactPatients => 'Patients helped';

  @override
  String get impactValue => 'Approx. value saved';

  @override
  String impactValueEgp(String amount) {
    return 'EGP $amount';
  }

  @override
  String impactValueNote(String amount) {
    return 'Estimate based on an average of EGP $amount per box.';
  }

  @override
  String get impactDonations => 'Donations made';

  @override
  String get impactBadges => 'Your badges';

  @override
  String get impactDonateAgain => 'Donate again';

  @override
  String get badgeFirstBox => 'First step';

  @override
  String get badgeFirstBoxBody => 'Your first accepted box.';

  @override
  String get badgeFiveBoxes => 'Regular donor';

  @override
  String get badgeTwentyBoxes => 'Helping hand';

  @override
  String get badgeFiftyBoxes => 'Donation hero';

  @override
  String badgeBoxesBody(int count) {
    return '$count accepted boxes.';
  }

  @override
  String get badgeFirstPatient => 'Reached a patient';

  @override
  String get badgeFirstPatientBody =>
      'The first patient received a medicine you donated.';

  @override
  String get badgeTenPatients => 'Support for ten';

  @override
  String badgePatientsBody(int count) {
    return '$count patients received your medicines.';
  }

  @override
  String get badgeCampaigner => 'Campaign supporter';

  @override
  String get badgeCampaignerBody => 'You donated as part of a campaign.';

  @override
  String get badgeAmbassador => 'Life for Others ambassador';

  @override
  String badgeAmbassadorBody(int count) {
    return '$count friends joined with your invite.';
  }

  @override
  String get inviteTitle => 'Invite friends';

  @override
  String get inviteHeadline => 'Good grows when shared';

  @override
  String get inviteBody =>
      'Send the app to friends and family. Everyone who joins can donate a box that reaches a patient.';

  @override
  String get inviteYourCode => 'Your invite code';

  @override
  String get inviteCopy => 'Copy message';

  @override
  String get inviteCopied => 'Copied';

  @override
  String get inviteShare => 'Share the app';

  @override
  String inviteDefaultMessage(String app) {
    return 'Have extra medicines at home? Donate them on $app so they reach a patient in need, or request a medicine you need.';
  }

  @override
  String inviteCodeLine(String code) {
    return 'Invite code: $code';
  }

  @override
  String inviteCount(int count) {
    return '$count friends joined with your invite. Thank you!';
  }

  @override
  String get inviteHaveCode => 'Got an invite code?';

  @override
  String get inviteEnterCode => 'Enter the code (8 characters)';

  @override
  String get inviteRedeem => 'Apply code';

  @override
  String get inviteRedeemed => 'Done! Your friend will know you joined.';

  @override
  String get inviteCodeInvalid => 'The code must be 8 letters/digits.';

  @override
  String get waitlistTitle => 'Medicine waitlist';

  @override
  String get waitlistAdd => 'Add medicine';

  @override
  String get waitlistEmpty => 'Not waiting for any medicine';

  @override
  String get waitlistEmptyBody =>
      'If a medicine you need is not available, add it here and get notified as soon as someone donates it.';

  @override
  String get waitlistExplain =>
      'You get a notification right away when the medicine becomes available in your governorate.';

  @override
  String get waitlistJoinTitle => 'Notify me when available';

  @override
  String get waitlistJoinBody =>
      'Type the medicine or active ingredient name and choose a governorate.';

  @override
  String get waitlistNotifyMe => 'Notify me';

  @override
  String waitlistNotifyMeFor(String name) {
    return 'Notify me when “$name” is available';
  }

  @override
  String get waitlistAddedTitle => 'Done, we will let you know';

  @override
  String get waitlistAddedBody =>
      'As soon as someone donates this medicine and a pharmacy approves it, you will be notified.';

  @override
  String get waitlistRemove => 'Remove';

  @override
  String get waitlistRemoveConfirm =>
      'Remove this medicine from your waitlist?';

  @override
  String waitlistLastAlert(String date) {
    return 'Last alert: $date';
  }

  @override
  String get remindersTitle => 'Expiry reminders';

  @override
  String get remindersAdd => 'Add a medicine';

  @override
  String get remindersEdit => 'Edit reminder';

  @override
  String get remindersEmpty => 'No medicines yet';

  @override
  String get remindersEmptyBody =>
      'Add the extra medicines you keep at home and we will remind you before they get close to expiry, so you can donate them in time.';

  @override
  String get remindersExplain =>
      'Pharmacies accept medicines with two months or more left, so we remind you before that.';

  @override
  String get remindersDonateNow => 'Donate now';

  @override
  String get remindersDonateBtn => 'Donate it';

  @override
  String remindersMonthsLeft(int count) {
    return '$count months left';
  }

  @override
  String get remindersExpired => 'Expired';

  @override
  String get remindersTooLate => 'Too close to expiry';

  @override
  String get remindersRemindBefore => 'Remind me before';

  @override
  String remindersMonths(int count) {
    return '$count months';
  }

  @override
  String get remindersSheetHint =>
      'You will be notified this long before the expiry date.';

  @override
  String get remindersDelete => 'Delete';

  @override
  String get remindersDeleteConfirm => 'Delete this reminder?';

  @override
  String get donationGuideTitle => 'Can this medicine be donated?';

  @override
  String get donationGuideTeaser =>
      'Check the pictures first so your donation is not refused.';

  @override
  String get guideIntro =>
      'The pharmacist checks every box before accepting it. If your medicine meets these points, it will most likely be accepted.';

  @override
  String get guideAcceptTitle => 'Accepted ✓';

  @override
  String get guideRefuseTitle => 'Not accepted ✗';

  @override
  String get guideSealedTitle => 'Sealed, intact box';

  @override
  String get guideSealedBody =>
      'The box or strip is sealed as bought, with no damage or moisture.';

  @override
  String get guideExpiryTitle => 'Two months or more left';

  @override
  String get guideExpiryBody =>
      'The expiry date is printed clearly and is two months or more away.';

  @override
  String get guideLeafletTitle => 'Clear name and leaflet';

  @override
  String get guideLeafletBody =>
      'Name, strength and batch number are readable; the leaflet is inside if available.';

  @override
  String get guideStorageTitle => 'Stored properly';

  @override
  String get guideStorageBody => 'Kept in a dry place away from sun and heat.';

  @override
  String get guideFridgeTitle => 'Refrigerated medicines';

  @override
  String get guideFridgeBody =>
      'Insulin, injections and anything that must be refrigerated are not accepted.';

  @override
  String get guideShortExpiryTitle => 'Close to expiry';

  @override
  String get guideShortExpiryBody =>
      'With less than two months left, it cannot reach a patient in time.';

  @override
  String get guideOpenedTitle => 'Opened box or bottle';

  @override
  String get guideOpenedBody =>
      'Any bottle, tube or drops that were opened before are not accepted.';

  @override
  String get guideCutTitle => 'Cut strips';

  @override
  String get guideCutBody =>
      'Cut strips without a printed name or expiry date are not accepted.';

  @override
  String get guideControlledTitle => 'Controlled medicines';

  @override
  String get guideControlledBody =>
      'Scheduled and controlled medicines are not accepted.';

  @override
  String get guideFinalNote =>
      'The pharmacist makes the final decision after checking, to keep patients safe.';

  @override
  String get guideReadyToDonate => 'My medicine fits — donate';

  @override
  String get handoverReceiptTitle => 'Pickup receipt';

  @override
  String get handoverReceiptBody =>
      'Show this code to the pharmacist at pickup. Once scanned, the request is closed and your pickup is recorded.';

  @override
  String get handoverManualCode => 'Pickup code';

  @override
  String get handoverKeepPrivate =>
      'Only show this code to the pharmacist when you pick up in person.';

  @override
  String get handoverDoneTitle => 'Picked up';

  @override
  String handoverDoneBody(String date) {
    return 'Handed over and confirmed by scanning the receipt on $date.';
  }

  @override
  String get handoverScanTitle => 'Scan pickup receipt';

  @override
  String get handoverScanSub => 'Hand over to beneficiary';

  @override
  String get handoverScanHint =>
      'Point the camera at the QR code on the beneficiary’s phone.';

  @override
  String get handoverTypeHint =>
      'If the camera does not work, type the pickup code shown under the QR.';

  @override
  String get handoverTypeCode => 'Type the code';

  @override
  String get handoverUseCamera => 'Use camera';

  @override
  String get handoverTorch => 'Torch';

  @override
  String get handoverConfirm => 'Confirm handover';

  @override
  String get handoverCameraError =>
      'Cannot open the camera. Allow camera access or type the code instead.';

  @override
  String get handoverSuccessTitle => 'Handed over ✓';

  @override
  String handoverSuccessBody(String medicine, int quantity) {
    return '$medicine (qty $quantity) is recorded as handed over and the request is closed.';
  }

  @override
  String get campaignsTitle => 'Donation campaigns';

  @override
  String get campaignsTeaser =>
      'Join a campaign with a goal, like blood-pressure medicines for Ramadan.';

  @override
  String get campaignsStaffSub => 'Run a campaign';

  @override
  String get campaignsEmpty => 'No campaigns right now';

  @override
  String get campaignsEmptyBody => 'New donation campaigns will appear here.';

  @override
  String get campaignNew => 'New campaign';

  @override
  String get campaignPending => 'Pending approval';

  @override
  String get campaignActive => 'Running';

  @override
  String get campaignEnded => 'Ended';

  @override
  String get campaignRejected => 'Rejected';

  @override
  String campaignProgress(String done, String target) {
    return '$done of $target boxes';
  }

  @override
  String campaignPledged(int count) {
    return '$count boxes on the way';
  }

  @override
  String campaignDonors(int count) {
    return '$count donors';
  }

  @override
  String campaignDaysLeft(int days) {
    return '$days days left';
  }

  @override
  String get campaignDonate => 'Donate to this campaign';

  @override
  String get campaignApprove => 'Approve';

  @override
  String get campaignReject => 'Reject';

  @override
  String get campaignRejectReason => 'Reason for rejection';

  @override
  String get campaignEnd => 'End campaign';

  @override
  String get campaignTitleField => 'Campaign name';

  @override
  String get campaignTitleHint => 'e.g. Blood-pressure medicines for Ramadan';

  @override
  String get campaignDescription => 'Description';

  @override
  String get campaignKeywords => 'Medicines needed';

  @override
  String get campaignKeywordsHint =>
      'Separate with commas, e.g. Concor, Amlodipine';

  @override
  String get campaignTarget => 'Goal (number of boxes)';

  @override
  String get campaignTargetInvalid => 'Enter a number from 1 to 100000';

  @override
  String get campaignStarts => 'From';

  @override
  String get campaignEnds => 'Until';

  @override
  String get campaignReviewNote =>
      'The campaign will be visible after admin approval.';

  @override
  String get campaignSubmittedTitle => 'Sent for review';

  @override
  String get campaignSubmittedBody =>
      'We will notify you once the admin approves the campaign.';

  @override
  String get campaignJoinLabel => 'Count my donation toward a campaign';

  @override
  String get campaignNone => 'No campaign';

  @override
  String get expiringTitle => 'Expiring stock';

  @override
  String get expiringSub => 'Hand these out first';

  @override
  String expiringWithin(int months) {
    return 'Within $months mo';
  }

  @override
  String get expiringEmpty => 'Nothing close to expiry';

  @override
  String get expiringEmptyBody => 'All medicines in stock have time left.';

  @override
  String expiringExplain(int items, int boxes) {
    return '$items items ($boxes boxes) in stock and not handed out — distribute them soon.';
  }

  @override
  String expiringOpenRequests(int count) {
    return '$count open requests could use it';
  }

  @override
  String get expiringThisMonth => 'This month';

  @override
  String get mapNearMe => 'Near me';

  @override
  String get mapNearestTitle => 'Nearest pharmacy';

  @override
  String get mapShowList => 'Show list';

  @override
  String get mapShowMap => 'Show map';

  @override
  String get mapDirections => 'Directions';

  @override
  String get mapHoursUnknown => 'Working hours not set';

  @override
  String mapMeters(int m) {
    return '$m m';
  }

  @override
  String mapKm(String km) {
    return '$km km';
  }

  @override
  String get mapLocationOff => 'Turn on location services first.';

  @override
  String get mapLocationDenied =>
      'Location permission is needed to sort by distance.';

  @override
  String get mapLocationError => 'Could not get your location. Try again.';

  @override
  String mapSomeWithoutPin(int count) {
    return '$count places have no map pin — see the list.';
  }

  @override
  String get phoneLoginButton => 'Sign in with phone number';

  @override
  String get phoneLoginTitle => 'Sign in with phone';

  @override
  String get phoneLoginSubtitle =>
      'We will text you a code. No password needed.';

  @override
  String get phoneLoginChangeNumber => 'Change number';

  @override
  String get phoneLoginNote =>
      'A new number creates a new account. If this number is verified on your email account, you will sign in to that same account.';

  @override
  String get phoneLoginUseEmail => 'Use email and password';

  @override
  String get stockTitle => 'Stock & matching';

  @override
  String get stockNote =>
      'Suggestions only. Any difference in name, strength or dosage form needs your decision as the pharmacist and a written reason, which is audited.';

  @override
  String get stockViewOnly =>
      'View only: the facility pharmacist reserves stock.';

  @override
  String get stockReserved => 'Reserved for this request';

  @override
  String stockReservedQty(int count) {
    return '$count boxes reserved';
  }

  @override
  String get stockExact => 'Exact match';

  @override
  String get stockSubstitute => 'Substitute';

  @override
  String stockFree(int count) {
    return 'Available: $count';
  }

  @override
  String stockExpiry(String date) {
    return 'Expires $date';
  }

  @override
  String get stockReserve => 'Reserve';

  @override
  String get stockReserveQty => 'Quantity to reserve';

  @override
  String get stockSubstituteReason =>
      'Reason for approving the substitute (audited)';

  @override
  String get stockSubstituteHint =>
      'e.g. same active ingredient and strength, prescription reviewed';

  @override
  String get stockRelease => 'Release reservation';

  @override
  String get stockReleaseReason => 'Reason for releasing';

  @override
  String get stockNone =>
      'No matching medicine in the facility stock right now';

  @override
  String get stockReservedDone => 'Quantity reserved for the request';

  @override
  String get stockReleasedDone => 'Reservation released; stock returned';

  @override
  String get homeActionNeedsInfo => 'Your request needs more information';

  @override
  String homeActionNeedsInfoBody(String medicine) {
    return '$medicine: reply to the pharmacy so we can continue';
  }

  @override
  String get homeActionReady => 'Your medicine is ready for pickup';

  @override
  String homeActionReadyBody(String medicine) {
    return '$medicine: show your pickup receipt (QR) at the pharmacy';
  }

  @override
  String get homeActionDropoff => 'Your donation was accepted: drop it off';

  @override
  String homeActionDropoffBody(String medicine) {
    return '$medicine: hand it in at the pharmacy you chose';
  }

  @override
  String get infoTransparency => 'Transparency: how we work';

  @override
  String get infoTransparencyFallback =>
      'Every donation is reviewed by a licensed pharmacist who inspects the box before it is shown to beneficiaries. Matching is suggestions only; any substitute needs the pharmacist. Handover happens at the pharmacy only with a one-time QR receipt, and your medical data stays in private storage.';

  @override
  String get infoDonationPolicy => 'Medication donation policy';

  @override
  String get infoDonationPolicyFallback =>
      'We accept intact, properly stored, non-restricted medicines with at least two months before expiry. Hand-in is at an approved pharmacy only, and donating is completely free.';

  @override
  String get invScreenTitle => 'Facility stock';

  @override
  String get invScreenSub => 'Free, reserved and expiring';

  @override
  String get invViewAvailable => 'Available';

  @override
  String get invViewIncoming => 'Incoming';

  @override
  String get invViewExpiring => 'Expiring';

  @override
  String get invViewAll => 'All';

  @override
  String get invFree => 'Free';

  @override
  String get invReserved => 'Reserved';

  @override
  String get invExpiringSoon => 'Expiring soon';

  @override
  String get invEmpty => 'No stock here';

  @override
  String get invEmptyBody => 'Medicines accepted at your facility appear here once received.';

  @override
  String get invHandedOver => 'Handed over';

  @override
  String get invExpired => 'Expired';

  @override
  String get staffReportTitle => 'Facility report';

  @override
  String get staffReportSub => 'Your facility’s activity over time';

  @override
  String get staffReportDays => 'days';

  @override
  String get staffReportDonations => 'Donations received';

  @override
  String get staffReportRequests => 'New requests';

  @override
  String get staffReportOpenNow => 'Open requests now';

  @override
  String get staffReportHandovers => 'Handovers';

  @override
  String get staffReportBoxes => 'Boxes handed over';

  @override
  String get staffReportAvgHours => 'Average hours to handover';

  @override
  String get staffReportSubstitutes => 'Substitutes approved';

  @override
  String get staffReportReleased => 'Reservations released';

  @override
  String get infoTeam => 'Our team';

  @override
  String get infoTeamFallback => 'Information about the Hayat Lighairak team is coming soon.';
}
