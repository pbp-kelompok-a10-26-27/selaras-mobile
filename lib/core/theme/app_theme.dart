import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import 'app_fonts.dart';

import 'package:flutter/services.dart';

/// The SELARAS design system as a Material 3 theme. Plain Material widgets pick
/// up the same colours, shapes and sizes as the `App*` components, so screens
/// should not restyle them.
class AppTheme {
  static const ColorScheme _scheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.secondary700,
    onPrimary: AppColors.neutral50,
    primaryContainer: AppColors.primary200,
    onPrimaryContainer: AppColors.secondary900,
    secondary: AppColors.primary700,
    onSecondary: AppColors.neutral50,
    secondaryContainer: AppColors.primary200,
    onSecondaryContainer: AppColors.secondary900,
    tertiary: AppColors.tertiary800,
    onTertiary: AppColors.neutral50,
    tertiaryContainer: AppColors.tertiary200,
    onTertiaryContainer: AppColors.tertiary900,
    error: AppColors.tertiary900,
    onError: AppColors.neutral50,
    errorContainer: AppColors.tertiary200,
    onErrorContainer: AppColors.tertiary900,
    surface: AppColors.neutral50,
    onSurface: AppColors.foreground,
    onSurfaceVariant: AppColors.neutral900,
    surfaceContainerLowest: AppColors.neutral50,
    surfaceContainerLow: AppColors.neutral50,
    surfaceContainer: AppColors.primary50,
    surfaceContainerHigh: AppColors.primary100,
    surfaceContainerHighest: AppColors.primary200,
    surfaceTint: Colors.transparent,
    outline: AppColors.neutral700,
    outlineVariant: AppColors.neutral400,
  );

  static const TextStyle _buttonText = TextStyle(
    fontFamily: AppFonts.sans,
    fontSize: 14,
    fontWeight: FontWeight.w700,
  );

  // Width stays natural: an infinite minimum would break buttons in a row
  static const Size _buttonSize = Size(64, 48);
  static const EdgeInsets _buttonPadding = EdgeInsets.symmetric(
    horizontal: 20,
    vertical: 12,
  );

  static OutlineInputBorder _inputBorder(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
      );

  static RoundedRectangleBorder _rounded(
    double radius, [
    BorderSide side = BorderSide.none,
  ]) => RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(radius),
    side: side,
  );

  static ThemeData get lightTheme {
    const border = BorderSide(color: AppColors.neutral400);

    return ThemeData(
      useMaterial3: true,
      fontFamily: AppFonts.sans,
      colorScheme: _scheme,
      scaffoldBackgroundColor: AppColors.neutralSurface,
      // A plain bar on the page: a back arrow and the title, no coloured band
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.neutralSurface,
        foregroundColor: AppColors.secondary900,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        titleTextStyle: TextStyle(
          fontFamily: AppFonts.sans,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.secondary900,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: AppColors.neutral50,
        clipBehavior: Clip.antiAlias,
        shape: _rounded(18, border),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: _buttonSize,
          padding: _buttonPadding,
          shape: const StadiumBorder(),
          textStyle: _buttonText,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.secondary700,
          foregroundColor: AppColors.neutral50,
          minimumSize: _buttonSize,
          padding: _buttonPadding,
          shape: const StadiumBorder(),
          textStyle: _buttonText,
          elevation: 1,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.secondary800,
          side: const BorderSide(color: AppColors.neutral500),
          minimumSize: _buttonSize,
          padding: _buttonPadding,
          shape: const StadiumBorder(),
          textStyle: _buttonText,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.secondary600,
          minimumSize: _buttonSize,
          shape: const StadiumBorder(),
          textStyle: _buttonText,
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.secondary700,
        foregroundColor: AppColors.neutral50,
        shape: StadiumBorder(),
        extendedTextStyle: _buttonText,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.neutral50,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 16,
        ),
        border: _inputBorder(AppColors.neutral400),
        enabledBorder: _inputBorder(AppColors.neutral400),
        disabledBorder: _inputBorder(AppColors.neutral400),
        focusedBorder: _inputBorder(AppColors.secondary600, 1.8),
        errorBorder: _inputBorder(AppColors.tertiary600),
        focusedErrorBorder: _inputBorder(AppColors.tertiary700, 1.8),
        labelStyle: const TextStyle(fontSize: 14, color: AppColors.neutral800),
        hintStyle: const TextStyle(fontSize: 14, color: AppColors.neutral800),
        errorStyle: const TextStyle(fontSize: 12, color: AppColors.tertiary800),
        errorMaxLines: 4,
        helperMaxLines: 3,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.neutral50,
        selectedColor: AppColors.primary200,
        side: const BorderSide(color: AppColors.neutral500),
        shape: const StadiumBorder(),
        labelStyle: const TextStyle(
          fontFamily: AppFonts.sans,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.secondary800,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.neutral50,
        shape: _rounded(24),
        titleTextStyle: const TextStyle(
          fontFamily: AppFonts.sans,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.secondary900,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.neutral50,
        modalBackgroundColor: AppColors.neutral50,
        constraints: BoxConstraints(maxWidth: 560),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.neutral50,
        shape: _rounded(14, border),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.neutral400),
      listTileTheme: const ListTileThemeData(
        iconColor: AppColors.secondary600,
        selectedColor: AppColors.secondary900,
        selectedTileColor: AppColors.primary200,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.secondary600,
        linearTrackColor: AppColors.neutral400,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: _rounded(14),
      ),
    );
  }
}
