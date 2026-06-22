import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/cliente.dart';
import 'deuda_badge.dart';

class ClienteCard extends StatelessWidget {
  final Cliente cliente;
  final double deuda;
  final VoidCallback onTap;
  final int? diasSinPagar;
  final int? diasAlerta;

  const ClienteCard({
    super.key,
    required this.cliente,
    required this.deuda,
    required this.onTap,
    this.diasSinPagar,
    this.diasAlerta,
  });

  bool get _tieneAlerta =>
      diasSinPagar != null &&
      diasAlerta != null &&
      diasSinPagar! >= diasAlerta!;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: _tieneAlerta
              ? const BoxDecoration(
                  border: Border(
                    left: BorderSide(color: Color(0xFFDC2626), width: 4),
                  ),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(16),
                    bottomLeft: Radius.circular(16),
                  ),
                )
              : null,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 21,
                  backgroundColor: const Color(0xFF111827),
                  child: Text(
                    cliente.nombre.isNotEmpty
                        ? cliente.nombre[0].toUpperCase()
                        : '?',
                    style: GoogleFonts.nunito(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        cliente.nombre,
                        style: GoogleFonts.nunito(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (cliente.telefono != null &&
                          cliente.telefono!.isNotEmpty)
                        Text(
                          cliente.telefono!,
                          style: GoogleFonts.nunito(
                            fontSize: 13,
                            color: Colors.grey[600],
                          ),
                        ),
                      if (_tieneAlerta)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            '$diasSinPagar días sin pagar',
                            style: GoogleFonts.nunito(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFFDC2626),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                DeudaBadge(
                  deuda: deuda,
                  mostrarDias: _tieneAlerta,
                  diasSinPagar: diasSinPagar,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
