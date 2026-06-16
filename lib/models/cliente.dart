class Cliente {
  final int? id;
  final String nombre;
  final String? telefono;
  final String? direccion;
  final String? createdAt;

  Cliente({
    this.id,
    required this.nombre,
    this.telefono,
    this.direccion,
    this.createdAt,
  });

  factory Cliente.fromMap(Map<String, dynamic> map) => Cliente(
        id: map['id'] as int?,
        nombre: map['nombre'] as String,
        telefono: map['telefono'] as String?,
        direccion: map['direccion'] as String?,
        createdAt: map['created_at'] as String?,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'nombre': nombre,
        'telefono': telefono,
        'direccion': direccion,
      };

  Cliente copyWith({
    int? id,
    String? nombre,
    String? telefono,
    String? direccion,
  }) =>
      Cliente(
        id: id ?? this.id,
        nombre: nombre ?? this.nombre,
        telefono: telefono ?? this.telefono,
        direccion: direccion ?? this.direccion,
        createdAt: createdAt,
      );
}
