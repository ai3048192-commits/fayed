import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../domain/enums.dart';
import '../../domain/validators.dart';
import '../models.dart';
import 'base.dart';
import 'storage_repository.dart';

class DonationDraft {
  DonationDraft({
    required this.medicineName,
    required this.dosageForm,
    required this.quantity,
    required this.expiryYear,
    required this.expiryMonth,
    required this.governorate,
    required this.dropoffFacilityId,
    required this.photos,
    this.activeIngredient = '',
    this.strength = '',
    this.category = '',
    this.storageNote = '',
  });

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
  final List<UploadFile> photos;
}

class DonationRepository with SupabaseGuards {
  DonationRepository(this.db, this.storage);
  @override
  final SupabaseClient db;
  final StorageRepository storage;

  static String photoPath(Donation d, int i) => 'donation-photos/${d.donorId}/${d.id}/$i';

  /// Uploads photos first (the storage policy only allows uploads before the
  /// donation exists), then creates the donation through the RPC, which
  /// checks that the photos are really there.
  Future<String> submit(String uid, DonationDraft d) => guard(() async {
        final id = const Uuid().v4();
        await storage.uploadAll('donation-photos/$uid/$id', d.photos);
        await rpc('create_donation', {
          'p_id': id,
          'p_medicine_name': Validators.clean(d.medicineName),
          'p_active_ingredient': _opt(d.activeIngredient),
          'p_strength': _opt(d.strength),
          'p_dosage_form': d.dosageForm,
          'p_quantity': d.quantity,
          'p_category': _opt(d.category),
          'p_expiry_year': d.expiryYear,
          'p_expiry_month': d.expiryMonth,
          'p_storage_note': _opt(d.storageNote),
          'p_governorate': d.governorate,
          'p_dropoff_facility_id': d.dropoffFacilityId,
          'p_photo_count': d.photos.length,
        });
        return id;
      });

  Stream<List<Donation>> mine(String uid) => live(
        'donations',
        () async {
          final rows = await db
              .from('donations')
              .select()
              .eq('donor_id', uid)
              .order('created_at', ascending: false)
              .limit(100);
          return rows.map(Donation.fromRow).toList();
        },
        filter: ('donor_id', uid),
      );

  Stream<List<Donation>> forFacility(String facilityId) => live(
        'donations',
        () async {
          final rows = await db
              .from('donations')
              .select()
              .eq('dropoff_facility_id', facilityId)
              .order('updated_at', ascending: false)
              .limit(200);
          return rows.map(Donation.fromRow).toList();
        },
        filter: ('dropoff_facility_id', facilityId),
      );

  Stream<Donation?> watch(String id) => live(
        'donations',
        () async {
          final row = await db.from('donations').select().eq('id', id).maybeSingle();
          return row == null ? null : Donation.fromRow(row);
        },
        filter: ('id', id),
      );

  Future<void> withdraw(String id) => rpc('withdraw_donation', {'p_id': id});

  /// Pharmacist/admin transition. The server validates the move, writes the
  /// audit entry, notifies the donor and updates the public catalog.
  Future<void> transition({
    required Donation donation,
    required DonationStatus to,
    String? reason,
    Map<String, bool>? checks,
    String? batchNumber,
  }) =>
      rpc('review_donation', {
        'p_id': donation.id,
        'p_to': to.value,
        'p_reason': _opt(reason ?? ''),
        'p_checks': checks,
        'p_batch_number': _opt(batchNumber ?? ''),
      });
}

String? _opt(String v) {
  final c = Validators.clean(v);
  return c.isEmpty ? null : c;
}

class CatalogRepository with SupabaseGuards {
  CatalogRepository(this.db);
  @override
  final SupabaseClient db;

  /// Approved, available, unexpired medicines (the server's policy already
  /// hides expired items and suspended facilities). Optional governorate
  /// filter and a name search on the lower-cased name.
  Stream<List<CatalogItem>> watch({String governorate = '', String query = '', int limit = 60}) =>
      live('catalog', () async {
        var q = db.from('catalog').select();
        if (governorate.isNotEmpty) q = q.eq('governorate', governorate);
        final key = Validators.searchKey(query).replaceAll(RegExp(r'[%_\,()]'), '');
        if (key.isNotEmpty) q = q.ilike('search_name', '%$key%');
        final rows = await q.order('listed_at', ascending: false).limit(limit);
        return rows.map(CatalogItem.fromRow).toList();
      });

  Stream<CatalogItem?> item(String id) => live(
        'catalog',
        () async {
          final row = await db.from('catalog').select().eq('donation_id', id).maybeSingle();
          return row == null ? null : CatalogItem.fromRow(row);
        },
        filter: ('donation_id', id),
      );

  Future<int> count() => guard(() async {
        final r = await db.from('catalog').select('donation_id').count(CountOption.exact);
        return r.count;
      });
}
