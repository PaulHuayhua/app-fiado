import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/clientes_provider.dart';
import '../providers/pagos_provider.dart';
import '../providers/configuracion_provider.dart';
import '../database/database_helper.dart';
import '../widgets/cliente_card.dart';
import '../widgets/yape_pendiente_card.dart';
import '../widgets/empty_state.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _db = DatabaseHelper();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _cargar());
  }

  Future<void> _cargar() async {
    final cp = context.read<ClientesProvider>();
    final pp = context.read<PagosProvider>();
    final cfg = context.read<ConfiguracionProvider>();
    await Future.wait([cp.cargar(), pp.cargarYapesPendientes(), cfg.cargar()]);
  }

  @override
  Widget build(BuildContext context) {
    final clientesP = context.watch<ClientesProvider>();
    final pagosP = context.watch<PagosProvider>();
    final cfgP = context.watch<ConfiguracionProvider>();

    // Clientes con deuda > 0, ordenados de mayor a menor
    final conDeuda = clientesP.clientes
        .where((c) => (clientesP.deudas[c.id] ?? 0) > 0)
        .toList()
      ..sort((a, b) => (clientesP.deudas[b.id] ?? 0)
          .compareTo(clientesP.deudas[a.id] ?? 0));

    final yapes = pagosP.yapesPendientes;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          cfgP.nombreBodega,
          style: GoogleFonts.nunito(
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.bar_chart),
            tooltip: 'Reportes',
            onPressed: () => context.push('/reportes'),
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Configuración',
            onPressed: () => context.push('/configuracion'),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _cargar,
        child: ListView(
          children: [
            const SizedBox(height: 16),

            // ── Sección: Deudas activas ──────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                'DEUDAS ACTIVAS',
                style: GoogleFonts.nunito(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  color: Colors.grey[600],
                ),
              ),
            ),

            if (conDeuda.isEmpty)
              const EmptyState(
                icon: Icons.check_circle_outline,
                title: 'Todo cobrado por hoy',
                subtitle: 'Ningún cliente tiene deuda pendiente',
                iconColor: Color(0xFF166534),
              )
            else
              ...conDeuda.map((cliente) {
                final deuda = clientesP.deudas[cliente.id] ?? 0;
                return FutureBuilder<DateTime?>(
                  future: _db.obtenerFechaPedidoMasAntiguo(cliente.id!),
                  builder: (context, snap) {
                    final fechaAntigua = snap.data;
                    int? diasSinPagar;
                    if (fechaAntigua != null) {
                      diasSinPagar =
                          DateTime.now().difference(fechaAntigua).inDays;
                    }

                    return ClienteCard(
                      cliente: cliente,
                      deuda: deuda,
                      diasSinPagar: diasSinPagar,
                      diasAlerta: cfgP.diasAlertaDeuda,
                      onTap: () => context.push('/clientes/${cliente.id}'),
                    );
                  },
                );
              }),

            if (yapes.isNotEmpty) ...[
              const SizedBox(height: 24),

              // ── Sección: Yapes pendientes ────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Row(
                  children: [
                    const Icon(
                      Icons.account_balance_wallet,
                      size: 16,
                      color: Color(0xFF4A148C),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'YAPES PENDIENTES',
                      style: GoogleFonts.nunito(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),

              ...yapes.map((y) => YapePendienteCard(
                    data: y,
                    onVerCliente: () =>
                        context.push('/clientes/${y['cliente_id']}'),
                    onConfirmar: () async {
                      await context
                          .read<PagosProvider>()
                          .confirmarYape(y['id'] as int);
                      await context.read<ClientesProvider>().refrescarDeudas();
                    },
                  )),
            ],

            const SizedBox(height: 100),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/clientes'),
        icon: const Icon(Icons.add),
        label: Text(
          'Nuevo pedido',
          style: GoogleFonts.nunito(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
