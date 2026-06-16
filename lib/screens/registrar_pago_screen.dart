import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../database/database_helper.dart';
import '../models/pago.dart';
import '../providers/pagos_provider.dart';
import 'package:intl/intl.dart';

class RegistrarPagoScreen extends StatefulWidget {
  final int clienteId;
  final double? montoInicial;
  final String? notaInicial;

  const RegistrarPagoScreen({
    super.key,
    required this.clienteId,
    this.montoInicial,
    this.notaInicial,
  });

  @override
  State<RegistrarPagoScreen> createState() => _RegistrarPagoScreenState();
}

class _RegistrarPagoScreenState extends State<RegistrarPagoScreen> {
  final _db = DatabaseHelper();
  late final TextEditingController _montoCtrl;
  late final TextEditingController _notasCtrl;
  String _tipo = 'tienda';
  double _deuda = 0;
  String? _nombreCliente;
  bool _guardando = false;
  String? _errorMonto;

  @override
  void initState() {
    super.initState();
    _montoCtrl = TextEditingController(
      text: widget.montoInicial != null
          ? widget.montoInicial!.toStringAsFixed(2)
          : '',
    );
    _notasCtrl = TextEditingController(text: widget.notaInicial ?? '');
    _cargar();
    _montoCtrl.addListener(_validarMonto);
  }

  Future<void> _cargar() async {
    final deuda = await _db.obtenerDeudaCliente(widget.clienteId);
    final cliente = await _db.obtenerClientePorId(widget.clienteId);
    if (mounted) {
      setState(() {
        _deuda = deuda;
        _nombreCliente = cliente?.nombre;
      });
    }
  }

  void _validarMonto() {
    final monto = double.tryParse(_montoCtrl.text);
    setState(() {
      // Redondear a 2 decimales para evitar errores de precisión float
      if (monto != null && (monto - 0.01) > _deuda) {
        _errorMonto = 'El monto no puede superar la deuda';
      } else {
        _errorMonto = null;
      }
    });
  }

  Future<void> _confirmarYGuardar() async {
    final monto = double.tryParse(_montoCtrl.text);
    if (monto == null || monto <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Ingresa un monto válido mayor a 0.'),
          backgroundColor: const Color(0xFFDC2626),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    // Redondear para evitar errores de precisión float
    final montoRedondeado = double.parse(monto.toStringAsFixed(2));
    final deudaRedondeada = double.parse(_deuda.toStringAsFixed(2));
    if (montoRedondeado > deudaRedondeada) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('El monto no puede superar la deuda actual.'),
          backgroundColor: const Color(0xFFDC2626),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final fmt = NumberFormat.currency(locale: 'es_PE', symbol: 'S/ ', decimalDigits: 2);
    final tipoTexto = _tipo == 'tienda' ? 'pago en tienda' : 'promesa de Yape';

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Confirmar pago',
          style: GoogleFonts.nunito(fontWeight: FontWeight.w700),
        ),
        content: Text(
            'Registrar ${fmt.format(monto)} como $tipoTexto para $_nombreCliente.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    setState(() => _guardando = true);

    final pago = Pago(
      clienteId: widget.clienteId,
      monto: monto,
      tipo: _tipo,
      yapeConfirmado: 0,
      notas: _notasCtrl.text.trim().isEmpty ? null : _notasCtrl.text.trim(),
    );

    await context.read<PagosProvider>().registrarPago(pago);

    if (mounted) {
      final msg = _tipo == 'tienda'
          ? 'Pago registrado. Deuda reducida.'
          : 'Promesa de Yape registrada. Se confirmará cuando recibas el pago.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(child: Text(msg)),
            ],
          ),
          backgroundColor: _tipo == 'tienda'
              ? const Color(0xFF111827)
              : const Color(0xFF7C3AED),
          behavior: SnackBarBehavior.floating,
        ),
      );
      context.pop(true); // retorna true para que el caller sepa que se pagó
    }
  }

  @override
  void dispose() {
    _montoCtrl.dispose();
    _notasCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.currency(locale: 'es_PE', symbol: 'S/ ', decimalDigits: 2);

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: Text(
          _nombreCliente != null ? 'Pago — $_nombreCliente' : 'Registrar pago',
          style: GoogleFonts.nunito(
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Deuda actual
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFFFEE2E2),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFFECACA)),
            ),
            child: Column(
              children: [
                Text(
                  'Deuda actual',
                  style: GoogleFonts.nunito(
                    fontSize: 13,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  fmt.format(_deuda),
                  style: GoogleFonts.nunito(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFFDC2626),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          Text(
            'TIPO DE PAGO',
            style: GoogleFonts.nunito(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 12),

          // Selector de tipo de pago
          Row(
            children: [
              Expanded(
                child: _TipoPagoCard(
                  icono: Icons.store,
                  titulo: 'Pagó en tienda',
                  color: const Color(0xFF111827),
                  seleccionado: _tipo == 'tienda',
                  onTap: () => setState(() => _tipo = 'tienda'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _TipoPagoCard(
                  icono: Icons.account_balance_wallet,
                  titulo: 'Prometió yapear',
                  color: const Color(0xFF7C3AED),
                  seleccionado: _tipo == 'yape',
                  onTap: () => setState(() => _tipo = 'yape'),
                ),
              ),
            ],
          ),

          if (_tipo == 'yape') ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8E1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFF59E0B)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded,
                      color: Color(0xFF92400E), size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Este pago quedará como pendiente hasta que confirmes que recibiste el Yape.',
                      style: GoogleFonts.nunito(
                        color: const Color(0xFF92400E),
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 24),

          TextField(
            controller: _montoCtrl,
            decoration: InputDecoration(
              labelText: 'Monto',
              prefixText: 'S/ ',
              helperText: 'Máximo: ${fmt.format(_deuda)}',
              errorText: _errorMonto,
            ),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            autofocus: true,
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

          const SizedBox(height: 24),

          ElevatedButton.icon(
            onPressed: _guardando || _errorMonto != null
                ? null
                : _confirmarYGuardar,
            style: ElevatedButton.styleFrom(
              backgroundColor: _tipo == 'tienda'
                  ? const Color(0xFF111827)
                  : const Color(0xFF7C3AED),
            ),
            icon: _guardando
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.check),
            label: Text(_tipo == 'tienda'
                ? 'Registrar pago'
                : 'Registrar promesa Yape'),
          ),
        ],
      ),
    );
  }
}

class _TipoPagoCard extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final Color color;
  final bool seleccionado;
  final VoidCallback onTap;

  const _TipoPagoCard({
    required this.icono,
    required this.titulo,
    required this.color,
    required this.seleccionado,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 90,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: seleccionado ? color.withOpacity(0.1) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: seleccionado ? color : Colors.grey[300]!,
            width: seleccionado ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icono, color: color, size: 28),
            const SizedBox(height: 6),
            Text(
              titulo,
              style: GoogleFonts.nunito(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: seleccionado ? color : Colors.grey[700],
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
