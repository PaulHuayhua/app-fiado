class Configuracion {
  final String clave;
  final String valor;

  Configuracion({required this.clave, required this.valor});

  factory Configuracion.fromMap(Map<String, dynamic> map) => Configuracion(
        clave: map['clave'] as String,
        valor: map['valor'] as String,
      );

  Map<String, dynamic> toMap() => {'clave': clave, 'valor': valor};
}
