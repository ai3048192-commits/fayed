import 'models.dart';

String _s(Object? v) => v == null ? '' : '$v';
DateTime? _ts(Object? v) => v is String ? DateTime.tryParse(v)?.toLocal() : null;

/// Picks the English text when the app is in English and it was filled in.
String pickLang(String lang, String ar, String en) => lang == 'en' && en.trim().isNotEmpty ? en : ar;

/// Admin-editable page: about us, about the app, privacy, security, terms, medical.
class AppPage {
  const AppPage({
    required this.slug,
    required this.titleAr,
    required this.bodyAr,
    this.titleEn = '',
    this.bodyEn = '',
    this.updatedAt,
  });
  final String slug;
  final String titleAr;
  final String bodyAr;
  final String titleEn;
  final String bodyEn;
  final DateTime? updatedAt;

  String title(String lang) => pickLang(lang, titleAr, titleEn);
  String body(String lang) => pickLang(lang, bodyAr, bodyEn);

  factory AppPage.fromRow(Json m) => AppPage(
        slug: _s(m['slug']),
        titleAr: _s(m['title_ar']),
        bodyAr: _s(m['body_ar']),
        titleEn: _s(m['title_en']),
        bodyEn: _s(m['body_en']),
        updatedAt: _ts(m['updated_at']),
      );

  static const slugs = ['about_us', 'about_app', 'privacy', 'security', 'terms', 'medical'];
}

/// A FAQ entry (`faq`) or an app-guide step (`guide`).
class HelpItem {
  const HelpItem({
    required this.id,
    required this.kind,
    required this.titleAr,
    required this.bodyAr,
    this.titleEn = '',
    this.bodyEn = '',
    this.sortOrder = 0,
    this.published = true,
  });
  final String id;
  final String kind;
  final String titleAr;
  final String bodyAr;
  final String titleEn;
  final String bodyEn;
  final int sortOrder;
  final bool published;

  String title(String lang) => pickLang(lang, titleAr, titleEn);
  String body(String lang) => pickLang(lang, bodyAr, bodyEn);

  factory HelpItem.fromRow(Json m) => HelpItem(
        id: _s(m['id']),
        kind: _s(m['kind']),
        titleAr: _s(m['title_ar']),
        bodyAr: _s(m['body_ar']),
        titleEn: _s(m['title_en']),
        bodyEn: _s(m['body_en']),
        sortOrder: (m['sort_order'] as num?)?.toInt() ?? 0,
        published: m['published'] != false,
      );
}

class ContactInfo {
  const ContactInfo({
    this.email = '',
    this.phone = '',
    this.whatsapp = '',
    this.addressAr = '',
    this.addressEn = '',
    this.hoursAr = '',
    this.hoursEn = '',
    this.website = '',
    this.facebook = '',
  });
  final String email;
  final String phone;
  final String whatsapp;
  final String addressAr;
  final String addressEn;
  final String hoursAr;
  final String hoursEn;
  final String website;
  final String facebook;

  bool get isEmpty => [email, phone, whatsapp, addressAr, hoursAr, website, facebook].every((v) => v.isEmpty);

  factory ContactInfo.fromRow(Json? m) {
    if (m == null) return const ContactInfo();
    return ContactInfo(
      email: _s(m['email']),
      phone: _s(m['phone']),
      whatsapp: _s(m['whatsapp']),
      addressAr: _s(m['address_ar']),
      addressEn: _s(m['address_en']),
      hoursAr: _s(m['working_hours_ar']),
      hoursEn: _s(m['working_hours_en']),
      website: _s(m['website']),
      facebook: _s(m['facebook']),
    );
  }
}

enum FeedbackKind { complaint, suggestion }

enum FeedbackStatus {
  open,
  inProgress,
  closed;

  String get db => this == inProgress ? 'in_progress' : name;
  static FeedbackStatus parse(Object? v) => switch (v) {
        'in_progress' => inProgress,
        'closed' => closed,
        _ => open,
      };
}

class FeedbackItem {
  const FeedbackItem({
    required this.id,
    required this.userId,
    required this.kind,
    required this.subject,
    required this.message,
    required this.status,
    this.adminReply = '',
    this.repliedAt,
    this.createdAt,
  });
  final String id;
  final String userId;
  final FeedbackKind kind;
  final String subject;
  final String message;
  final FeedbackStatus status;
  final String adminReply;
  final DateTime? repliedAt;
  final DateTime? createdAt;

  factory FeedbackItem.fromRow(Json m) => FeedbackItem(
        id: _s(m['id']),
        userId: _s(m['user_id']),
        kind: m['kind'] == 'suggestion' ? FeedbackKind.suggestion : FeedbackKind.complaint,
        subject: _s(m['subject']),
        message: _s(m['message']),
        status: FeedbackStatus.parse(m['status']),
        adminReply: _s(m['admin_reply']),
        repliedAt: _ts(m['replied_at']),
        createdAt: _ts(m['created_at']),
      );
}

class BanRequest {
  const BanRequest({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userEmail,
    required this.userRole,
    required this.requesterName,
    required this.requesterRole,
    required this.reason,
    required this.status,
    this.refType = '',
    this.refId = '',
    this.decisionNote = '',
    this.createdAt,
  });
  final String id;
  final String userId;
  final String userName;
  final String userEmail;
  final String userRole;
  final String requesterName;
  final String requesterRole;
  final String reason;
  final String status;
  final String refType;
  final String refId;
  final String decisionNote;
  final DateTime? createdAt;

  factory BanRequest.fromRow(Json m) => BanRequest(
        id: _s(m['id']),
        userId: _s(m['user_id']),
        userName: _s(m['user_name']),
        userEmail: _s(m['user_email']),
        userRole: _s(m['user_role']),
        requesterName: _s(m['requester_name']),
        requesterRole: _s(m['requester_role']),
        reason: _s(m['reason']),
        status: _s(m['status']),
        refType: _s(m['ref_type']),
        refId: _s(m['ref_id']),
        decisionNote: _s(m['decision_note']),
        createdAt: _ts(m['created_at']),
      );
}

class BannedEmail {
  const BannedEmail({required this.email, required this.reason, this.createdAt});
  final String email;
  final String reason;
  final DateTime? createdAt;

  factory BannedEmail.fromRow(Json m) =>
      BannedEmail(email: _s(m['email']), reason: _s(m['reason']), createdAt: _ts(m['created_at']));
}

/// A row of the admin's user search (includes the email, admin only).
class AdminUserRow {
  const AdminUserRow({
    required this.id,
    required this.displayName,
    required this.email,
    required this.role,
    required this.status,
    this.governorate = '',
  });
  final String id;
  final String displayName;
  final String email;
  final String role;
  final String status;
  final String governorate;

  factory AdminUserRow.fromRow(Json m) => AdminUserRow(
        id: _s(m['id']),
        displayName: _s(m['display_name']),
        email: _s(m['email']),
        role: _s(m['role']),
        status: _s(m['account_status']),
        governorate: _s(m['governorate']),
      );
}

/// An approved pharmacy/charity with its location (public data).
class FacilityLocation {
  const FacilityLocation({
    required this.id,
    required this.name,
    required this.type,
    required this.governorate,
    required this.address,
    this.phone = '',
    this.latitude,
    this.longitude,
    this.workingHours = '',
  });
  final String id;
  final String name;
  final String type;
  final String governorate;
  final String address;
  final String phone;
  final double? latitude;
  final double? longitude;
  final String workingHours;

  bool get hasCoords => latitude != null && longitude != null;

  /// Google Maps link: exact pin when coordinates exist, otherwise an
  /// address search.
  Uri get mapsUri => hasCoords
      ? Uri.parse('https://www.google.com/maps/search/?api=1&query=$latitude,$longitude')
      : Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': '$name, $address, $governorate'});

  factory FacilityLocation.fromRow(Json m) => FacilityLocation(
        id: _s(m['id']),
        name: _s(m['name']),
        type: _s(m['type']),
        governorate: _s(m['governorate']),
        address: _s(m['address']),
        phone: _s(m['phone']),
        latitude: (m['latitude'] as num?)?.toDouble(),
        longitude: (m['longitude'] as num?)?.toDouble(),
        workingHours: _s(m['working_hours']),
      );
}
