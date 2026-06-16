import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:google_fonts/google_fonts.dart';
import '../database/database_helper.dart';
import '../models/cliente.dart';
import '../widgets/empty_state.dart';
import '../services/pdf_service.dart';
import '../providers/configuracion_provider.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

class ReportesScreen extends StatefulWidget {
  const ReportesScreen({super.key});

  @override
  State<ReportesScreen> createState() => _ReportesScreenState();
}

class _ReportesScreenState extends State<ReportesScreen> {
  final _db = DatabaseHelper();
  DateTime _fecha = DateTime.now();
  Map<String, dynamic>? _resumen;
  double _totalDeudas = 0;
  bool _cargando = false;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() => _cargando = true);
    final fechaStr = DateFormat('yyyy-MM-dd').format(_fecha);
    final resumen = await _db.obtenerResumenDia(fechaStr);
    final deudas = await _db.obtenerDeudasTodos();
    final totalDeudas = deudas.values.fold(0.0, (sum, deuda) => sum + deuda);
    if (mounted) {
      setState(() {
        _resumen = resumen;
        _totalDeudas = totalDeudas;
        _cargando = false;
      });
    }
  }

  Future<void> _seleccionarFecha() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _fecha,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      locale: const Locale('es', 'PE'),
    );
    if (picked != null) {
      setState(() => _fecha = picked);
      await _cargar();
    }
  }

  void _cambiarDia(int dias) {
    setState(() => _fecha = _fecha.add(Duration(days: dias)));
    _cargar();
  }

  Future<void> _generarReporteGeneral() async {
    try {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              ),
              const SizedBox(width: 12),
              const Text('Generando reporte general...'),
            ],
          ),
          duration: const Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
        ),
      );

      final cfgP = context.read<ConfiguracionProvider>();
      
      // Obtener todos los clientes con deuda
      final deudas = await _db.obtenerDeudasTodos();
      final Map<int, Cliente> clientes = {};
      
      for (final clienteId in deudas.keys) {
        final cliente = await _db.obtenerClientePorId(clienteId);
        if (cliente != null) {
          clientes[clienteId] = cliente;
        }
      }
      
      final totalDeudas = deudas.values.fold(0.0, (sum, deuda) => sum + deuda);

      final file = await PdfService.generarReporteGeneral(
        clientes: clientes,
        deudas: deudas,
        nombreBodega: cfgP.nombreBodega,
        totalDeudas: totalDeudas,
        resumenDia: _resumen ?? {},
      );

      if (mounted) {
        await Share.shareXFiles(
          [XFile(file.path)],
          subject: 'Reporte General - ${cfgP.nombreBodega}',
          text: 'Reporte general de deudas - ${cfgP.nombreBodega}',
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al generar reporte: $e'),
            backgroundColor: const Color(0xFFDC2626),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  String _generarTextoResumen() {
    if (_resumen == null) return '';
    final fmt = NumberFormat.currency(locale: 'es_PE', symbol: 'S/ ', decimalDigits: 2);
    final dateFmt = DateFormat('dd/MM/yyyy', 'es_PE');
    final sb = StringBuffer();
    sb.writeln('📊 Reporte del ${dateFmt.format(_fecha)}');
    sb.writeln('═══════════════════════════');
    sb.writeln('🔴 Total en deuda: ${fmt.format(_totalDeudas)}');
    sb.writeln('');
    sb.writeln('💸 Fiado hoy:    ${fmt.format(_resumen!['total_fiado'])}');
    sb.writeln('✅ Cobrado hoy:  ${fmt.format(_resumen!['total_cobrado'])}');
    sb.writeln('⏳ Yapes pendientes hoy: ${fmt.format(_resumen!['yape_pendiente'])}');
    sb.writeln('');

    final pedidos = _resumen!['pedidos'] as List;
    if (pedidos.isNotEmpty) {
      sb.writeln('📦 Pedidos:');
      for (final p in pedidos) {
        sb.writeln('  • ${p['cliente_nombre']}: ${fmt.format(p['total'])}');
      }
    }

    final pagos = _resumen!['pagos'] as List;
    if (pagos.isNotEmpty) {
      sb.writeln('');
      sb.writeln('💰 Pagos:');
      for (final p in pagos) {
        final tipo = p['tipo'] == 'tienda'
            ? 'tienda'
            : (p['yape_confirmado'] == 1 ? 'Yape ✓' : 'Yape pendiente');
        sb.writeln('  • ${p['cliente_nombre']}: ${fmt.format(p['total'])} ($tipo)');
      }
    }

    return sb.toString();
  }

  bool get _esHoy {
    final hoy = DateTime.now();
    return _fecha.year == hoy.year &&
        _fecha.month == hoy.month &&
        _fecha.day == hoy.day;
  }

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.currency(locale: 'es_PE', symbol: 'S/ ', decimalDigits: 2);
    final dateFmt = DateFormat('EEEE d MMM', 'es_PE');

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Reportes',
          style: GoogleFonts.nunito(
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            tooltip: 'Reporte general PDF',
            onPressed: _generarReporteGeneral,
          ),
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: 'Compartir resumen',
            onPressed: _resumen == null
                ? null
                : () => Share.share(_generarTextoResumen()),
          ),
        ],
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Selector de fecha
                Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.chevron_left),
                        onPressed: () => _cambiarDia(-1),
                      ),
                      InkWell(
                        onTap: _seleccionarFecha,
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          child: Row(
                            children: [
                              const Icon(Icons.calendar_today,
                                  size: 18, color: Color(0xFF111827)),
                              const SizedBox(width: 8),
                              Text(
                                _esHoy ? 'Hoy' : dateFmt.format(_fecha),
                                style: GoogleFonts.nunito(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.chevron_right),
                        onPressed: _esHoy ? null : () => _cambiarDia(1),
                      ),
                    ],
                  ),
                ),

                if (_resumen != null) ...[
                  // Total deudas (más compacto)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF991B1B), Color(0xFFDC2626)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF991B1B).withOpacity(0.2),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.account_balance_wallet_outlined,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Total en deuda',
                                  style: GoogleFonts.nunito(
                                    fontSize: 12,
                                    color: Colors.white.withOpacity(0.9),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  fmt.format(_totalDeudas),
                                  style: GoogleFonts.nunito(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    height: 1.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  
                  // Métricas del día en una sola fila compacta
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE5E7EB)),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _MetricaCompacta(
                                  label: 'Fiado',
                                  valor: fmt.format(_resumen!['total_fiado']),
                                  color: const Color(0xFF991B1B),
                                  icon: Icons.arrow_upward,
                                ),
                              ),
                              Container(
                                width: 1,
                                height: 40,
                                color: const Color(0xFFE5E7EB),
                              ),
                              Expanded(
                                child: _MetricaCompacta(
                                  label: 'Cobrado',
                                  valor: fmt.format(_resumen!['total_cobrado']),
                                  color: const Color(0xFF166534),
                                  icon: Icons.arrow_downward,
                                ),
                              ),
                            ],
                          ),
                          if ((_resumen!['yape_pendiente'] as double) > 0) ...[
                            const SizedBox(height: 16),
                            const Divider(height: 1),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFAF5FF),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                    Icons.hourglass_empty,
                                    color: Color(0xFF7C3AED),
                                    size: 16,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Yapes pendientes',
                                    style: GoogleFonts.nunito(
                                      fontSize: 13,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                ),
                                Text(
                                  fmt.format(_resumen!['yape_pendiente']),
                                  style: GoogleFonts.nunito(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF7C3AED),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Movimientos
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: Row(
                      children: [
                        Text(
                          'Movimientos del día',
                          style: GoogleFonts.nunito(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF111827),
                          ),
                        ),
                        const Spacer(),
                        Builder(
                          builder: (context) {
                            final pedidos = _resumen!['pedidos'] as List;
                            final pagos = _resumen!['pagos'] as List;
                            final total = pedidos.length + pagos.length;
                            if (total == 0) return const SizedBox.shrink();
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF3F4F6),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '$total',
                                style: GoogleFonts.nunito(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.grey[700],
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),

                  Expanded(
                    child: Builder(
                      builder: (context) {
                        final pedidos = _resumen!['pedidos'] as List;
                        final pagos = _resumen!['pagos'] as List;
                        final movimientos = <Widget>[];

                        for (final p in pedidos) {
                          movimientos.add(_MovimientoCard(
                            icono: Icons.shopping_basket_outlined,
                            colorIcono: const Color(0xFF991B1B),
                            colorFondo: const Color(0xFFFEE2E2),
                            cliente: p['cliente_nombre'] as String,
                            tipo: 'Pedido',
                            monto: fmt.format(p['total']),
                            colorMonto: const Color(0xFF991B1B),
                          ));
                        }

                        for (final p in pagos) {
                          final tipo = p['tipo'] as String;
                          final confirmado = p['yape_confirmado'] as int? ?? 0;
                          final esYapePendiente =
                              tipo == 'yape' && confirmado == 0;

                          movimientos.add(_MovimientoCard(
                            icono: tipo == 'tienda'
                                ? Icons.store
                                : Icons.account_balance_wallet,
                            colorIcono: esYapePendiente
                                ? const Color(0xFFF59E0B)
                                : (tipo == 'tienda'
                                    ? const Color(0xFF166534)
                                    : const Color(0xFF7C3AED)),
                            colorFondo: esYapePendiente
                                ? const Color(0xFFFEF3C7)
                                : (tipo == 'tienda'
                                    ? const Color(0xFFF0FDF4)
                                    : const Color(0xFFFAF5FF)),
                            cliente: p['cliente_nombre'] as String,
                            tipo: tipo == 'tienda'
                                ? 'Pago en tienda'
                                : (confirmado == 1
                                    ? 'Yape confirmado'
                                    : 'Yape pendiente'),
                            monto: fmt.format(p['total']),
                            colorMonto: esYapePendiente
                                ? const Color(0xFFF59E0B)
                                : (tipo == 'tienda'
                                    ? const Color(0xFF166534)
                                    : const Color(0xFF7C3AED)),
                          ));
                        }

                        if (movimientos.isEmpty) {
                          return const EmptyState(
                            icon: Icons.today,
                            title: 'Sin movimientos',
                            subtitle: 'No hubo pedidos ni pagos este día',
                          );
                        }

                        return ListView(
                          padding: const EdgeInsets.only(bottom: 16),
                          children: movimientos,
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}

class _MetricaCompacta extends StatelessWidget {
  final String label;
  final String valor;
  final Color color;
  final IconData icon;

  const _MetricaCompacta({
    required this.label,
    required this.valor,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 14),
            const SizedBox(width: 4),
            Text(
              label,
              style: GoogleFonts.nunito(
                fontSize: 12,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          valor,
          style: GoogleFonts.nunito(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _MovimientoCard extends StatelessWidget {
  final IconData icono;
  final Color colorIcono;
  final Color colorFondo;
  final String cliente;
  final String tipo;
  final String monto;
  final Color colorMonto;

  const _MovimientoCard({
    required this.icono,
    required this.colorIcono,
    required this.colorFondo,
    required this.cliente,
    required this.tipo,
    required this.monto,
    required this.colorMonto,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: colorFondo,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icono, color: colorIcono, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  cliente,
                  style: GoogleFonts.nunito(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF111827),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  tipo,
                  style: GoogleFonts.nunito(
                    fontSize: 12,
                    color: Colors.grey[500],
                  ),
                ),
              ],
            ),
          ),
          Text(
            monto,
            style: GoogleFonts.nunito(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: colorMonto,
            ),
          ),
        ],
      ),
    );
  }
}
