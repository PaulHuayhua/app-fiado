import 'package:flutter/foundation.dart';
import '../database/database_helper.dart';
import '../models/cliente.dart';

class ClientesProvider extends ChangeNotifier {
  final _db = DatabaseHelper();

  List<Cliente> _clientes = [];
  Map<int, double> _deudas = {};

  List<Cliente> get clientes => _clientes;
  Map<int, double> get deudas => _deudas;

  double deudaDeCliente(int clienteId) => _deudas[clienteId] ?? 0.0;

  Future<void> cargar() async {
    _clientes = await _db.obtenerClientes();
    _deudas = await _db.obtenerDeudasTodos();
    notifyListeners();
  }

  Future<int> agregarCliente(Cliente cliente) async {
    final id = await _db.insertarCliente(cliente);
    await cargar();
    return id;
  }

  Future<void> actualizarCliente(Cliente cliente) async {
    await _db.actualizarCliente(cliente);
    await cargar();
  }

  /// Retorna false si el cliente tiene deuda y no se puede eliminar
  Future<bool> eliminarCliente(int clienteId) async {
    final ok = await _db.eliminarCliente(clienteId);
    if (ok) await cargar();
    return ok;
  }

  Future<void> refrescarDeudas() async {
    _deudas = await _db.obtenerDeudasTodos();
    notifyListeners();
  }
}
