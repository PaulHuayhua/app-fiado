import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';
import 'package:flutter/services.dart' show rootBundle;
import '../models/cliente.dart';
import '../models/pedido.dart';
import '../models/pago.dart';

class PdfService {
  static Future<File> generarEstadoCuenta({
    required Cliente cliente,
    required List<Pedido> pedidos,
    required List<Pago> pagos,
    required double deudaActual,
    required String nombreBodega,
  }) async {
    final pdf = pw.Document();
    final fmt = NumberFormat.currency(locale: 'es_PE', symbol: 'S/ ', decimalDigits: 2);
    final dateFmt = DateFormat('dd/MM/yyyy', 'es_PE');
    final now = DateTime.now();

    // Construir el contenido
    final List<pw.Widget> contenido = [];

    // Header
    contenido.add(
      pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                nombreBodega,
                style: pw.TextStyle(
                  fontSize: 28,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 6),
              pw.Text(
                'Estado de Cuenta',
                style: const pw.TextStyle(fontSize: 13, color: PdfColors.grey600),
              ),
            ],
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                dateFmt.format(now),
                style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                DateFormat('HH:mm', 'es_PE').format(now),
                style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
              ),
            ],
          ),
        ],
      ),
    );

    contenido.add(pw.SizedBox(height: 30));
    contenido.add(pw.Divider(thickness: 1.5, color: PdfColors.grey800));
    contenido.add(pw.SizedBox(height: 30));

    // Info del cliente y deuda
    contenido.add(
      pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            flex: 2,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'CLIENTE',
                  style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  cliente.nombre,
                  style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
                ),
                if (cliente.telefono != null) ...[
                  pw.SizedBox(height: 6),
                  pw.Text(
                    'Tel: ${cliente.telefono}',
                    style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey700),
                  ),
                ],
              ],
            ),
          ),
          pw.SizedBox(width: 20),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: pw.BoxDecoration(
              color: deudaActual > 0 ? PdfColors.red50 : PdfColors.green50,
              borderRadius: pw.BorderRadius.circular(12),
              border: pw.Border.all(
                color: deudaActual > 0 ? PdfColors.red400 : PdfColors.green400,
                width: 1.5,
              ),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(
                  'DEUDA ACTUAL',
                  style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  fmt.format(deudaActual),
                  style: pw.TextStyle(
                    fontSize: 24,
                    fontWeight: pw.FontWeight.bold,
                    color: deudaActual > 0 ? PdfColors.red900 : PdfColors.green900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    contenido.add(pw.SizedBox(height: 40));

    // Pedidos
    if (pedidos.isNotEmpty) {
      contenido.add(
        pw.Text(
          'PEDIDOS (${pedidos.length})',
          style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
        ),
      );
      contenido.add(pw.SizedBox(height: 12));
      
      // Cada pedido con sus productos
      for (final p in pedidos) {
        final fecha = p.fecha != null
            ? dateFmt.format(DateTime.parse(p.fecha!))
            : '-';
        
        contenido.add(
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Header del pedido
              pw.Container(
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  color: p.pagado ? PdfColors.green50 : PdfColors.grey100,
                  border: pw.Border.all(
                    color: p.pagado ? PdfColors.green300 : PdfColors.grey300,
                    width: 0.5,
                  ),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'Pedido del $fecha',
                      style: pw.TextStyle(
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.grey800,
                      ),
                    ),
                    pw.Row(
                      children: [
                        pw.Text(
                          fmt.format(p.total),
                          style: pw.TextStyle(
                            fontSize: 12,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.grey900,
                          ),
                        ),
                        pw.SizedBox(width: 12),
                        pw.Container(
                          padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: pw.BoxDecoration(
                            color: p.pagado ? PdfColors.green700 : PdfColors.grey400,
                            borderRadius: pw.BorderRadius.circular(4),
                          ),
                          child: pw.Text(
                            p.pagado ? 'PAGADO' : 'Pendiente',
                            style: const pw.TextStyle(
                              fontSize: 8,
                              color: PdfColors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              
              // Productos del pedido
              if (p.productos.isNotEmpty) ...[
                pw.SizedBox(height: 6),
                pw.Container(
                  padding: const pw.EdgeInsets.all(10),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.grey300, width: 0.5),
                    borderRadius: pw.BorderRadius.circular(6),
                  ),
                  child: pw.Column(
                    children: p.productos.map((prod) {
                      return pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(vertical: 3),
                        child: pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Expanded(
                              flex: 3,
                              child: pw.Text(
                                prod.nombre,
                                style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey800),
                              ),
                            ),
                            pw.SizedBox(width: 8),
                            pw.Text(
                              '${prod.cantidad % 1 == 0 ? prod.cantidad.toInt() : prod.cantidad} x ${fmt.format(prod.precioUnitario)}',
                              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
                            ),
                            pw.SizedBox(width: 12),
                            pw.SizedBox(
                              width: 70,
                              child: pw.Text(
                                fmt.format(prod.subtotal),
                                style: pw.TextStyle(
                                  fontSize: 10,
                                  fontWeight: pw.FontWeight.bold,
                                  color: PdfColors.grey900,
                                ),
                                textAlign: pw.TextAlign.right,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
              
              // Notas si existen
              if (p.notas != null && p.notas!.isNotEmpty) ...[
                pw.SizedBox(height: 4),
                pw.Container(
                  padding: const pw.EdgeInsets.all(8),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.blue50,
                    borderRadius: pw.BorderRadius.circular(4),
                  ),
                  child: pw.Text(
                    'Nota: ${p.notas}',
                    style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
                  ),
                ),
              ],
              
              pw.SizedBox(height: 16),
            ],
          ),
        );
      }
      
      contenido.add(pw.SizedBox(height: 14));
    }

    // Pagos
    if (pagos.isNotEmpty) {
      contenido.add(
        pw.Text(
          'PAGOS (${pagos.length})',
          style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
        ),
      );
      contenido.add(pw.SizedBox(height: 12));
      contenido.add(
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
          columnWidths: {
            0: const pw.FlexColumnWidth(2),
            1: const pw.FlexColumnWidth(1.2),
            2: const pw.FlexColumnWidth(1.5),
            3: const pw.FlexColumnWidth(1.2),
          },
          children: [
            // Header
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: PdfColors.grey200),
              children: [
                _buildTableCell('Fecha', isHeader: true),
                _buildTableCell('Tipo', isHeader: true, align: pw.TextAlign.center),
                _buildTableCell('Monto', isHeader: true, align: pw.TextAlign.right),
                _buildTableCell('Estado', isHeader: true, align: pw.TextAlign.center),
              ],
            ),
            // Rows
            ...pagos.map((p) {
              final fecha = p.fecha != null
                  ? dateFmt.format(DateTime.parse(p.fecha!))
                  : '-';
              final tipo = p.tipo == 'tienda' ? 'Tienda' : 'Yape';
              final estado = p.esYapePendiente ? 'Pendiente' : 'Confirmado';
              return pw.TableRow(
                children: [
                  _buildTableCell(fecha, fontSize: 10),
                  _buildTableCell(tipo, fontSize: 10, align: pw.TextAlign.center),
                  _buildTableCell(fmt.format(p.monto), fontSize: 10, align: pw.TextAlign.right),
                  _buildTableCell(
                    estado,
                    fontSize: 9,
                    align: pw.TextAlign.center,
                    color: p.esYapePendiente ? PdfColors.orange700 : PdfColors.green700,
                  ),
                ],
              );
            }),
          ],
        ),
      );
    }

    // Agregar página con todo el contenido (con wrap automático)
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (context) => contenido,
        footer: (context) => pw.Column(
          children: [
            pw.Divider(color: PdfColors.grey400),
            pw.SizedBox(height: 10),
            pw.Text(
              'Documento generado automaticamente - $nombreBodega',
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey500),
              textAlign: pw.TextAlign.center,
            ),
          ],
        ),
      ),
    );

    // Guardar PDF
    final output = Platform.isWindows
        ? await getApplicationDocumentsDirectory()
        : await getTemporaryDirectory();
    
    final fileName = 'estado_cuenta_${cliente.nombre.replaceAll(' ', '_')}_${DateFormat('yyyyMMdd_HHmmss').format(now)}.pdf';
    final file = File('${output.path}/$fileName');
    await file.writeAsBytes(await pdf.save());
    
    return file;
  }

  static pw.Widget _buildTableCell(
    String text, {
    bool isHeader = false,
    double fontSize = 10,
    pw.TextAlign align = pw.TextAlign.left,
    PdfColor? color,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: fontSize,
          fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: color ?? (isHeader ? PdfColors.grey800 : PdfColors.grey900),
        ),
        textAlign: align,
      ),
    );
  }

  /// Genera un reporte general de todos los clientes con deuda
  static Future<File> generarReporteGeneral({
    required Map<int, Cliente> clientes,
    required Map<int, double> deudas,
    required String nombreBodega,
    required double totalDeudas,
    required Map<String, dynamic> resumenDia,
  }) async {
    final pdf = pw.Document();
    final fmt = NumberFormat.currency(locale: 'es_PE', symbol: 'S/ ', decimalDigits: 2);
    final now = DateTime.now();
    final dateFmt = DateFormat('dd/MM/yyyy', 'es_PE');

    // Ordenar clientes por deuda (mayor a menor)
    final clientesOrdenados = deudas.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            // Header
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      nombreBodega,
                      style: pw.TextStyle(
                        fontSize: 24,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'Reporte General de Deudas',
                      style: const pw.TextStyle(fontSize: 14, color: PdfColors.grey700),
                    ),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      dateFmt.format(now),
                      style: const pw.TextStyle(fontSize: 12),
                    ),
                    pw.Text(
                      DateFormat('HH:mm', 'es_PE').format(now),
                      style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
                    ),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 20),
            pw.Divider(thickness: 2),
            pw.SizedBox(height: 20),

            // Resumen general
            pw.Row(
              children: [
                pw.Expanded(
                  child: pw.Container(
                    padding: const pw.EdgeInsets.all(16),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.red50,
                      borderRadius: pw.BorderRadius.circular(8),
                      border: pw.Border.all(color: PdfColors.red300),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'Total en Deuda',
                          style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          fmt.format(totalDeudas),
                          style: pw.TextStyle(
                            fontSize: 22,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.red900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                pw.SizedBox(width: 12),
                pw.Expanded(
                  child: pw.Container(
                    padding: const pw.EdgeInsets.all(16),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.blue50,
                      borderRadius: pw.BorderRadius.circular(8),
                      border: pw.Border.all(color: PdfColors.blue300),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'Clientes con Deuda',
                          style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          '${clientesOrdenados.length}',
                          style: pw.TextStyle(
                            fontSize: 22,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.blue900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            pw.SizedBox(height: 20),

            // Resumen del dia
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey100,
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                children: [
                  pw.Column(
                    children: [
                      pw.Text('Fiado hoy', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600)),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        fmt.format(resumenDia['total_fiado']),
                        style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.red700),
                      ),
                    ],
                  ),
                  pw.Column(
                    children: [
                      pw.Text('Cobrado hoy', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600)),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        fmt.format(resumenDia['total_cobrado']),
                        style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.green700),
                      ),
                    ],
                  ),
                  pw.Column(
                    children: [
                      pw.Text('Yapes pendientes', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600)),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        fmt.format(resumenDia['yape_pendiente']),
                        style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.purple700),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            pw.SizedBox(height: 24),

            // Lista de clientes con deuda
            pw.Text(
              'Detalle de Deudas por Cliente',
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 10),

            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300),
              columnWidths: {
                0: const pw.FlexColumnWidth(1),
                1: const pw.FlexColumnWidth(2),
                2: const pw.FlexColumnWidth(1.5),
                3: const pw.FlexColumnWidth(1.5),
              },
              children: [
                // Header
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey100),
                  children: [
                    _buildTableCell('#', isHeader: true, align: pw.TextAlign.center),
                    _buildTableCell('Cliente', isHeader: true),
                    _buildTableCell('Telefono', isHeader: true),
                    _buildTableCell('Deuda', isHeader: true, align: pw.TextAlign.right),
                  ],
                ),
                // Rows
                ...clientesOrdenados.asMap().entries.map((entry) {
                  final index = entry.key + 1;
                  final clienteId = entry.value.key;
                  final deuda = entry.value.value;
                  final cliente = clientes[clienteId];
                  
                  if (cliente == null) return pw.TableRow(children: []);
                  
                  return pw.TableRow(
                    children: [
                      _buildTableCell('$index', fontSize: 9, align: pw.TextAlign.center),
                      _buildTableCell(cliente.nombre, fontSize: 9),
                      _buildTableCell(cliente.telefono ?? '-', fontSize: 9),
                      _buildTableCell(
                        fmt.format(deuda),
                        fontSize: 9,
                        align: pw.TextAlign.right,
                        color: deuda > 50 ? PdfColors.red700 : PdfColors.orange700,
                      ),
                    ],
                  );
                }),
              ],
            ),

            pw.Spacer(),

            // Footer
            pw.Divider(),
            pw.SizedBox(height: 8),
            pw.Text(
              'Documento generado automaticamente - $nombreBodega',
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
              textAlign: pw.TextAlign.center,
            ),
          ],
        ),
      ),
    );

    // Guardar PDF
    final output = Platform.isWindows
        ? await getApplicationDocumentsDirectory()
        : await getTemporaryDirectory();
    
    final fileName = 'reporte_general_${DateFormat('yyyyMMdd_HHmmss').format(now)}.pdf';
    final file = File('${output.path}/$fileName');
    await file.writeAsBytes(await pdf.save());
    
    return file;
  }
}
