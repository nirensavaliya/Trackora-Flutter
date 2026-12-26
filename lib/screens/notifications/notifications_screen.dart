import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_loader.dart';
import 'package:trackora/core/widgets/workforce_app_bar.dart';
import 'package:trackora/data/models/notification_model.dart';
import 'package:trackora/screens/notifications/providers/notification_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<NotificationProvider>().load();
    });
  }

  void _toast(String message, {bool error = false}) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: error ? Colors.red.shade700 : AppColors.appColor,
      textColor: Colors.white,
    );
  }

  Future<void> _open(AppNotification item) async {
    if (item.isRead) return;
    final error = await context.read<NotificationProvider>().markRead(item.id);
    if (!mounted) return;
    if (error != null) _toast(error, error: true);
  }

  Future<void> _markAll() async {
    final error = await context.read<NotificationProvider>().markAllRead();
    if (!mounted) return;
    if (error != null) {
      _toast(error, error: true);
    } else {
      _toast('All notifications marked as read');
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NotificationProvider>();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: AppColors.scaffoldBg,
        appBar: WorkforceAppBar(
          title: 'Notifications',
          showAction: provider.unreadCount > 0,
          actionLabel: provider.isMarking ? 'Updating...' : 'Mark all read',
          onTap: provider.unreadCount > 0 && !provider.isMarking
              ? _markAll
              : null,
        ),
        body: Stack(
          children: [
            RefreshIndicator(
              color: AppColors.appColor,
              onRefresh: provider.load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: [
                  if (provider.errorMessage != null)
                    _EmptyState(
                      text: provider.errorMessage!,
                      actionLabel: 'Retry',
                      onAction: provider.load,
                    )
                  else if (provider.items.isEmpty && !provider.isLoading)
                    const _EmptyState(text: 'No notifications yet')
                  else
                    for (final item in provider.items)
                      _NotificationCard(item: item, onTap: () => _open(item)),
                ],
              ),
            ),
            if (provider.isLoading) const AppLoaderOverlay(),
          ],
        ),
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.item, required this.onTap});

  final AppNotification item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final unread = !item.isRead;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: unread ? const Color(0xFFF2FAF8) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: unread
                    ? const Color(0xFFC5E4DE)
                    : const Color(0xFFE8EEED),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: unread
                        ? const Color(0xFFD8EEEA)
                        : const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.notifications_none_rounded,
                    size: 18,
                    color: unread
                        ? AppColors.appColor
                        : const Color(0xFF6B7280),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: FontFamily.poppinsBold,
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF1F2A30),
                              ),
                            ),
                          ),
                          if (unread)
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Color(0xFF16C79A),
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                      if (item.body.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          item.body,
                          style: TextStyle(
                            fontFamily: FontFamily.poppinsMedium,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF6B7280),
                          ),
                        ),
                      ],
                      if (item.timeLabel.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          item.timeLabel,
                          style: TextStyle(
                            fontFamily: FontFamily.poppinsSemiBold,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF9CA3AF),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.text, this.actionLabel, this.onAction});

  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 80),
      child: Column(
        children: [
          const Icon(
            Icons.notifications_none_rounded,
            size: 36,
            color: Color(0xFF9CA3AF),
          ),
          const SizedBox(height: 12),
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: FontFamily.poppinsSemiBold,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF6B7280),
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 8),
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}
