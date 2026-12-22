import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/app_icons.dart';
import '../../core/design/tokens.dart';
import '../../data/models.dart';
import '../../data/repositories/storage_repository.dart';
import '../../domain/enums.dart';
import '../../domain/validators.dart';
import '../../state/providers.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/buttons.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/feedback.dart';
import '../../ui/widgets/fields.dart';
import '../../ui/widgets/media.dart';
import '../../ui/widgets/states.dart';

final _professionalProvider = StreamProvider.autoDispose<ProfessionalProfile?>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value(null);
  return ref.watch(userRepoProvider).watchProfessional(uid);
});

/// Professional (doctor / pharmacist / charity) details and license upload.
class ProfessionalProfileScreen extends ConsumerWidget {
  const ProfessionalProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l.professionalTitle)),
      body: AsyncView(
        value: ref.watch(_professionalProvider),
        onRetry: () => ref.invalidate(_professionalProvider),
        data: (p) => _ProfessionalForm(existing: p),
      ),
    );
  }
}

class _ProfessionalForm extends ConsumerStatefulWidget {
  const _ProfessionalForm({required this.existing});
  final ProfessionalProfile? existing;

  @override
  ConsumerState<_ProfessionalForm> createState() => _ProfessionalFormState();
}

class _ProfessionalFormState extends ConsumerState<_ProfessionalForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.existing?.fullName);
  late final _specialty = TextEditingController(text: widget.existing?.specialty);
  late final _license = TextEditingController(text: widget.existing?.licenseNumber);
  late final _workplace = TextEditingController(text: widget.existing?.workplace);
  late final _years = TextEditingController(text: widget.existing == null ? '' : '${widget.existing!.yearsExperience}');
  late final _bio = TextEditingController(text: widget.existing?.bio);
  late final _links = TextEditingController(text: widget.existing?.links);
  List<UploadFile> _files = [];
  bool _busy = false;

  bool get _locked => widget.existing?.verified ?? false;

  @override
  void dispose() {
    for (final c in [_name, _specialty, _license, _workplace, _years, _bio, _links]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final uid = ref.read(currentUidProvider);
    if (uid == null) return;
    setState(() => _busy = true);
    try {
      if (_files.isNotEmpty && !_locked) {
        await ref.read(storageRepoProvider).uploadAll('licenses/$uid', _files);
      }
      await ref.read(userRepoProvider).saveProfessional(
            uid,
            ProfessionalProfile(
              fullName: _name.text,
              specialty: _specialty.text,
              licenseNumber: _license.text,
              workplace: _workplace.text,
              yearsExperience: int.tryParse(_years.text) ?? 0,
              bio: _bio.text,
              links: _links.text,
              licenseFiles: _files.isNotEmpty ? _files.length : (widget.existing?.licenseFiles ?? 0),
            ),
            isNew: widget.existing == null,
          );
      if (mounted) showToast(context, context.l10n.profileSaved);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    String? req(String? v, int min, int max) => Validators.lengthBetween(v ?? '', min, max) ? null : l.commonRequiredField;
    return Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.all(Space.screen),
        children: [
          if (widget.existing != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: StatusBadge(
                label: _locked ? l.professionalVerified : l.professionalNotVerified,
                tone: _locked ? Tone.success : Tone.warning,
                icon: _locked ? AppIcons.verified : AppIcons.pending,
              ),
            ),
          if (_locked) ...[
            const SizedBox(height: Space.x3),
            InfoBanner(text: l.professionalLockedNote, icon: AppIcons.lock),
          ],
          const SizedBox(height: Space.x4),
          AppTextField(label: l.authFullName, controller: _name, enabled: !_locked, maxLength: 100, validator: (v) => req(v, 3, 100)),
          const SizedBox(height: Space.x4),
          AppTextField(label: l.professionalSpecialty, controller: _specialty, maxLength: 80, validator: (v) => req(v, 2, 80)),
          const SizedBox(height: Space.x4),
          AppTextField(
            label: l.professionalLicense,
            controller: _license,
            enabled: !_locked,
            maxLength: 40,
            textDirection: TextDirection.ltr,
            validator: (v) => req(v, 3, 40),
          ),
          const SizedBox(height: Space.x4),
          AppTextField(label: l.professionalWorkplace, controller: _workplace, maxLength: 120, validator: (v) => req(v, 2, 120)),
          const SizedBox(height: Space.x4),
          AppTextField(
            label: l.professionalYears,
            controller: _years,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            maxLength: 2,
            validator: (v) => (int.tryParse(v ?? '') ?? -1) >= 0 ? null : l.commonRequiredField,
          ),
          const SizedBox(height: Space.x4),
          AppTextField(label: l.professionalBio, controller: _bio, maxLines: 4, maxLength: 600, optional: true, optionalLabel: l.commonOptional),
          const SizedBox(height: Space.x4),
          AppTextField(label: l.professionalLinks, controller: _links, maxLength: 300, optional: true, optionalLabel: l.commonOptional, textDirection: TextDirection.ltr),
          if (!_locked) ...[
            const SizedBox(height: Space.section),
            SectionHeader(title: l.professionalLicenseFiles),
            InfoBanner(text: l.professionalLicenseFilesHint, icon: AppIcons.lock),
            const SizedBox(height: Space.x3),
            FilePickerGrid(files: _files, max: 3, addLabel: l.photosAdd, onChanged: (f) => setState(() => _files = f)),
          ],
          const SizedBox(height: Space.x6),
          PrimaryButton(label: l.commonSave, loading: _busy, onPressed: _save),
        ],
      ),
    );
  }
}

/// A pharmacist or charity registers its facility for admin review.
class FacilityRegisterScreen extends ConsumerStatefulWidget {
  const FacilityRegisterScreen({super.key});

  @override
  ConsumerState<FacilityRegisterScreen> createState() => _FacilityRegisterScreenState();
}

class _FacilityRegisterScreenState extends ConsumerState<FacilityRegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _phone = TextEditingController();
  final _license = TextEditingController();
  String? _gov;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_name, _address, _phone, _license]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final user = ref.read(currentUserProvider).value;
    if (user == null) return;
    setState(() => _busy = true);
    try {
      await ref.read(facilityRepoProvider).register(
            ownerId: user.id,
            name: _name.text,
            type: user.role == UserRole.charity ? FacilityType.charity : FacilityType.pharmacy,
            governorate: _gov!,
            address: _address.text,
            phone: _phone.text,
            licenseNumber: _license.text,
          );
      if (!mounted) return;
      showToast(context, context.l10n.facilitySubmitted);
      context.pop();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    String? req(String? v, int min, int max) => Validators.lengthBetween(v ?? '', min, max) ? null : l.commonRequiredField;
    return Scaffold(
      appBar: AppBar(title: Text(l.facilityRegisterTitle)),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(Space.screen),
          children: [
            AppTextField(label: l.facilityName, controller: _name, icon: AppIcons.building, maxLength: 120, validator: (v) => req(v, 2, 120)),
            const SizedBox(height: Space.x4),
            AppDropdown<String>(
              label: l.governorate,
              items: egyptGovernorates,
              value: _gov,
              itemLabel: (g) => g,
              onChanged: (v) => setState(() => _gov = v),
              validator: (v) => v == null ? l.commonRequiredField : null,
            ),
            const SizedBox(height: Space.x4),
            AppTextField(label: l.facilityAddress, controller: _address, icon: AppIcons.mapPin, maxLength: 200, validator: (v) => req(v, 5, 200)),
            const SizedBox(height: Space.x4),
            AppTextField(
              label: l.facilityPhone,
              controller: _phone,
              icon: AppIcons.phone,
              keyboardType: TextInputType.phone,
              textDirection: TextDirection.ltr,
              maxLength: 20,
              optional: true,
              optionalLabel: l.commonOptional,
            ),
            const SizedBox(height: Space.x4),
            AppTextField(label: l.facilityLicense, controller: _license, maxLength: 40, textDirection: TextDirection.ltr, optional: true, optionalLabel: l.commonOptional),
            const SizedBox(height: Space.x6),
            PrimaryButton(label: l.commonSubmit, loading: _busy, onPressed: _submit),
          ],
        ),
      ),
    );
  }
}
