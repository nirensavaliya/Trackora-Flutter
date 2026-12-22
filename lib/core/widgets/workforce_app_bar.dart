import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:trackora/core/constants/app_colors.dart';

class WorkforceAppBar extends StatelessWidget implements PreferredSizeWidget {
  const WorkforceAppBar({
    super.key,
    required this.title,
    required this.onTap,
    this.actionLabel = '',
    this.showAction = true,
    this.decorated = true,
  });

  final String title;
  final VoidCallback? onTap;
  final String actionLabel;
  final bool showAction;
  final bool decorated;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    // decorated: teal header, warna simple white header
    final foreground = decorated ? Colors.white : AppColors.title;

    return AppBar(
      backgroundColor: decorated ? Colors.transparent : Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      automaticallyImplyLeading: false,
      toolbarHeight: preferredSize.height,
      titleSpacing: 12,
      leadingWidth: 56,
      flexibleSpace: decorated ? const _TealAppBarBackground() : null,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness:
        decorated ? Brightness.light : Brightness.dark,
        statusBarBrightness: decorated ? Brightness.dark : Brightness.light,
      ),
      leading: Padding(
        padding: const EdgeInsets.only(left: 16),
        child: Center(
          child: Material(
            color: foreground.withValues(alpha: decorated ? 0.16 : 0.06),
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => Navigator.of(context).pop(),
              child: SizedBox(
                width: 40,
                height: 40,
                child: Icon(Icons.arrow_back_ios_new_rounded,
                    size: 18, color: foreground),
              ),
            ),
          ),
        ),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.manrope(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: foreground,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Trackora Workforce',
            style: GoogleFonts.manrope(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: decorated
                  ? Colors.white.withValues(alpha: 0.75)
                  : AppColors.appColor,
            ),
          ),
        ],
      ),
      actions: showAction
          ? [
        Center(
          child: Opacity(
            opacity: onTap == null ? 0.5 : 1,
            child: GestureDetector(
              onTap: onTap,
              child: Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: decorated ? Colors.white : AppColors.appColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.add_rounded,
                        size: 18,
                        color: decorated
                            ? AppColors.appColor
                            : Colors.white),
                    const SizedBox(width: 4),
                    Text(
                      actionLabel,
                      style: GoogleFonts.manrope(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: decorated
                            ? AppColors.appColor
                            : Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
      ]
          : null,
    );
  }
}

class _TealAppBarBackground extends StatelessWidget {
  const _TealAppBarBackground();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(22)),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.appColor,
              Color.lerp(AppColors.appColor, Colors.black, 0.25)!,
            ],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              top: -40,
              right: -30,
              child: Container(
                width: 130,
                height: 130,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}