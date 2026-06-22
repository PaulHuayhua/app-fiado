class ProductoPedido {
  final int? id;
  final int pedidoId;
  final String nombre;
  final double cantidad;
  final double precioUnitario;
  final double subtotal;

  ProductoPedido({
    this.id,
    required this.pedidoId,
    required this.nombre,
    required this.cantidad,
    required this.precioUnitario,
    required this.subtotal,
  });

  factory ProductoPedido.fromMap(Map<String, dynamic> map) => ProductoPedido(
        id: map['id'] as int?,
        pedidoId: map['pedido_id'] as int,
        nombre: map['nombre'] as String,
        cantidad: (map['cantidad'] as num).toDouble(),
        precioUnitario: (map['precio_unitario'] as num).toDouble(),
        subtotal: (map['subtotal'] as num).toDouble(),
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'pedido_id': pedidoId,
        'nombre': nombre,
        'cantidad': cantidad,
        'precio_unitario': precioUnitario,
        'subtotal': subtotal,
      };
}
