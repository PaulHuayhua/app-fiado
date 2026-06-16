import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../models/pedido.dart';

class PedidoCard extends StatefulWidget {
  final Pedido pedido;
  final VoidCallback? onEditar;
  final VoidCallback? onEliminar;
  final VoidCallback? onPagar;
  final VoidCallback? onTogglePagado;

  const PedidoCard({
    super.key,
    required this.pedido,
    this.onEditar,
    this.onEliminar,
    this.onPagar,
    this.onTogglePagado,
  });

  @override
  State<PedidoCard> createState() => _PedidoCardState();
}

class _PedidoCardState extends State<PedidoCard> {
  bool _expandido = false;

  @override
  Widget build(BuildContext context) {
    final fmt =
        NumberFormat.currency(locale: 'es_PE', symbol: 'S/ ', decimalDigits: 2);
    final dateFmt = DateFormat('dd/MM/yyyy HH:mm', 'es_PE');
    final fecha = widget.pedido.fecha != null
        ? dateFmt.format(DateTime.parse(widget.pedido.fecha!))
        : '—';
    final pagado = widget.pedido.pagado;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: pagado ? const Color(0xFF86EFAC) : const Color(0xFFE5E7EB),
          width: pagado ? 1.5 : 1,
        ),
      ),
      color: pagado ? const Color(0xFFF0FDF4) : Colors.white,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Franja izquierda — verde si pagado, gris si no
              Container(
                width: 5,
                color: pagado
                    ? const Color(0xFF22C55E)
                    : const Color(0xFFE5E7EB),
              ),
              Expanded(
                child: InkWell(
                  onTap: () => setState(() => _expandido = !_expandido),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            // Ícono
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: pagado
                                    ? const Color(0xFFDCFCE7)
                                    : const Color(0xFFF9FAFB),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: pagado
                                      ? const Color(0xFF86EFAC)
                                      : const Color(0xFFE5E7EB),
                                ),
                              ),
                              child: Icon(
                                pagado
                                    ? Icons.check_circle_rounded
                                    : Icons.shopping_basket_outlined,
                                color: pagado
                                    ? const Color(0xFF16A34A)
                                    : const Color(0xFF111827),
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    fmt.format(widget.pedido.total),
                                    style: GoogleFonts.nunito(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: pagado
                                          ? const Color(0xFF15803D)
                                          : const Color(0xFF111827),
                                    ),
                                  ),
                                  Text(
                                    fecha,
                                    style: GoogleFonts.nunito(
                                        fontSize: 13,
                                        color: Colors.grey[600]),
                                  ),
                                ],
                              ),
                            ),
                            // Chip "PAGADO" estilo sello
                            if (pagado)
                              Container(
                                margin: const EdgeInsets.only(right: 4),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF16A34A),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.check,
                                        size: 12, color: Colors.white),
                                    const SizedBox(width: 4),
                                    Text(
                                      'PAGADO',
                                      style: GoogleFonts.nunito(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            // Menú
                            PopupMenuButton<String>(
                              icon: Icon(Icons.more_vert,
                                  color: Colors.grey[600], size: 20),
                              onSelected: (v) {
                                if (v == 'toggle') widget.onTogglePagado?.call();
                                if (v == 'editar') widget.onEditar?.call();
                                if (v == 'eliminar') widget.onEliminar?.call();
                              },
                              itemBuilder: (_) => [
                                if (pagado)
                                  PopupMenuItem(
                                    value: 'toggle',
                                    child: Row(children: [
                                      const Icon(Icons.undo,
                                          size: 18, color: Color(0xFF6B7280)),
                                      const SizedBox(width: 8),
                                      Text('Desmarcar pagado',
                                          style: GoogleFonts.nunito(
                                              color: const Color(0xFF6B7280))),
                                    ]),
                                  ),
                                PopupMenuItem(
                                  value: 'editar',
                                  child: Row(children: [
                                    const Icon(Icons.edit_outlined, size: 18),
                                    const SizedBox(width: 8),
                                    Text('Editar', style: GoogleFonts.nunito()),
                                  ]),
                                ),
                                PopupMenuItem(
                                  value: 'eliminar',
                                  child: Row(children: [
                                    const Icon(Icons.delete_outline,
                                        size: 18, color: Color(0xFF991B1B)),
                                    const SizedBox(width: 8),
                                    Text('Eliminar',
                                        style: GoogleFonts.nunito(
                                            color: const Color(0xFF991B1B))),
                                  ]),
                                ),
                              ],
                            ),
                            Icon(
                              _expandido
                                  ? Icons.expand_less
                                  : Icons.expand_more,
                              color: Colors.grey[600],
                              size: 20,
                            ),
                          ],
                        ),

                        // Detalle expandido
                        if (_expandido) ...[
                          const SizedBox(height: 12),
                          const Divider(height: 1),
                          const SizedBox(height: 12),
                          ...widget.pedido.productos.map((p) => Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 3),
                                child: Row(
                                  children: [
                                    Expanded(
                                      flex: 3,
                                      child: Text(p.nombre,
                                          style:
                                              GoogleFonts.nunito(fontSize: 14)),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        '${p.cantidad % 1 == 0 ? p.cantidad.toInt() : p.cantidad} × ${fmt.format(p.precioUnitario)}',
                                        style: GoogleFonts.nunito(
                                            fontSize: 13,
                                            color: Colors.grey[600]),
                                        textAlign: TextAlign.right,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    SizedBox(
                                      width: 72,
                                      child: Text(
                                        fmt.format(p.subtotal),
                                        style: GoogleFonts.nunito(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600),
                                        textAlign: TextAlign.right,
                                      ),
                                    ),
                                  ],
                                ),
                              )),
                          if (widget.pedido.notas != null &&
                              widget.pedido.notas!.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            const Divider(height: 1),
                            const SizedBox(height: 8),
                            Text(
                              'Nota: ${widget.pedido.notas}',
                              style: GoogleFonts.nunito(
                                  fontSize: 13,
                                  fontStyle: FontStyle.italic,
                                  color: Colors.grey[600]),
                            ),
                          ],
                          // Botón pagar (solo si no está pagado)
                          if (widget.onPagar != null && !pagado) ...[
                            const SizedBox(height: 12),
                            const Divider(height: 1),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: widget.onPagar,
                                icon: const Icon(Icons.payments_outlined,
                                    size: 18),
                                label: Text(
                                  'Pagar este pedido  (${fmt.format(widget.pedido.total)})',
                                  style: GoogleFonts.nunito(
                                      fontWeight: FontWeight.w600),
                                ),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 44),
                                  side: const BorderSide(
                                      color: Color(0xFF111827)),
                                  foregroundColor: const Color(0xFF111827),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
