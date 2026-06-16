class Pago {
  final int? id;
  final int clienteId;
  final double monto;
  /// "tienda" o "yape"
  final String tipo;
  /// 0 = pendiente, 1 = confirmado
  final int yapeConfirmado;
  final String? fecha;
  final String? notas;

  Pago({
    this.id,
    required this.clienteId,
    required this.monto,
    required this.tipo,
    this.yapeConfirmado = 0,
    this.fecha,
    this.notas,
  });

  bool get esTienda => tipo == 'tienda';
  bool get esYapePendiente => tipo == 'yape' && yapeConfirmado == 0;
  bool get esYapeConfirmado => tipo == 'yape' && yapeConfirmado == 1;

  factory Pago.fromMap(Map<String, dynamic> map) => Pago(
        id: map['id'] as int?,
        clienteId: map['cliente_id'] as int,
        monto: (map['monto'] as num).toDouble(),
        tipo: map['tipo'] as String,
        yapeConfirmado: map['yape_confirmado'] as int? ?? 0,
        fecha: map['fecha'] as String?,
        notas: map['notas'] as String?,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'cliente_id': clienteId,
        'monto': monto,
        'tipo': tipo,
        'yape_confirmado': yapeConfirmado,
        'notas': notas,
      };
}
