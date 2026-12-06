import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../theme/app_theme.dart';
import 'unitransit_logo.dart';

class UniTransitTopBar extends StatelessWidget {
  final bool showHomePill;
  final bool isHomeActive;
  final VoidCallback? onHomeTap;

  const UniTransitTopBar({
    super.key,
    this.showHomePill = true,
    this.isHomeActive = false,
    this.onHomeTap,
  });

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: AppColors.background,
      child: Row(
        children: [
          GestureDetector(
            onTap: onHomeTap,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const UniTransitLogo(size: 38),
                const SizedBox(width: 10),
                Text(
                  state.tr('appName'),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          if (showHomePill) ...[
            InkWell(
              onTap: onHomeTap,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color:
                      isHomeActive ? AppColors.primaryGreen : AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isHomeActive
                        ? AppColors.primaryGreen
                        : AppColors.border,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.home_rounded,
                      size: 16,
                      color: isHomeActive ? Colors.white : AppColors.textDark,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      state.tr('home'),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: isHomeActive ? Colors.white : AppColors.textDark,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          InkWell(
            onTap: () => state.toggleLanguage(),
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.language,
                    size: 16,
                    color: AppColors.textDark,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    state.isUrdu ? 'EN | اردو' : 'EN | اردو',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
