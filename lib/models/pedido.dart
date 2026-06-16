import 'producto_pedido.dart';

class Pedido {
  final int? id;
  final int clienteId;
  final double total;
  final String? fecha;
  final String? notas;
  final bool pagado;
  final List<ProductoPedido> productos;

  Pedido({
    this.id,
    required this.clienteId,
    required this.total,
    this.fecha,
    this.notas,
    this.pagado = false,
    this.productos = const [],
  });

  factory Pedido.fromMap(Map<String, dynamic> map) => Pedido(
        id: map['id'] as int?,
        clienteId: map['cliente_id'] as int,
        total: (map['total'] as num).toDouble(),
        fecha: map['fecha'] as String?,
        notas: map['notas'] as String?,
        pagado: (map['pagado'] as int? ?? 0) == 1,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'cliente_id': clienteId,
        'total': total,
        'notas': notas,
        'pagado': pagado ? 1 : 0,
      };
}
