import 'package:flutter/foundation.dart';
import '../database/database_helper.dart';
import '../models/pedido.dart';
import '../models/producto_pedido.dart';

class PedidosProvider extends ChangeNotifier {
  final _db = DatabaseHelper();

  List<Pedido> _pedidos = [];
  int? _clienteIdCargado;

  List<Pedido> get pedidos => _pedidos;

  Future<void> cargarPedidosCliente(int clienteId) async {
    _clienteIdCargado = clienteId;
    _pedidos = await _db.obtenerPedidosCliente(clienteId);
    notifyListeners();
  }

  Future<void> agregarPedido(Pedido pedido, List<ProductoPedido> productos) async {
    await _db.insertarPedido(pedido, productos);
    if (_clienteIdCargado == pedido.clienteId) {
      await cargarPedidosCliente(pedido.clienteId);
    }
  }

  Future<void> actualizarPedido(Pedido pedido, List<ProductoPedido> productos) async {
    await _db.actualizarPedido(pedido, productos);
    if (_clienteIdCargado == pedido.clienteId) {
      await cargarPedidosCliente(pedido.clienteId);
    }
  }

  Future<void> eliminarPedido(int pedidoId, int clienteId) async {
    await _db.eliminarPedido(pedidoId);
    if (_clienteIdCargado == clienteId) {
      await cargarPedidosCliente(clienteId);
    }
  }

  Future<void> marcarPagado(int pedidoId, bool pagado, int clienteId) async {
    await _db.marcarPedidoPagado(pedidoId, pagado);
    if (_clienteIdCargado == clienteId) {
      await cargarPedidosCliente(clienteId);
    }
  }
}
