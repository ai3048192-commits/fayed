import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/app_icons.dart';
import '../../core/design/theme.dart';
import '../../core/design/tokens.dart';
import '../../data/models.dart';
import '../../domain/enums.dart';
import '../../state/providers.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/buttons.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/fields.dart';
import '../../ui/widgets/states.dart';
import '../engagement/campaign_screens.dart' show runningCampaignsProvider;

final _homeCatalogProvider = StreamProvider.autoDispose<List<CatalogItem>>((ref) {
  final gov = ref.watch(currentUserProvider).value?.governorate ?? '';
  return ref.watch(catalogRepoProvider).watch(governorate: gov, limit: 6);
});

final _homeFacilitiesProvider = StreamProvider.autoDispose<List<Facility>>((ref) {
  final gov = ref.watch(currentUserProvider).value?.governorate ?? '';
  return ref.watch(facilityRepoProvider).approved(governorate: gov);
});

final _homeRequestsProvider = StreamProvider.autoDispose<List<MedRequest>>((ref) {
  final uid = ref.watch(currentUidProvider);
  final role = ref.watch(currentUserProvider).value?.role;
  if (uid == null || role != UserRole.beneficiary) return Stream.value(const []);
  return ref.watch(requestRepoProvider).mine(uid);
});

final _homeDonationsProvider = StreamProvider.autoDispose<List<Donation>>((ref) {
  final uid = ref.watch(currentUidProvider);
  final role = ref.watch(currentUserProvider).value?.role;
  if (uid == null || role != UserRole.donor) return Stream.value(const []);
  return ref.watch(donationRepoProvider).mine(uid);
});

/// Index of the notifications tab in the individual (beneficiary / donor) shell.
const _notificationsTab = 3;

/// Home for individuals (beneficiaries and donors): header, search, promo
/// carousel, every service of the app, then live content.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key, required this.onOpenTab});
  final ValueChanged<int> onOpenTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final user = ref.watch(currentUserProvider).value;
    if (user == null) return const SizedBox.shrink();
    final isDonor = user.role == UserRole.donor;

    Future<void> requestMedicine() async {
      if (user.role != UserRole.beneficiary) {
        await ref.read(userRepoProvider).switchIndividualRole(user.id, UserRole.beneficiary);
      }
      if (context.mounted) context.push('/request/new');
    }

    Future<void> donate() async {
      if (user.role != UserRole.donor) {
        await ref.read(userRepoProvider).switchIndividualRole(user.id, UserRole.donor);
      }
      if (context.mounted) context.push('/donate');
    }

    void search() => isDonor ? context.push('/search') : onOpenTab(1);

    final banners = [
      _BannerData(
        title: l.homeBanner1Title,
        accent: l.homeBanner1Accent,
        sub: l.homeBanner1Sub,
        cta: l.homeBanner1Cta,
        ctaIcon: AppIcons.gift,
        art: AppIcons.packageCheck,
        image: 'assets/images/banner_donate.png',
        artSmall: const [AppIcons.pill, AppIcons.heartHandshake],
        onTap: donate,
      ),
      _BannerData(
        title: l.homeBanner2Title,
        accent: l.homeBanner2Accent,
        sub: l.homeBanner2Sub,
        cta: l.homeBanner2Cta,
        ctaIcon: AppIcons.file,
        art: AppIcons.pill,
        image: 'assets/images/banner_request.png',
        artSmall: const [AppIcons.doctor, AppIcons.shieldCheck],
        onTap: requestMedicine,
      ),
      _BannerData(
        title: l.homeBanner3Title,
        accent: l.homeBanner3Accent,
        sub: l.homeBanner3Sub,
        cta: l.homeBanner3Cta,
        ctaIcon: AppIcons.navigation,
        art: AppIcons.mapPin,
        image: 'assets/images/banner_map.png',
        artSmall: const [AppIcons.building, AppIcons.map],
        onTap: () => context.push('/locations'),
      ),
    ];
    // Show the banner that fits the user's role first.
    if (isDonor == false) banners.insert(0, banners.removeAt(1));

    final services = [
      _Service(AppIcons.heartHandshake, l.homeNeedMedicine, requestMedicine),
      _Service(AppIcons.packageCheck, l.navDonate, donate),
      _Service(AppIcons.search, l.navSearch, search),
      _Service(AppIcons.map, l.infoLocations, () => context.push('/locations')),
      _Service(AppIcons.target, l.campaignsTitle, () => context.push('/campaigns')),
      _Service(AppIcons.bellRing, l.waitlistTitle, () => context.push('/waitlist')),
      _Service(AppIcons.calendarClock, l.remindersTitle, () => context.push('/reminders')),
      _Service(AppIcons.award, l.impactTitle, () => context.push('/impact')),
      _Service(AppIcons.listChecks, l.infoGuide, () => context.push('/guide')),
      _Service(AppIcons.share, l.inviteTitle, () => context.push('/invite')),
      _Service(AppIcons.help, l.infoFaq, () => context.push('/faq')),
      _Service(AppIcons.support, l.infoContact, () => context.push('/contact')),
    ];

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(_homeCatalogProvider);
            ref.invalidate(_homeFacilitiesProvider);
            ref.invalidate(_homeRequestsProvider);
            ref.invalidate(_homeDonationsProvider);
            ref.invalidate(runningCampaignsProvider(user.governorate));
          },
          child: ListView(
            padding: const EdgeInsets.only(bottom: Space.x8),
            children: [
              _HomeHeader(
                governorate: user.governorate,
                onBell: () => onOpenTab(_notificationsTab),
                onLocation: () => context.push('/locations'),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(Space.screen, Space.x4, Space.screen, 0),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  SearchField(hint: l.homeSearchHint, readOnly: true, onTap: search),
                  // Only when something waits on the user; otherwise nothing.
                  _ActionNeeded(isDonor: isDonor),
                  const SizedBox(height: Space.x5),
                  _BannerCarousel(banners: banners),
                  const SizedBox(height: Space.section),

                  // Every service of the app.
                  SectionHeader(title: l.homeServices),
                  _ServicesGrid(services: services),
                  const _CampaignTeaser(),
                  const SizedBox(height: Space.section),

                  // Latest updates
                  if (isDonor)
                    _LatestDonations(onSeeAll: () => onOpenTab(2))
                  else
                    _LatestRequests(onSeeAll: () => onOpenTab(2)),

                  // Available approved medicines
                  SectionHeader(
                    title: l.homeAvailable,
                    action: isDonor ? null : l.commonSeeAll,
                    onAction: () => onOpenTab(1),
                  ),
                  AsyncView(
                    value: ref.watch(_homeCatalogProvider),
                    loading: const SkeletonList(count: 2, padding: EdgeInsets.zero),
                    onRetry: () => ref.invalidate(_homeCatalogProvider),
                    data: (items) => items.isEmpty
                        ? InfoBanner(
                            title: l.searchEmptyCatalog,
                            text: l.searchEmptyCatalogBody,
                            icon: AppIcons.shieldCheck,
                          )
                        : Column(children: [
                            for (final i in items) ...[
                              MedicineCard(item: i, onTap: () => context.push('/catalog/${i.id}')),
                              const SizedBox(height: Space.gap),
                            ],
                          ]),
                  ),
                  const SizedBox(height: Space.section),

                  // Participating facilities
                  SectionHeader(title: l.homeFacilities, action: l.infoOpenMap, onAction: () => context.push('/locations')),
                  AsyncView(
                    value: ref.watch(_homeFacilitiesProvider),
                    loading: const SkeletonList(count: 1, padding: EdgeInsets.zero),
                    onRetry: () => ref.invalidate(_homeFacilitiesProvider),
                    data: (items) => items.isEmpty
                        ? InfoBanner(text: l.dropoffNone, tone: Tone.neutral, icon: AppIcons.building)
                        : SizedBox(
                            height: 100,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              clipBehavior: Clip.none,
                              itemCount: items.length,
                              separatorBuilder: (_, _) => const SizedBox(width: Space.gap),
                              itemBuilder: (_, i) => SizedBox(width: 280, child: FacilityCard(facility: items[i])),
                            ),
                          ),
                  ),
                  const SizedBox(height: Space.section),

                  // How it works
                  SectionHeader(title: l.homeHowItWorks),
                  AppCard(
                    child: Column(children: [
                      for (final (n, t) in [(1, l.how1), (2, l.how2), (3, l.how3), (4, l.how4)])
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: Space.x2),
                          child: Row(children: [
                            Container(
                              width: 30,
                              height: 30,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(shape: BoxShape.circle, gradient: c.brandGradient),
                              child: Text('$n', style: context.text.labelMedium?.copyWith(color: c.onPrimary)),
                            ),
                            const SizedBox(width: Space.x3),
                            Expanded(child: Text(t, style: context.text.bodyMedium)),
                          ]),
                        ),
                    ]),
                  ),
                  const SizedBox(height: Space.x4),
                  InfoBanner(text: l.medicalDisclaimer, tone: Tone.neutral, icon: AppIcons.shieldCheck),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ header

/// App name, location pill and notification bell.
class _HomeHeader extends ConsumerWidget {
  const _HomeHeader({required this.governorate, required this.onBell, required this.onLocation});
  final String governorate;
  final VoidCallback onBell;
  final VoidCallback onLocation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final unread = ref.watch(unreadCountProvider);
    final pillBorder = c.primary.withValues(alpha: 0.18);

    return Container(
      padding: const EdgeInsets.fromLTRB(Space.screen, Space.x3, Space.screen, Space.x4),
      decoration: BoxDecoration(
        color: c.surfaceMuted,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(Radii.sheet)),
      ),
      child: Row(children: [
        Semantics(
          header: true,
          child: Text(
            l.appName,
            style: context.text.headlineMedium?.copyWith(color: c.primary, fontWeight: FontWeight.w700, height: 1.2),
          ),
        ),
        const SizedBox(width: Space.x3),
        Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Material(
              color: c.surface,
              shape: StadiumBorder(side: BorderSide(color: pillBorder)),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: onLocation,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.x3, vertical: Space.x2),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(AppIcons.mapPin, size: IconSizes.m, color: c.primary),
                    const SizedBox(width: Space.x1),
                    Flexible(
                      child: Text(
                        governorate.isEmpty ? l.homeLocationUnset : governorate,
                        style: context.text.labelMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: Space.x2),
        Tooltip(
          message: l.navNotifications,
          child: Material(
            color: c.surface,
            shape: CircleBorder(side: BorderSide(color: pillBorder)),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onBell,
              child: SizedBox(
                width: Touch.min,
                height: Touch.min,
                child: Center(
                  child: Badge(
                    isLabelVisible: unread > 0,
                    backgroundColor: c.error,
                    label: Text(unread > 99 ? '99+' : '$unread'),
                    child: Icon(AppIcons.bell, color: c.primary),
                  ),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

// ---------------------------------------------------------------- carousel

class _BannerData {
  const _BannerData({
    required this.title,
    required this.accent,
    required this.sub,
    required this.cta,
    required this.ctaIcon,
    required this.art,
    required this.image,
    required this.artSmall,
    required this.onTap,
  });
  final String title;
  final String accent;
  final String sub;
  final String cta;
  final IconData ctaIcon;
  final IconData art;
  final String image;
  final List<IconData> artSmall;
  final VoidCallback onTap;
}

class _BannerCarousel extends StatefulWidget {
  const _BannerCarousel({required this.banners});
  final List<_BannerData> banners;

  @override
  State<_BannerCarousel> createState() => _BannerCarouselState();
}

class _BannerCarouselState extends State<_BannerCarousel> {
  final _controller = PageController();
  Timer? _timer;
  int _page = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _timer?.cancel();
    // No auto-advance when the OS asks to reduce motion.
    if (MediaQuery.maybeDisableAnimationsOf(context) != true) {
      _timer = Timer.periodic(const Duration(seconds: 5), (_) {
        if (!_controller.hasClients) return;
        final next = (_page + 1) % widget.banners.length;
        _controller.animateToPage(next, duration: Motion.slow * 2, curve: Motion.emphasized);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(children: [
      SizedBox(
        height: 236,
        child: PageView.builder(
          controller: _controller,
          itemCount: widget.banners.length,
          onPageChanged: (i) => setState(() => _page = i),
          itemBuilder: (_, i) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: _PromoBanner(data: widget.banners[i]),
          ),
        ),
      ),
      const SizedBox(height: Space.x3),
      Row(children: [
        _Perk(icon: AppIcons.gift, label: context.l10n.homePerkFree),
        _Perk(icon: AppIcons.verified, label: context.l10n.homePerkVerified),
        _Perk(icon: AppIcons.shieldCheck, label: context.l10n.homePerkSafe),
      ]),
      const SizedBox(height: Space.x3),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i = 0; i < widget.banners.length; i++)
          AnimatedContainer(
            duration: Motion.of(context, Motion.base),
            curve: Motion.standard,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: i == _page ? 22 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: i == _page ? c.accent : c.border,
              borderRadius: BorderRadius.circular(Radii.pill),
            ),
          ),
      ]),
    ]);
  }
}

/// One promo slide: headline with an accent line, subtitle, a call-to-action
/// pill and an illustration built from the app's icons.
class _PromoBanner extends StatelessWidget {
  const _PromoBanner({required this.data});
  final _BannerData data;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bgTop = dark ? c.surfaceMuted : c.accentSoft;
    final bgBottom = dark ? c.surface : c.primarySoft;

    return Semantics(
      button: true,
      label: '${data.title} ${data.accent}. ${data.sub}',
      child: AppCard(
        onTap: data.onTap,
        padding: EdgeInsets.zero,
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [bgTop, bgBottom],
        ),
        child: Stack(children: [
          // Illustration on the end side.
          PositionedDirectional(
            end: -10,
            bottom: 0,
            child: IgnorePointer(
              child: Image.asset(
                data.image,
                height: 206,
                filterQuality: FilterQuality.medium,
                // Falls back to the icon composition if the asset is missing.
                errorBuilder: (_, _, _) => _BannerArt(icon: data.art, small: data.artSmall),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(Space.x5, Space.x5, 150, Space.x4),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                data.title,
                style: context.text.headlineSmall?.copyWith(fontWeight: FontWeight.w700, height: 1.25),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                data.accent,
                style: context.text.headlineMedium?.copyWith(
                  color: dark ? c.accent : c.primary,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: Space.x1),
              Text(data.sub, style: context.text.bodySmall?.copyWith(color: c.textPrimary), maxLines: 2),
              const Spacer(),
              // Call to action pill.
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: c.brandGradient,
                  borderRadius: BorderRadius.circular(Radii.pill),
                  boxShadow: [
                    BoxShadow(color: c.primary.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 4)),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(Space.x2, Space.x1 + 2, Space.x4, Space.x1 + 2),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: c.onPrimary.withValues(alpha: 0.2)),
                      child: Icon(data.ctaIcon, size: IconSizes.s, color: c.onPrimary),
                    ),
                    const SizedBox(width: Space.x2),
                    Text(data.cta, style: context.text.labelMedium?.copyWith(color: c.onPrimary, fontWeight: FontWeight.w700)),
                  ]),
                ),
              ),
              const SizedBox(height: Space.x2),

            ]),
          ),
        ]),
      ),
    );
  }
}

class _Perk extends StatelessWidget {
  const _Perk({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Expanded(
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icon, size: IconSizes.s, color: c.primary),
        const SizedBox(width: 3),
        Flexible(
          child: Text(
            label,
            style: context.text.labelSmall?.copyWith(color: c.textSecondary, fontWeight: FontWeight.w600),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ]),
    );
  }
}

/// Big gradient disc with the main icon and two floating badges.
class _BannerArt extends StatelessWidget {
  const _BannerArt({required this.icon, required this.small});
  final IconData icon;
  final List<IconData> small;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget badge(IconData i, Color bg, Color fg) => Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: bg,
            shape: BoxShape.circle,
            boxShadow: Shadows.card(Theme.of(context).brightness),
          ),
          child: Icon(i, size: IconSizes.m, color: fg),
        );

    return IgnorePointer(
      child: SizedBox(
        width: 170,
        height: 190,
        child: Stack(children: [
          // Halo
          Positioned(
            left: 0,
            top: 8,
            child: Container(
              width: 170,
              height: 170,
              decoration: BoxDecoration(shape: BoxShape.circle, color: c.surface.withValues(alpha: 0.5)),
            ),
          ),
          // Main disc
          Positioned(
            left: 25,
            top: 33,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: c.brandGradient,
                boxShadow: Shadows.raised(Theme.of(context).brightness),
              ),
              child: Icon(icon, size: 58, color: c.onPrimary),
            ),
          ),
          if (small.isNotEmpty)
            Positioned(left: 4, top: 14, child: badge(small[0], c.accent, const Color(0xFF172B24))),
          if (small.length > 1)
            Positioned(left: 112, top: 138, child: badge(small[1], c.surface, c.primary)),
          // Sparkle
          Positioned(left: 130, top: 16, child: Icon(AppIcons.sparkles, size: 22, color: c.accent)),
        ]),
      ),
    );
  }
}

// ---------------------------------------------------------------- services

class _Service {
  const _Service(this.icon, this.label, this.onTap);
  final IconData icon;
  final String label;
  final VoidCallback onTap;
}

class _ServicesGrid extends StatelessWidget {
  const _ServicesGrid({required this.services});
  final List<_Service> services;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: services.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: Space.x3,
        crossAxisSpacing: Space.x2,
        mainAxisExtent: 98,
      ),
      itemBuilder: (_, i) => _ServiceTile(service: services[i]),
    );
  }
}

class _ServiceTile extends StatelessWidget {
  const _ServiceTile({required this.service});
  final _Service service;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: service.label,
      excludeSemantics: true,
      child: PressScale(
        child: InkWell(
          onTap: service.onTap,
          borderRadius: Radii.cardR,
          child: Column(children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(Radii.card),
                border: Border.all(color: c.border.withValues(alpha: 0.7)),
                boxShadow: Shadows.card(Theme.of(context).brightness),
              ),
              child: Center(
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [c.primarySoft, c.accentSoft],
                    ),
                    borderRadius: BorderRadius.circular(Radii.input),
                  ),
                  child: Icon(service.icon, size: IconSizes.m + 2, color: c.primary),
                ),
              ),
            ),
            const SizedBox(height: Space.x2),
            Text(
              service.label,
              style: context.text.labelSmall?.copyWith(fontWeight: FontWeight.w600, height: 1.25),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ]),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------- action needed

/// The single most urgent thing waiting on the user: a request that needs
/// more information, a medicine ready for pickup (QR receipt), or an accepted
/// donation to drop off. Hidden when there is nothing to do.
class _ActionNeeded extends ConsumerWidget {
  const _ActionNeeded({required this.isDonor});
  final bool isDonor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    (String, String, String, Tone, IconData)? action;
    if (isDonor) {
      final d = (ref.watch(_homeDonationsProvider).value ?? const <Donation>[])
          .where((d) => d.status == DonationStatus.accepted)
          .firstOrNull;
      if (d != null) {
        action = (l.homeActionDropoff, l.homeActionDropoffBody(d.medicineName), '/donations/${d.id}', Tone.primary, AppIcons.packageCheck);
      }
    } else {
      final list = ref.watch(_homeRequestsProvider).value ?? const <MedRequest>[];
      final info = list.where((r) => r.status == RequestStatus.needsInfo).firstOrNull;
      final ready = list.where((r) => r.status == RequestStatus.approved).firstOrNull;
      if (info != null) {
        action = (l.homeActionNeedsInfo, l.homeActionNeedsInfoBody(info.medicineName), '/requests/${info.id}', Tone.warning, AppIcons.alert);
      } else if (ready != null) {
        action = (l.homeActionReady, l.homeActionReadyBody(ready.medicineName), '/requests/${ready.id}', Tone.success, AppIcons.qr);
      }
    }
    if (action == null) return const SizedBox.shrink();
    final (title, body, route, tone, icon) = action;
    final t = toneColors(context, tone);
    return Padding(
      padding: const EdgeInsets.only(top: Space.x4),
      child: Semantics(
        button: true,
        label: '$title. $body',
        excludeSemantics: true,
        child: AppCard(
          onTap: () => context.push(route),
          color: t.bg,
          child: Row(children: [
            IconTile(icon: icon, tone: tone, size: 40),
            const SizedBox(width: Space.x3),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: context.text.titleSmall?.copyWith(color: t.fg)),
                const SizedBox(height: 2),
                Text(body, style: context.text.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis),
              ]),
            ),
            Icon(Directionality.of(context) == TextDirection.rtl ? Icons.chevron_left : Icons.chevron_right, color: t.fg),
          ]),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------- live lists

class _LatestRequests extends ConsumerWidget {
  const _LatestRequests({required this.onSeeAll});
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(_homeRequestsProvider).value ?? const [];
    if (items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.section),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SectionHeader(title: context.l10n.homeLatestUpdates, action: context.l10n.commonSeeAll, onAction: onSeeAll),
        for (final r in items.take(2)) ...[
          RequestCard(request: r, onTap: () => context.push('/requests/${r.id}')),
          const SizedBox(height: Space.gap),
        ],
      ]),
    );
  }
}

class _LatestDonations extends ConsumerWidget {
  const _LatestDonations({required this.onSeeAll});
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(_homeDonationsProvider).value ?? const [];
    if (items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.section),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SectionHeader(title: context.l10n.homeLatestUpdates, action: context.l10n.commonSeeAll, onAction: onSeeAll),
        for (final d in items.take(2)) ...[
          DonationCard(donation: d, onTap: () => context.push('/donations/${d.id}')),
          const SizedBox(height: Space.gap),
        ],
      ]),
    );
  }
}

/// The campaign ending soonest, if one is running.
class _CampaignTeaser extends ConsumerWidget {
  const _CampaignTeaser();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gov = ref.watch(currentUserProvider).value?.governorate ?? '';
    final list = ref.watch(runningCampaignsProvider(gov)).value ?? const [];
    if (list.isEmpty) return const SizedBox.shrink();
    final k = list.first;
    final l = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(top: Space.x4),
      child: AppCard(
        onTap: () => context.push('/campaigns'),
        color: context.colors.accentSoft,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const IconTile(icon: AppIcons.target, tone: Tone.warning, size: 36),
            const SizedBox(width: Space.x2),
            Expanded(child: Text(k.title, style: context.text.titleSmall)),
            Text(l.campaignDaysLeft(k.daysLeft), style: context.text.labelSmall),
          ]),
          const SizedBox(height: Space.x2),
          ClipRRect(
            borderRadius: Radii.smallR,
            child: LinearProgressIndicator(value: k.progress, minHeight: 8, backgroundColor: context.colors.surface),
          ),
          const SizedBox(height: Space.x1),
          Text(l.campaignProgress('${k.boxesCollected}', '${k.targetBoxes}'), style: context.text.labelSmall),
        ]),
      ),
    );
  }
}
