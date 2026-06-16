import 'package:flutter/foundation.dart';
import '../database/database_helper.dart';

class ConfiguracionProvider extends ChangeNotifier {
  final _db = DatabaseHelper();

  int _diasAlertaDeuda = 14;
  String _nombreBodega = 'Mi Bodega';

  int get diasAlertaDeuda => _diasAlertaDeuda;
  String get nombreBodega => _nombreBodega;

  Future<void> cargar() async {
    final dias = await _db.obtenerConfig('dias_alerta_deuda');
    final nombre = await _db.obtenerConfig('nombre_bodega');
    _diasAlertaDeuda = int.tryParse(dias ?? '14') ?? 14;
    _nombreBodega = nombre ?? 'Mi Bodega';
    notifyListeners();
  }

  Future<void> guardarDiasAlerta(int dias) async {
    _diasAlertaDeuda = dias;
    await _db.guardarConfig('dias_alerta_deuda', dias.toString());
    notifyListeners();
  }

  Future<void> guardarNombreBodega(String nombre) async {
    _nombreBodega = nombre;
    await _db.guardarConfig('nombre_bodega', nombre);
    notifyListeners();
  }
}
