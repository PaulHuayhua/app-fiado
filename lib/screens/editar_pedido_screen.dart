import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/pedido.dart';
import '../models/producto_pedido.dart';
import '../providers/pedidos_provider.dart';
import 'package:intl/intl.dart';

class _LineaProducto {
  final TextEditingController nombre;
  final TextEditingController cantidad;
  final TextEditingController precio;

  _LineaProducto({String? n, String? c, String? p})
      : nombre = TextEditingController(text: n ?? ''),
        cantidad = TextEditingController(text: c ?? ''),
        precio = TextEditingController(text: p ?? '');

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

class EditarPedidoScreen extends StatefulWidget {
  final Pedido pedido;

  const EditarPedidoScreen({super.key, required this.pedido});

  @override
  State<EditarPedidoScreen> createState() => _EditarPedidoScreenState();
}

class _EditarPedidoScreenState extends State<EditarPedidoScreen> {
  late TextEditingController _notasCtrl;
  final _scrollCtrl = ScrollController();
  final List<_LineaProducto> _lineas = [];
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _notasCtrl = TextEditingController(text: widget.pedido.notas ?? '');

    // Cargar productos existentes
    if (widget.pedido.productos.isNotEmpty) {
      for (final p in widget.pedido.productos) {
        _agregarLineaConDatos(
          n: p.nombre,
          c: p.cantidad % 1 == 0
              ? p.cantidad.toInt().toString()
              : p.cantidad.toString(),
          p: p.precioUnitario.toString(),
        );
      }
    } else {
      _agregarLinea();
    }
  }

  void _agregarLinea() => _agregarLineaConDatos();

  void _agregarLineaConDatos({String? n, String? c, String? p}) {
    final linea = _LineaProducto(n: n, c: c, p: p);
    linea.nombre.addListener(() => setState(() {}));
    linea.cantidad.addListener(() => setState(() {}));
    linea.precio.addListener(() => setState(() {}));
    setState(() => _lineas.add(linea));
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
        const SnackBar(
          content: Text('Agrega al menos un producto válido.'),
          backgroundColor: Color(0xFFDC2626),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _guardando = true);

    final pedidoActualizado = Pedido(
      id: widget.pedido.id,
      clienteId: widget.pedido.clienteId,
      total: _total,
      fecha: widget.pedido.fecha,
      notas: _notasCtrl.text.trim().isEmpty ? null : _notasCtrl.text.trim(),
    );

    final productos = lineasValidas
        .map((l) => ProductoPedido(
              pedidoId: widget.pedido.id!,
              nombre: l.nombre.text.trim(),
              cantidad: double.parse(l.cantidad.text),
              precioUnitario: double.parse(l.precio.text),
              subtotal: l.subtotal,
            ))
        .toList();

    await context
        .read<PedidosProvider>()
        .actualizarPedido(pedidoActualizado, productos);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 8),
              Text('Pedido actualizado'),
            ],
          ),
          backgroundColor: Color(0xFF111827),
          behavior: SnackBarBehavior.floating,
        ),
      );
      context.pop(true); // retorna true para indicar que hubo cambios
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
    final fmt =
        NumberFormat.currency(locale: 'es_PE', symbol: 'S/ ', decimalDigits: 2);

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: Text(
          'Editar pedido',
          style: GoogleFonts.nunito(fontSize: 20, fontWeight: FontWeight.w700),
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
                                  textCapitalization:
                                      TextCapitalization.sentences,
                                ),
                              ),
                              if (_lineas.length > 1)
                                IconButton(
                                  icon: const Icon(Icons.delete_outline,
                                      color: Color(0xFF991B1B)),
                                  onPressed: () => _eliminarLinea(i),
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
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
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
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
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
                                    border: Border.all(
                                        color: const Color(0xFFE5E7EB)),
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
                    foregroundColor: Colors.grey[700],
                    side: BorderSide(color: Colors.grey[400]!),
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

          // Footer con total y botón guardar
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
                          Text('Total del pedido',
                              style: GoogleFonts.nunito(
                                  fontSize: 13, color: Colors.grey[600])),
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
                    label: const Text('Guardar cambios'),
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
