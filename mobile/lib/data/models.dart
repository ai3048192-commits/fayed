import '../domain/enums.dart';

DateTime? _ts(Object? v) => v is String ? DateTime.tryParse(v)?.toLocal() : null;
String _s(Object? v) => v is String ? v : '';
int _i(Object? v) => v is int ? v : (v is num ? v.toInt() : 0);

typedef Json = Map<String, dynamic>;

class AppUser {
  const AppUser({
    required this.id,
    required this.displayName,
    required this.role,
    required this.status,
    this.governorate = '',
    this.facilityId = '',
    this.notificationPrefs = const {},
    this.createdAt,
    this.deletionRequested = false,
    this.onboarded = true,
    this.avatarVersion = 0,
  });

  final String id;
  final String displayName;
  final UserRole role;
  final AccountStatus status;
  final String governorate;
  final String facilityId;
  final Map<String, bool> notificationPrefs;
  final DateTime? createdAt;
  final bool deletionRequested;

  /// False until the one-time "choose your role" step is done.
  final bool onboarded;

  /// Bumped on every photo upload; 0 means no profile photo.
  final int avatarVersion;

  bool get isActive => status == AccountStatus.active;

  factory AppUser.fromRow(Json m) {
    final prefs = (m['notification_prefs'] as Map?)?.map((k, v) => MapEntry('$k', v == true)) ?? {};
    return AppUser(
      id: _s(m['id']),
      displayName: _s(m['display_name']),
      role: UserRole.parse(m['role'] as String?) ?? UserRole.beneficiary,
      status: AccountStatus.parse(m['account_status'] as String?),
      governorate: _s(m['governorate']),
      facilityId: _s(m['facility_id']),
      notificationPrefs: prefs,
      createdAt: _ts(m['created_at']),
      deletionRequested: m['deletion_requested_at'] != null,
      onboarded: m['onboarded'] != false,
      avatarVersion: (m['avatar_version'] as num?)?.toInt() ?? 0,
    );
  }
}

class Facility {
  const Facility({
    required this.id,
    required this.name,
    required this.type,
    required this.governorate,
    required this.address,
    this.phone = '',
    this.status = 'approved',
  });

  final String id;
  final String name;
  final FacilityType type;
  final String governorate;
  final String address;
  final String phone;
  final String status;

  factory Facility.fromRow(Json m) {
    return Facility(
      id: _s(m['id']),
      name: _s(m['name']),
      type: m['type'] == 'charity' ? FacilityType.charity : FacilityType.pharmacy,
      governorate: _s(m['governorate']),
      address: _s(m['address']),
      phone: _s(m['phone']),
      status: _s(m['status']),
    );
  }
}

/// Public listing of an approved, available medicine. Contains no donor data.
class CatalogItem {
  const CatalogItem({
    required this.id,
    required this.medicineName,
    required this.dosageForm,
    required this.expiryYear,
    required this.expiryMonth,
    required this.facilityId,
    required this.facilityName,
    required this.governorate,
    this.activeIngredient = '',
    this.strength = '',
    this.category = '',
    this.listedAt,
  });

  final String id;
  final String medicineName;
  final String activeIngredient;
  final String strength;
  final String dosageForm;
  final String category;
  final int expiryYear;
  final int expiryMonth;
  final String facilityId;
  final String facilityName;
  final String governorate;
  final DateTime? listedAt;

  String get expiryLabel => '${expiryMonth.toString().padLeft(2, '0')}/$expiryYear';

  factory CatalogItem.fromRow(Json m) {
    return CatalogItem(
      id: _s(m['donation_id']),
      medicineName: _s(m['medicine_name']),
      activeIngredient: _s(m['active_ingredient']),
      strength: _s(m['strength']),
      dosageForm: _s(m['dosage_form']),
      category: _s(m['category']),
      expiryYear: _i(m['expiry_year']),
      expiryMonth: _i(m['expiry_month']),
      facilityId: _s(m['facility_id']),
      facilityName: _s(m['facility_name']),
      governorate: _s(m['governorate']),
      listedAt: _ts(m['listed_at']),
    );
  }
}

class Donation {
  const Donation({
    required this.id,
    required this.donorId,
    required this.medicineName,
    required this.dosageForm,
    required this.quantity,
    required this.expiryYear,
    required this.expiryMonth,
    required this.governorate,
    required this.dropoffFacilityId,
    required this.photoCount,
    required this.status,
    this.activeIngredient = '',
    this.strength = '',
    this.category = '',
    this.storageNote = '',
    this.rejectionReason = '',
    this.batchNumber = '',
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String donorId;
  final String medicineName;
  final String activeIngredient;
  final String strength;
  final String dosageForm;
  final int quantity;
  final String category;
  final int expiryYear;
  final int expiryMonth;
  final String storageNote;
  final String governorate;
  final String dropoffFacilityId;
  final int photoCount;
  final DonationStatus status;
  final String rejectionReason;
  final String batchNumber;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  String get expiryLabel => '${expiryMonth.toString().padLeft(2, '0')}/$expiryYear';

  factory Donation.fromRow(Json m) {
    return Donation(
      id: _s(m['id']),
      donorId: _s(m['donor_id']),
      medicineName: _s(m['medicine_name']),
      activeIngredient: _s(m['active_ingredient']),
      strength: _s(m['strength']),
      dosageForm: _s(m['dosage_form']),
      quantity: _i(m['quantity']),
      category: _s(m['category']),
      expiryYear: _i(m['expiry_year']),
      expiryMonth: _i(m['expiry_month']),
      storageNote: _s(m['storage_note']),
      governorate: _s(m['governorate']),
      dropoffFacilityId: _s(m['dropoff_facility_id']),
      photoCount: _i(m['photo_count']),
      status: DonationStatus.parse(m['status'] as String?),
      rejectionReason: _s(m['rejection_reason']),
      batchNumber: _s(m['batch_number']),
      createdAt: _ts(m['created_at']),
      updatedAt: _ts(m['updated_at']),
    );
  }
}

class MedRequest {
  const MedRequest({
    required this.id,
    required this.beneficiaryId,
    required this.medicineName,
    required this.dosageForm,
    required this.quantity,
    required this.governorate,
    required this.facilityId,
    required this.status,
    required this.requiresPrescription,
    required this.prescriptionFiles,
    this.prescriptionHashes = const [],
    this.activeIngredient = '',
    this.strength = '',
    this.notes = '',
    this.forSomeoneElse = false,
    this.assignedDoctorId = '',
    this.rejectionReason = '',
    this.infoRequest = '',
    this.infoResponse = '',
    this.appealReason = '',
    this.appealCount = 0,
    this.riskFlags = const [],
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String beneficiaryId;
  final String medicineName;
  final String activeIngredient;
  final String strength;
  final String dosageForm;
  final int quantity;
  final String notes;
  final String governorate;
  final String facilityId;
  final RequestStatus status;
  final bool forSomeoneElse;
  final bool requiresPrescription;
  final int prescriptionFiles;
  final List<String> prescriptionHashes;
  final String assignedDoctorId;
  final String rejectionReason;
  final String infoRequest;
  final String infoResponse;
  final String appealReason;
  final int appealCount;

  /// Fraud signals computed by the server when the request was created.
  final List<String> riskFlags;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory MedRequest.fromRow(Json m) {
    return MedRequest(
      id: _s(m['id']),
      beneficiaryId: _s(m['beneficiary_id']),
      medicineName: _s(m['medicine_name']),
      activeIngredient: _s(m['active_ingredient']),
      strength: _s(m['strength']),
      dosageForm: _s(m['dosage_form']),
      quantity: _i(m['quantity']),
      notes: _s(m['notes']),
      governorate: _s(m['governorate']),
      facilityId: _s(m['facility_id']),
      status: RequestStatus.parse(m['status'] as String?),
      forSomeoneElse: m['for_someone_else'] == true,
      requiresPrescription: m['requires_prescription'] == true,
      prescriptionFiles: _i(m['prescription_files']),
      prescriptionHashes: (m['prescription_hashes'] as List?)?.whereType<String>().toList() ?? const [],
      assignedDoctorId: _s(m['assigned_doctor_id']),
      rejectionReason: _s(m['rejection_reason']),
      infoRequest: _s(m['info_request']),
      infoResponse: _s(m['info_response']),
      appealReason: _s(m['appeal_reason']),
      appealCount: _i(m['appeal_count']),
      riskFlags: (m['risk_flags'] as List?)?.whereType<String>().toList() ?? const [],
      createdAt: _ts(m['created_at']),
      updatedAt: _ts(m['updated_at']),
    );
  }
}

class RequestContact {
  const RequestContact({
    required this.fullName,
    required this.phone,
    required this.address,
    this.patientName = '',
    this.relation = '',
  });
  final String fullName;
  final String phone;
  final String address;
  final String patientName;
  final String relation;

  factory RequestContact.fromMap(Json m) => RequestContact(
        fullName: _s(m['full_name']),
        phone: _s(m['phone']),
        address: _s(m['address']),
        patientName: _s(m['patient_name']),
        relation: _s(m['relation']),
      );
}

class TimelineEvent {
  const TimelineEvent({required this.status, required this.actorRole, this.message = '', this.at});
  final String status;
  final String actorRole;
  final String message;
  final DateTime? at;

  factory TimelineEvent.fromRow(Json m) {
    return TimelineEvent(
      status: _s(m['status']),
      actorRole: _s(m['actor_role']),
      message: _s(m['message']),
      at: _ts(m['created_at']),
    );
  }
}

class ReviewNote {
  const ReviewNote({required this.authorRole, required this.text, this.at});
  final String authorRole;
  final String text;
  final DateTime? at;

  factory ReviewNote.fromRow(Json m) {
    return ReviewNote(authorRole: _s(m['author_role']), text: _s(m['body']), at: _ts(m['created_at']));
  }
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.refType,
    required this.refId,
    required this.read,
    this.createdAt,
  });
  final String id;
  final String title;
  final String body;
  final String type;
  final String refType;
  final String refId;
  final bool read;
  final DateTime? createdAt;

  factory AppNotification.fromRow(Json m) {
    return AppNotification(
      id: _s(m['id']),
      title: _s(m['title']),
      body: _s(m['body']),
      type: _s(m['type']),
      refType: _s(m['ref_type']),
      refId: _s(m['ref_id']),
      read: m['read'] == true,
      createdAt: _ts(m['created_at']),
    );
  }
}

class ProfessionalProfile {
  const ProfessionalProfile({
    required this.fullName,
    required this.specialty,
    required this.licenseNumber,
    required this.workplace,
    required this.yearsExperience,
    this.bio = '',
    this.links = '',
    this.licenseFiles = 0,
    this.verified = false,
  });
  final String fullName;
  final String specialty;
  final String licenseNumber;
  final String workplace;
  final int yearsExperience;
  final String bio;
  final String links;
  final int licenseFiles;
  final bool verified;

  factory ProfessionalProfile.fromMap(Json m) => ProfessionalProfile(
        fullName: _s(m['full_name']),
        specialty: _s(m['specialty']),
        licenseNumber: _s(m['license_number']),
        workplace: _s(m['workplace']),
        yearsExperience: _i(m['years_experience']),
        bio: _s(m['bio']),
        links: _s(m['links']),
        licenseFiles: _i(m['license_files']),
        verified: m['verified'] == true,
      );
}

class PlatformSettings {
  const PlatformSettings({this.dispensingEnabled = false, this.requireAdminMfa = false});
  final bool dispensingEnabled;
  final bool requireAdminMfa;

  factory PlatformSettings.fromMap(Json? m) => PlatformSettings(
        dispensingEnabled: m?['dispensing_enabled'] == true,
        requireAdminMfa: m?['require_admin_mfa'] == true,
      );
}
