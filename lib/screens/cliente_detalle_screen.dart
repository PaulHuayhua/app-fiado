import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import '../database/database_helper.dart';
import '../models/cliente.dart';
import '../providers/clientes_provider.dart';
import '../providers/pedidos_provider.dart';
import '../providers/pagos_provider.dart';
import '../providers/configuracion_provider.dart';
import '../widgets/pedido_card.dart';
import '../widgets/pago_card.dart';
import '../widgets/empty_state.dart';
import '../screens/editar_pedido_screen.dart';
import '../services/pdf_service.dart';
import 'package:intl/intl.dart';

class ClienteDetalleScreen extends StatefulWidget {
  final int clienteId;

  const ClienteDetalleScreen({super.key, required this.clienteId});

  @override
  State<ClienteDetalleScreen> createState() => _ClienteDetalleScreenState();
}

class _ClienteDetalleScreenState extends State<ClienteDetalleScreen>
    with SingleTickerProviderStateMixin {
  final _db = DatabaseHelper();
  late TabController _tabCtrl;
  Cliente? _cliente;
  double _deuda = 0;
  DateTime? _fechaAntigua;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _cargar());
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    final cliente = await _db.obtenerClientePorId(widget.clienteId);
    final deuda = await _db.obtenerDeudaCliente(widget.clienteId);
    final fecha = await _db.obtenerFechaPedidoMasAntiguo(widget.clienteId);
    if (!mounted) return;
    setState(() {
      _cliente = cliente;
      _deuda = deuda;
      _fechaAntigua = fecha;
    });
    await context.read<PedidosProvider>().cargarPedidosCliente(widget.clienteId);
    await context.read<PagosProvider>().cargarPagosCliente(widget.clienteId);
  }

  Future<void> _editarCliente() async {
    if (_cliente == null) return;
    final nombreCtrl = TextEditingController(text: _cliente!.nombre);
    final telCtrl = TextEditingController(text: _cliente!.telefono ?? '');
    final formKey = GlobalKey<FormState>();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom,
          left: 16,
          right: 16,
          top: 8,
        ),
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Text('Editar cliente',
                  style: GoogleFonts.nunito(
                      fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 20),
              TextFormField(
                controller: nombreCtrl,
                decoration: const InputDecoration(labelText: 'Nombre *'),
                textCapitalization: TextCapitalization.words,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Nombre requerido' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: telCtrl,
                decoration: const InputDecoration(labelText: 'Teléfono'),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;
                  final actualizado = _cliente!.copyWith(
                    nombre: nombreCtrl.text.trim(),
                    telefono: telCtrl.text.trim().isEmpty
                        ? null
                        : telCtrl.text.trim(),
                  );
                  await context
                      .read<ClientesProvider>()
                      .actualizarCliente(actualizado);
                  if (ctx.mounted) Navigator.pop(ctx);
                  await _cargar();
                },
                child: const Text('Guardar cambios'),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _eliminarCliente() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Eliminar cliente',
            style: GoogleFonts.nunito(fontWeight: FontWeight.w700)),
        content: const Text(
            '¿Seguro que deseas eliminar este cliente? Esta acción no se puede deshacer.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final eliminado = await context
        .read<ClientesProvider>()
        .eliminarCliente(widget.clienteId);
    if (!mounted) return;
    if (eliminado) {
      context.pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('No se puede eliminar: el cliente tiene deuda pendiente.'),
          backgroundColor: Color(0xFFDC2626),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _eliminarPedido(int pedidoId) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Eliminar pedido',
            style: GoogleFonts.nunito(fontWeight: FontWeight.w700)),
        content: const Text(
            'Se eliminará este pedido y sus productos.\n\nSi ya registraste un pago para este pedido, la deuda del cliente podría quedar en negativo. Revisa el historial de pagos después.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF991B1B)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar igual'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await context
        .read<PedidosProvider>()
        .eliminarPedido(pedidoId, widget.clienteId);
    await _cargar();
    if (mounted) context.read<ClientesProvider>().refrescarDeudas();
  }

  Future<void> _editarPedido(pedido) async {
    final cambio = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => EditarPedidoScreen(pedido: pedido)),
    );
    if (cambio == true) {
      await _cargar();
      if (mounted) context.read<ClientesProvider>().refrescarDeudas();
    }
  }

  Future<void> _generarPDF() async {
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
              const Text('Generando PDF...'),
            ],
          ),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );

      final cfgP = context.read<ConfiguracionProvider>();
      final pedidosP = context.read<PedidosProvider>();
      final pagosP = context.read<PagosProvider>();

      final file = await PdfService.generarEstadoCuenta(
        cliente: _cliente!,
        pedidos: pedidosP.pedidos,
        pagos: pagosP.pagos,
        deudaActual: _deuda,
        nombreBodega: cfgP.nombreBodega,
      );

      if (mounted) {
        await Share.shareXFiles(
          [XFile(file.path)],
          subject: 'Estado de cuenta - ${_cliente!.nombre}',
          text: 'Estado de cuenta de ${_cliente!.nombre} - ${cfgP.nombreBodega}',
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al generar PDF: $e'),
            backgroundColor: const Color(0xFFDC2626),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Color get _deudaColor {
    if (_deuda <= 0) return const Color(0xFF166534);
    if (_deuda <= 50) return const Color(0xFF92400E);
    return const Color(0xFF991B1B);
  }

  @override
  Widget build(BuildContext context) {
    final fmt =
        NumberFormat.currency(locale: 'es_PE', symbol: 'S/ ', decimalDigits: 2);
    final cfgP = context.watch<ConfiguracionProvider>();
    final pedidosP = context.watch<PedidosProvider>();
    final pagosP = context.watch<PagosProvider>();

    int? diasSinPagar;
    if (_fechaAntigua != null) {
      diasSinPagar = DateTime.now().difference(_fechaAntigua!).inDays;
    }
    final mostrarAlerta =
        diasSinPagar != null && diasSinPagar >= cfgP.diasAlertaDeuda;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _cliente?.nombre ?? 'Cliente',
          style: GoogleFonts.nunito(fontSize: 22, fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            tooltip: 'Generar PDF',
            onPressed: _cliente != null ? _generarPDF : null,
          ),
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: 'Editar cliente',
            onPressed: _editarCliente,
          ),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'eliminar') _eliminarCliente();
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'eliminar',
                child: Text('Eliminar cliente',
                    style: TextStyle(color: Color(0xFFDC2626))),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Header de deuda ──────────────────────────────────────────────
          Container(
            width: double.infinity,
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE5E7EB)),
            ),
            child: Column(
              children: [
                Text('Deuda actual',
                    style: GoogleFonts.nunito(
                        fontSize: 13, color: Colors.grey[600])),
                const SizedBox(height: 4),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: Text(
                    fmt.format(_deuda),
                    key: ValueKey(_deuda),
                    style: GoogleFonts.nunito(
                      fontSize: 36,
                      fontWeight: FontWeight.w800,
                      color: _deudaColor,
                    ),
                  ),
                ),
                if (mostrarAlerta) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF8E1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFF59E0B)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.warning_amber_rounded,
                            color: Color(0xFF92400E), size: 18),
                        const SizedBox(width: 6),
                        Text(
                          'Lleva $diasSinPagar días sin pagar',
                          style: GoogleFonts.nunito(
                            color: const Color(0xFF92400E),
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          // ── Botones de acción ────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      await context
                          .push('/clientes/${widget.clienteId}/pedido');
                      await _cargar();
                      if (mounted) {
                        context.read<ClientesProvider>().refrescarDeudas();
                      }
                    },
                    icon: const Icon(Icons.add_shopping_cart, size: 20),
                    label: const Text('Nuevo pedido'),
                    style:
                        ElevatedButton.styleFrom(minimumSize: const Size(0, 52)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _deuda > 0
                        ? () async {
                            await context
                                .push('/clientes/${widget.clienteId}/pago');
                            await _cargar();
                            if (mounted) {
                              context
                                  .read<ClientesProvider>()
                                  .refrescarDeudas();
                            }
                          }
                        : null,
                    icon: const Icon(Icons.payments_outlined, size: 20),
                    label: const Text('Pagar'),
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 52)),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // ── Tabs ─────────────────────────────────────────────────────────
          TabBar(
            controller: _tabCtrl,
            labelColor: const Color(0xFF111827),
            unselectedLabelColor: Colors.grey,
            indicatorColor: const Color(0xFF111827),
            labelStyle:
                GoogleFonts.nunito(fontSize: 15, fontWeight: FontWeight.w600),
            tabs: const [
              Tab(text: 'Pedidos'),
              Tab(text: 'Historial de pagos'),
            ],
          ),

          Expanded(
            child: TabBarView(
              controller: _tabCtrl,
              children: [
                // Tab Pedidos
                pedidosP.pedidos.isEmpty
                    ? const EmptyState(
                        icon: Icons.shopping_basket_outlined,
                        title: 'Sin pedidos registrados',
                        subtitle: 'Los pedidos aparecerán aquí',
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(top: 8, bottom: 16),
                        itemCount: pedidosP.pedidos.length,
                        itemBuilder: (_, i) {
                          final pedido = pedidosP.pedidos[i];
                          final dateFmt = DateFormat('dd/MM/yyyy', 'es_PE');
                          final fechaCorta = pedido.fecha != null
                              ? dateFmt.format(DateTime.parse(pedido.fecha!))
                              : '';
                          return PedidoCard(
                            pedido: pedido,
                            onEditar: () => _editarPedido(pedido),
                            onEliminar: () => _eliminarPedido(pedido.id!),
                            onTogglePagado: () async {
                              await context
                                  .read<PedidosProvider>()
                                  .marcarPagado(
                                    pedido.id!,
                                    !pedido.pagado,
                                    widget.clienteId,
                                  );
                              // Recargar para reflejar cambio visual
                              await _cargar();
                            },
                            onPagar: _deuda > 0 && !pedido.pagado
                                ? () async {
                                    final monto = pedido.total > _deuda
                                        ? _deuda
                                        : pedido.total;
                                    final result = await context.push(
                                      '/clientes/${widget.clienteId}/pago'
                                      '?monto=${monto.toStringAsFixed(2)}'
                                      '&nota=Pedido%20del%20$fechaCorta',
                                    );
                                    // Si el pago fue confirmado, marcar pedido como pagado automáticamente
                                    if (result == true && mounted) {
                                      await context
                                          .read<PedidosProvider>()
                                          .marcarPagado(
                                              pedido.id!, true, widget.clienteId);
                                    }
                                    await _cargar();
                                    if (mounted) {
                                      context
                                          .read<ClientesProvider>()
                                          .refrescarDeudas();
                                    }
                                  }
                                : null,
                          );
                        },
                      ),

                // Tab Pagos
                pagosP.pagos.isEmpty
                    ? const EmptyState(
                        icon: Icons.payments_outlined,
                        title: 'Sin pagos registrados',
                        subtitle: 'Los pagos aparecerán aquí',
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(top: 8, bottom: 16),
                        itemCount: pagosP.pagos.length,
                        itemBuilder: (_, i) {
                          final pago = pagosP.pagos[i];
                          return PagoCard(
                            pago: pago,
                            onConfirmarYape: pago.esYapePendiente
                                ? () async {
                                    await pagosP.confirmarYape(pago.id!);
                                    await _cargar();
                                    if (mounted) {
                                      context
                                          .read<ClientesProvider>()
                                          .refrescarDeudas();
                                    }
                                  }
                                : null,
                            onEliminar: () async {
                              final confirmar = await showDialog<bool>(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: Text('Eliminar pago',
                                      style: GoogleFonts.nunito(
                                          fontWeight: FontWeight.w700)),
                                  content: Text(
                                    pago.esYapePendiente
                                        ? '¿Eliminar este Yape pendiente? Esta acción no se puede deshacer.'
                                        : '¿Eliminar este pago? Esto aumentará la deuda del cliente. Esta acción no se puede deshacer.',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(ctx, false),
                                      child: const Text('Cancelar'),
                                    ),
                                    FilledButton(
                                      style: FilledButton.styleFrom(
                                          backgroundColor:
                                              const Color(0xFFDC2626)),
                                      onPressed: () => Navigator.pop(ctx, true),
                                      child: const Text('Eliminar'),
                                    ),
                                  ],
                                ),
                              );
                              if (confirmar == true) {
                                await pagosP.eliminarPago(
                                    pago.id!, widget.clienteId);
                                await _cargar();
                                if (mounted) {
                                  context
                                      .read<ClientesProvider>()
                                      .refrescarDeudas();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Pago eliminado'),
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                }
                              }
                            },
                          );
                        },
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
