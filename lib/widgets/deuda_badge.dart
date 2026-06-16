import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

class DeudaBadge extends StatelessWidget {
  final double deuda;
  final bool mostrarDias;
  final int? diasSinPagar;

  const DeudaBadge({
    super.key,
    required this.deuda,
    this.mostrarDias = false,
    this.diasSinPagar,
  });

  Color get _backgroundColor {
    if (deuda <= 0) return const Color(0xFFF0FDF4);
    if (deuda <= 50) return const Color(0xFFFEF3C7);
    return const Color(0xFFFEE2E2);
  }

  Color get _textColor {
    if (deuda <= 0) return const Color(0xFF166534);
    if (deuda <= 50) return const Color(0xFF92400E);
    return const Color(0xFF991B1B);
  }

  String get _texto {
    if (deuda <= 0) return 'Al día';
    final fmt = NumberFormat.currency(locale: 'es_PE', symbol: 'S/ ', decimalDigits: 2);
    return fmt.format(deuda);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (mostrarDias && diasSinPagar != null && diasSinPagar! > 0)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Icon(Icons.schedule, size: 14, color: _textColor),
            ),
          Text(
            _texto,
            style: GoogleFonts.nunito(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: _textColor,
            ),
          ),
        ],
      ),
    );
  }
}
