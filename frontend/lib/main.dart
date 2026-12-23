import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/order_provider.dart';
import 'providers/store_provider.dart';
import 'screens/main_shell.dart';
import 'services/api_client.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BlackMarketApp());
}

class BlackMarketApp extends StatelessWidget {
  final ApiClient? apiClientOverride;

  const BlackMarketApp({super.key, this.apiClientOverride});

  @override
  Widget build(BuildContext context) {
    final apiClient = apiClientOverride ?? ApiClient();

    const bgColor = Color(0xFF0B0B0F);
    const surfaceColor = Color(0xFF16161E);
    const primaryAmber = Color(0xFFF5A623);
    const secondaryEmerald = Color(0xFF22C55E);

    final baseScheme = ColorScheme.fromSeed(
      seedColor: primaryAmber,
      brightness: Brightness.dark,
      primary: primaryAmber,
      secondary: secondaryEmerald,
      surface: surfaceColor,
    );

    return MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: apiClient),
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(apiClient: apiClient),
        ),
        ChangeNotifierProvider<StoreProvider>(
          create: (_) => StoreProvider(apiClient: apiClient),
        ),
        ChangeNotifierProvider<CartProvider>(
          create: (_) => CartProvider(apiClient: apiClient),
        ),
        ChangeNotifierProvider<OrderProvider>(
          create: (_) => OrderProvider(apiClient: apiClient),
        ),
      ],
      child: MaterialApp(
        title: 'BLACKMARKET',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          colorScheme: baseScheme,
          scaffoldBackgroundColor: bgColor,
          appBarTheme: const AppBarTheme(
            backgroundColor: bgColor,
            foregroundColor: Colors.white,
            elevation: 0,
            surfaceTintColor: Colors.transparent,
          ),
          cardTheme: CardThemeData(
            color: surfaceColor,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: Colors.white10),
            ),
          ),
          dialogTheme: DialogThemeData(
            backgroundColor: const Color(0xFF181822),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: const Color(0xFF1A1A24),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Colors.white12),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Colors.white12),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: primaryAmber, width: 1.4),
            ),
          ),
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
              backgroundColor: primaryAmber,
              foregroundColor: bgColor,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
              textStyle: const TextStyle(fontWeight: FontWeight.w800),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          chipTheme: ChipThemeData(
            backgroundColor: const Color(0xFF1A1A24),
            selectedColor: primaryAmber.withValues(alpha: 0.22),
            side: const BorderSide(color: Colors.white12),
            labelStyle: const TextStyle(color: Colors.white),
            secondaryLabelStyle: const TextStyle(
              color: primaryAmber,
              fontWeight: FontWeight.w700,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          navigationBarTheme: NavigationBarThemeData(
            backgroundColor: const Color(0xFF111118),
            indicatorColor: primaryAmber.withValues(alpha: 0.22),
            labelTextStyle: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return const TextStyle(
                  color: primaryAmber,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                );
              }
              return const TextStyle(color: Colors.white60, fontSize: 12);
            }),
            iconTheme: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return const IconThemeData(color: primaryAmber);
              }
              return const IconThemeData(color: Colors.white60);
            }),
          ),
          snackBarTheme: const SnackBarThemeData(
            behavior: SnackBarBehavior.floating,
            backgroundColor: Color(0xFF20202C),
            contentTextStyle: TextStyle(color: Colors.white),
          ),
        ),
        home: const MainShell(),
      ),
    );
  }
}
