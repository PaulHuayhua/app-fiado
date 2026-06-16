import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../models/pago.dart';

class PagoCard extends StatelessWidget {
  final Pago pago;
  final VoidCallback? onConfirmarYape;
  final VoidCallback? onEliminar;

  const PagoCard({
    super.key,
    required this.pago,
    this.onConfirmarYape,
    this.onEliminar,
  });

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.currency(locale: 'es_PE', symbol: 'S/ ', decimalDigits: 2);
    final dateFmt = DateFormat('dd/MM/yyyy HH:mm', 'es_PE');
    final fecha = pago.fecha != null
        ? dateFmt.format(DateTime.parse(pago.fecha!))
        : '—';

    IconData icono;
    Color colorIcono;
    Color colorFondo;
    String tipoTexto;

    if (pago.esTienda) {
      icono = Icons.store;
      colorIcono = const Color(0xFF111827);
      colorFondo = const Color(0xFFF9FAFB);
      tipoTexto = 'Pago en tienda';
    } else if (pago.esYapeConfirmado) {
      icono = Icons.account_balance_wallet;
      colorIcono = const Color(0xFF7C3AED);
      colorFondo = const Color(0xFFFAF5FF);
      tipoTexto = 'Yape confirmado';
    } else {
      icono = Icons.account_balance_wallet;
      colorIcono = const Color(0xFFF59E0B);
      colorFondo = const Color(0xFFFEF3C7);
      tipoTexto = 'Yape pendiente';
    }

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: colorFondo,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icono, color: colorIcono, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fmt.format(pago.monto),
                        style: GoogleFonts.nunito(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: colorIcono,
                        ),
                      ),
                      Text(
                        tipoTexto,
                        style: GoogleFonts.nunito(
                          fontSize: 13,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                if (onEliminar != null)
                  PopupMenuButton<String>(
                    icon: Icon(Icons.more_vert, color: Colors.grey[600], size: 20),
                    onSelected: (v) {
                      if (v == 'eliminar') onEliminar?.call();
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'eliminar',
                        child: Row(
                          children: [
                            const Icon(Icons.delete_outline,
                                size: 18, color: Color(0xFF991B1B)),
                            const SizedBox(width: 8),
                            Text(
                              'Eliminar',
                              style: GoogleFonts.nunito(
                                  color: const Color(0xFF991B1B)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              fecha,
              style: GoogleFonts.nunito(
                fontSize: 12,
                color: Colors.grey[500],
              ),
            ),
            if (pago.notas != null && pago.notas!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'Nota: ${pago.notas}',
                style: GoogleFonts.nunito(
                  fontSize: 13,
                  fontStyle: FontStyle.italic,
                  color: Colors.grey[600],
                ),
              ),
            ],
            if (pago.esYapePendiente && onConfirmarYape != null) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: onConfirmarYape,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF7C3AED),
                    minimumSize: const Size(0, 48),
                  ),
                  icon: const Icon(Icons.check_circle_outline, size: 18),
                  label: const Text('Confirmar Yape recibido'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
