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
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/states.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key, this.standalone = false});
  final bool standalone;

  void _open(BuildContext context, WidgetRef ref, AppNotification n) {
    if (!n.read) ref.read(notificationRepoProvider).markRead(n.id).ignore();
    final role = ref.read(currentUserProvider).value?.role;
    final staff = role != null && (role.isStaff || role == UserRole.admin);
    final route = notificationRoute(n, staff);
    if (route != null) context.push(route);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final items = ref.watch(myNotificationsProvider);
    final hasUnread = ref.watch(unreadCountProvider) > 0;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.notificationsTitle),
        automaticallyImplyLeading: standalone,
        actions: [
          if (hasUnread)
            IconButton(
              tooltip: l.notificationsMarkAllRead,
              icon: const Icon(AppIcons.success),
              onPressed: () => ref.read(notificationRepoProvider).markAllRead(items.value ?? const []),
            ),
        ],
      ),
      body: AsyncView(
        value: items,
        onRetry: () => ref.invalidate(myNotificationsProvider),
        data: (list) => list.isEmpty
            ? EmptyState(icon: AppIcons.bell, title: l.notificationsEmpty, body: l.notificationsEmptyBody)
            : ListView.separated(
                padding: const EdgeInsets.all(Space.screen),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: Space.gap),
                itemBuilder: (_, i) {
                  final n = list[i];
                  return AppCard(
                    onTap: () => _open(context, ref, n),
                    color: n.read ? null : c.primarySoft.withValues(alpha: 0.6),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      IconTile(
                        icon: switch (n.refType) {
                          'donation' => AppIcons.packageCheck,
                          'feedback' => AppIcons.message,
                          'account' => AppIcons.user,
                          _ => AppIcons.file,
                        },
                        size: 40,
                      ),
                      const SizedBox(width: Space.x3),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(n.title, style: context.text.titleSmall),
                          if (n.body.isNotEmpty) Text(n.body, style: context.text.bodyMedium),
                          Text(formatDate(context, n.createdAt), style: context.text.bodySmall),
                        ]),
                      ),
                      if (!n.read)
                        Container(
                          width: 10,
                          height: 10,
                          margin: const EdgeInsets.only(top: Space.x2),
                          decoration: BoxDecoration(color: c.primary, shape: BoxShape.circle),
                        ),
                    ]),
                  );
                },
              ),
      ),
    );
  }
}
