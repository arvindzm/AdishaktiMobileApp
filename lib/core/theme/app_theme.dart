import 'package:material_ui/material_ui.dart';

/// One Adi Shakti brand palette for the whole app (maroon + gold).
class AppColors {
  static const maroon = Color(0xFF6B0F1A);
  static const deepMaroon = Color(0xFF3A0A10);
  static const wine = Color(0xFF8B1A2B);
  static const gold = Color(0xFFC9A24A);
  static const goldDark = Color(0xFF9C7A2E);
  static const goldLight = Color(0xFFF3E3B5);
  static const goldSoft = Color(0xFFFBF3E4);
  static const cream = Color(0xFFFFFCF7);
  static const page = Color(0xFFFAF6F0);
  static const text = Color(0xFF2B1D1F);
  static const muted = Color(0xFF7D6E6A);
  static const line = Color(0xFFECE3D8);
  static const green = Color(0xFF2F7D52);
  static const blue = Color(0xFF3F5E78);
  static const orange = Color(0xFFB7832F);
  static const red = Color(0xFFB4232C);

  static const heroGradient = LinearGradient(colors: [wine, maroon, deepMaroon], begin: Alignment.topLeft, end: Alignment.bottomRight);
}

class AppTheme {
  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.maroon,
      primary: AppColors.maroon,
      onPrimary: Colors.white,
      primaryContainer: AppColors.goldSoft,
      onPrimaryContainer: AppColors.deepMaroon,
      secondary: AppColors.gold,
      onSecondary: AppColors.deepMaroon,
      secondaryContainer: AppColors.goldLight,
      onSecondaryContainer: AppColors.deepMaroon,
      tertiary: AppColors.goldDark,
      error: AppColors.red,
      surface: Colors.white,
      onSurface: AppColors.text,
      onSurfaceVariant: AppColors.muted,
      outline: const Color(0xFFD9CEC6),
      outlineVariant: AppColors.line,
      surfaceTint: Colors.transparent,
      brightness: Brightness.light,
    );

    final round14 = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.page,
      canvasColor: AppColors.page,
      dividerColor: AppColors.line,
      dividerTheme: const DividerThemeData(color: AppColors.line, thickness: 1, space: 1),
      splashColor: AppColors.gold.withValues(alpha: 0.12),
      highlightColor: AppColors.gold.withValues(alpha: 0.06),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.deepMaroon,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 1,
        shadowColor: Color(0x223A0A10),
        centerTitle: false,
        iconTheme: IconThemeData(color: AppColors.maroon),
        titleTextStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.deepMaroon),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shadowColor: const Color(0x143A0A10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: AppColors.line)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.cream,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        prefixIconColor: AppColors.maroon,
        suffixIconColor: AppColors.muted,
        labelStyle: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600),
        floatingLabelStyle: const TextStyle(color: AppColors.maroon, fontWeight: FontWeight.w800),
        hintStyle: const TextStyle(color: Color(0xFFB8ABA5)),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.line)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.line)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.gold, width: 1.6)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.red)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.maroon,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 48),
          shape: round14,
          textStyle: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.maroon,
          foregroundColor: Colors.white,
          elevation: 2,
          shadowColor: AppColors.maroon.withValues(alpha: 0.35),
          minimumSize: const Size(0, 40),
          shape: round14,
          textStyle: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.maroon,
          side: const BorderSide(color: AppColors.gold),
          minimumSize: const Size(0, 40),
          shape: round14,
          textStyle: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.maroon, textStyle: const TextStyle(fontWeight: FontWeight.w800)),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.maroon,
        foregroundColor: AppColors.goldLight,
        elevation: 4,
        shape: StadiumBorder(side: BorderSide(color: AppColors.gold)),
      ),
      chipTheme: const ChipThemeData(
        backgroundColor: Colors.white,
        selectedColor: AppColors.maroon,
        secondarySelectedColor: AppColors.maroon,
        side: BorderSide(color: AppColors.line),
        shape: StadiumBorder(),
        labelStyle: TextStyle(fontWeight: FontWeight.w700, color: AppColors.text),
        secondaryLabelStyle: TextStyle(fontWeight: FontWeight.w800, color: Colors.white),
        checkmarkColor: AppColors.goldLight,
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: AppColors.maroon,
        unselectedLabelColor: AppColors.muted,
        indicatorColor: AppColors.gold,
        dividerColor: AppColors.line,
        labelStyle: TextStyle(fontWeight: FontWeight.w900),
        unselectedLabelStyle: TextStyle(fontWeight: FontWeight.w700),
        indicator: UnderlineTabIndicator(borderSide: BorderSide(color: AppColors.gold, width: 3)),
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: AppColors.maroon,
        titleTextStyle: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.text),
        subtitleTextStyle: TextStyle(fontSize: 12, color: AppColors.muted),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: const BorderSide(color: AppColors.line)),
        titleTextStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.deepMaroon),
        contentTextStyle: const TextStyle(fontSize: 14, color: AppColors.text),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.deepMaroon,
        contentTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
        actionTextColor: AppColors.gold,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dataTableTheme: DataTableThemeData(
        headingRowColor: WidgetStateProperty.all(AppColors.goldSoft),
        headingTextStyle: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.goldDark, fontSize: 12),
        dataTextStyle: const TextStyle(color: AppColors.text, fontSize: 12.5, fontWeight: FontWeight.w600),
        dividerThickness: 0.6,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.maroon, linearTrackColor: AppColors.goldSoft),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.maroon : null),
        checkColor: WidgetStateProperty.all(Colors.white),
      ),
      radioTheme: RadioThemeData(fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.maroon : AppColors.muted)),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : null),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.maroon : null),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: AppColors.line)),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: AppColors.maroon,
        headerForegroundColor: Colors.white,
        todayBorder: const BorderSide(color: AppColors.gold),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: AppColors.goldLight,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      expansionTileTheme: const ExpansionTileThemeData(iconColor: AppColors.maroon, collapsedIconColor: AppColors.maroon, textColor: AppColors.maroon),
    );
  }
}
