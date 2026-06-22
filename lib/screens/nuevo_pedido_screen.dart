import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../database/database_helper.dart';
import '../models/pedido.dart';
import '../models/producto_pedido.dart';
import '../providers/pedidos_provider.dart';
import 'package:intl/intl.dart';

class _LineaProducto {
  final TextEditingController nombre = TextEditingController();
  final TextEditingController cantidad = TextEditingController();
  final TextEditingController precio = TextEditingController();

  double get subtotal {
    final c = double.tryParse(cantidad.text) ?? 0;
    final p = double.tryParse(precio.text) ?? 0;
    return c * p;
  }

  bool get esValida {
    final n = nombre.text.trim();
    final c = double.tryParse(cantidad.text) ?? 0;
    final p = double.tryParse(precio.text) ?? 0;
    return n.isNotEmpty && c > 0 && p > 0;
  }

  void dispose() {
    nombre.dispose();
    cantidad.dispose();
    precio.dispose();
  }
}

class NuevoPedidoScreen extends StatefulWidget {
  final int clienteId;

  const NuevoPedidoScreen({super.key, required this.clienteId});

  @override
  State<NuevoPedidoScreen> createState() => _NuevoPedidoScreenState();
}

class _NuevoPedidoScreenState extends State<NuevoPedidoScreen> {
  final _db = DatabaseHelper();
  final _notasCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final List<_LineaProducto> _lineas = [];
  bool _guardando = false;
  String? _nombreCliente;

  @override
  void initState() {
    super.initState();
    _agregarLinea();
    _cargarNombreCliente();
  }

  Future<void> _cargarNombreCliente() async {
    final c = await _db.obtenerClientePorId(widget.clienteId);
    if (mounted) setState(() => _nombreCliente = c?.nombre);
  }

  void _agregarLinea() {
    final linea = _LineaProducto();
    linea.nombre.addListener(() => setState(() {}));
    linea.cantidad.addListener(() => setState(() {}));
    linea.precio.addListener(() => setState(() {}));
    setState(() => _lineas.add(linea));
    
    // Scroll al final después de agregar
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _eliminarLinea(int index) {
    _lineas[index].dispose();
    setState(() => _lineas.removeAt(index));
  }

  double get _total => _lineas.fold(0, (sum, l) => sum + l.subtotal);

  Future<void> _guardar() async {
    final lineasValidas = _lineas.where((l) => l.esValida).toList();

    if (lineasValidas.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
              'Agrega al menos un producto con nombre, cantidad y precio válidos.'),
          backgroundColor: const Color(0xFFDC2626),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _guardando = true);

    final pedido = Pedido(
      clienteId: widget.clienteId,
      total: _total,
      notas: _notasCtrl.text.trim().isEmpty ? null : _notasCtrl.text.trim(),
    );

    final productos = lineasValidas
        .map((l) => ProductoPedido(
              pedidoId: 0,
              nombre: l.nombre.text.trim(),
              cantidad: double.parse(l.cantidad.text),
              precioUnitario: double.parse(l.precio.text),
              subtotal: l.subtotal,
            ))
        .toList();

    await context.read<PedidosProvider>().agregarPedido(pedido, productos);

    if (mounted) {
      final fmt = NumberFormat.currency(locale: 'es_PE', symbol: 'S/ ', decimalDigits: 2);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(
                child: Text('Pedido guardado — ${fmt.format(_total)} añadidos a la deuda'),
              ),
            ],
          ),
          backgroundColor: const Color(0xFF111827),
          behavior: SnackBarBehavior.floating,
        ),
      );
      context.pop();
    }
  }

  @override
  void dispose() {
    for (final l in _lineas) {
      l.dispose();
    }
    _notasCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.currency(locale: 'es_PE', symbol: 'S/ ', decimalDigits: 2);

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: Text(
          _nombreCliente != null
              ? 'Nuevo pedido — $_nombreCliente'
              : 'Nuevo pedido',
          style: GoogleFonts.nunito(
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              controller: _scrollCtrl,
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'PRODUCTOS',
                  style: GoogleFonts.nunito(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 12),

                // Líneas de producto
                ..._lineas.asMap().entries.map((entry) {
                  final i = entry.key;
                  final l = entry.value;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: l.nombre,
                                  decoration: const InputDecoration(
                                    labelText: 'Producto',
                                    isDense: true,
                                    contentPadding: EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 12),
                                  ),
                                  textCapitalization: TextCapitalization.sentences,
                                ),
                              ),
                              if (_lineas.length > 1)
                                IconButton(
                                  icon: const Icon(Icons.delete_outline,
                                      color: Color(0xFFDC2626)),
                                  onPressed: () => _eliminarLinea(i),
                                  tooltip: 'Eliminar',
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: TextField(
                                  controller: l.cantidad,
                                  decoration: const InputDecoration(
                                    labelText: 'Cantidad',
                                    isDense: true,
                                    contentPadding: EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 12),
                                  ),
                                  keyboardType: const TextInputType.numberWithOptions(
                                      decimal: true),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                flex: 2,
                                child: TextField(
                                  controller: l.precio,
                                  decoration: const InputDecoration(
                                    labelText: 'Precio S/',
                                    isDense: true,
                                    contentPadding: EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 12),
                                  ),
                                  keyboardType: const TextInputType.numberWithOptions(
                                      decimal: true),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                flex: 2,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF9FAFB),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: const Color(0xFFE5E7EB)),
                                  ),
                                  child: Text(
                                    fmt.format(l.subtotal),
                                    style: GoogleFonts.nunito(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFF111827),
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),

                OutlinedButton.icon(
                  onPressed: _agregarLinea,
                  icon: const Icon(Icons.add),
                  label: const Text('Agregar producto'),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(
                      color: Colors.grey[400]!,
                      width: 1.5,
                      style: BorderStyle.solid,
                    ),
                    foregroundColor: Colors.grey[700],
                  ),
                ),

                const SizedBox(height: 16),

                TextField(
                  controller: _notasCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Notas (opcional)',
                  ),
                  maxLines: 2,
                  textCapitalization: TextCapitalization.sentences,
                ),
              ],
            ),
          ),

          // ── Footer sticky con total y botón guardar ──────────────────────
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 8,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Total del pedido',
                            style: GoogleFonts.nunito(
                              fontSize: 13,
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            fmt.format(_total),
                            style: GoogleFonts.nunito(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF111827),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: _guardando ? null : _guardar,
                    icon: _guardando
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.save),
                    label: const Text('Guardar pedido'),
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
