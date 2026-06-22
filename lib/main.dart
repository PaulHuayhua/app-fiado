import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:io';

import 'providers/clientes_provider.dart';
import 'providers/pedidos_provider.dart';
import 'providers/pagos_provider.dart';
import 'providers/configuracion_provider.dart';

import 'screens/home_screen.dart';
import 'screens/clientes_screen.dart';
import 'screens/cliente_detalle_screen.dart';
import 'screens/nuevo_pedido_screen.dart';
import 'screens/registrar_pago_screen.dart';
import 'screens/reportes_screen.dart';
import 'screens/configuracion_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializar sqflite_common_ffi en Windows y Linux (no móvil)
  if (Platform.isWindows || Platform.isLinux) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  // Inicializar datos de localización para español (Perú)
  await initializeDateFormatting('es_PE', null);
  runApp(const BodegaFiadoApp());
}

// ── Router ────────────────────────────────────────────────────────────────────

final _router = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (_, __) => const HomeScreen(),
    ),
    GoRoute(
      path: '/clientes',
      builder: (_, __) => const ClientesScreen(),
    ),
    GoRoute(
      path: '/clientes/:id',
      builder: (_, state) {
        final id = int.parse(state.pathParameters['id']!);
        return ClienteDetalleScreen(clienteId: id);
      },
    ),
    GoRoute(
      path: '/clientes/:id/pedido',
      builder: (_, state) {
        final id = int.parse(state.pathParameters['id']!);
        return NuevoPedidoScreen(clienteId: id);
      },
    ),
    GoRoute(
      path: '/clientes/:id/pago',
      builder: (_, state) {
        final id = int.parse(state.pathParameters['id']!);
        final monto = state.uri.queryParameters['monto'] != null
            ? double.tryParse(state.uri.queryParameters['monto']!)
            : null;
        final nota = state.uri.queryParameters['nota'];
        return RegistrarPagoScreen(
          clienteId: id,
          montoInicial: monto,
          notaInicial: nota,
        );
      },
    ),
    GoRoute(
      path: '/reportes',
      builder: (_, __) => const ReportesScreen(),
    ),
    GoRoute(
      path: '/configuracion',
      builder: (_, __) => const ConfiguracionScreen(),
    ),
  ],
);

// ── App ───────────────────────────────────────────────────────────────────────

class BodegaFiadoApp extends StatelessWidget {
  const BodegaFiadoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ClientesProvider()),
        ChangeNotifierProvider(create: (_) => PedidosProvider()),
        ChangeNotifierProvider(create: (_) => PagosProvider()),
        ChangeNotifierProvider(create: (_) => ConfiguracionProvider()),
      ],
      child: MaterialApp.router(
        title: 'Bodega Fiado',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.black,
            brightness: Brightness.light,
          ),
          scaffoldBackgroundColor: const Color(0xFFF9FAFB),
          textTheme: GoogleFonts.nunitoTextTheme(),
          appBarTheme: const AppBarTheme(
            backgroundColor: Color(0xFF111827),
            foregroundColor: Colors.white,
            elevation: 0,
            centerTitle: false,
          ),
          floatingActionButtonTheme: const FloatingActionButtonThemeData(
            backgroundColor: Color(0xFF111827),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(16)),
            ),
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF111827),
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              textStyle: GoogleFonts.nunito(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF111827),
              minimumSize: const Size(double.infinity, 52),
              side: const BorderSide(color: Color(0xFF111827), width: 1.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              textStyle: GoogleFonts.nunito(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF111827), width: 2),
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            labelStyle: GoogleFonts.nunito(fontSize: 14, color: Colors.grey[600]),
          ),
          cardTheme: const CardThemeData(
            color: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(16)),
              side: BorderSide(color: Color(0xFFE5E7EB), width: 1),
            ),
            margin: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          ),
        ),
        routerConfig: _router,
        locale: const Locale('es', 'PE'),
        supportedLocales: const [
          Locale('es', 'PE'),
          Locale('es'),
          Locale('en'),
        ],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
      ),
    );
  }
}
