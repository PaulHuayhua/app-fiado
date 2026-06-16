import 'package:flutter/foundation.dart';
import '../database/database_helper.dart';
import '../models/pago.dart';

class PagosProvider extends ChangeNotifier {
  final _db = DatabaseHelper();

  List<Pago> _pagos = [];
  List<Map<String, dynamic>> _yapesPendientes = [];
  int? _clienteIdCargado;

  List<Pago> get pagos => _pagos;
  List<Map<String, dynamic>> get yapesPendientes => _yapesPendientes;

  Future<void> cargarPagosCliente(int clienteId) async {
    _clienteIdCargado = clienteId;
    _pagos = await _db.obtenerPagosCliente(clienteId);
    notifyListeners();
  }

  Future<void> cargarYapesPendientes() async {
    _yapesPendientes = await _db.obtenerYapesPendientes();
    notifyListeners();
  }

  Future<void> registrarPago(Pago pago) async {
    await _db.registrarPago(pago);
    if (_clienteIdCargado == pago.clienteId) {
      await cargarPagosCliente(pago.clienteId);
    }
    await cargarYapesPendientes();
  }

  Future<void> confirmarYape(int pagoId) async {
    await _db.confirmarYape(pagoId);
    // Recargar pagos del cliente actual si aplica
    if (_clienteIdCargado != null) {
      await cargarPagosCliente(_clienteIdCargado!);
    }
    await cargarYapesPendientes();
  }

  Future<void> eliminarPago(int pagoId, int clienteId) async {
    await _db.eliminarPago(pagoId);
    if (_clienteIdCargado == clienteId) {
      await cargarPagosCliente(clienteId);
    }
    await cargarYapesPendientes();
  }
}
