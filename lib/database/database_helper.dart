import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/cliente.dart';
import '../models/pedido.dart';
import '../models/producto_pedido.dart';
import '../models/pago.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _db;

  Future<Database> get database async {
    _db ??= await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'bodega_fiado.db');
    return openDatabase(
      path,
      version: 2,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  /// Migración de v1 → v2: agrega columna pagado a pedidos
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
          'ALTER TABLE pedidos ADD COLUMN pagado INTEGER DEFAULT 0');
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE clientes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre TEXT NOT NULL,
        telefono TEXT,
        direccion TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    await db.execute('''
      CREATE TABLE pedidos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        cliente_id INTEGER NOT NULL,
        total REAL NOT NULL,
        fecha TEXT DEFAULT CURRENT_TIMESTAMP,
        notas TEXT,
        pagado INTEGER DEFAULT 0,
        FOREIGN KEY (cliente_id) REFERENCES clientes(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE productos_pedido (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        pedido_id INTEGER NOT NULL,
        nombre TEXT NOT NULL,
        cantidad REAL NOT NULL,
        precio_unitario REAL NOT NULL,
        subtotal REAL NOT NULL,
        FOREIGN KEY (pedido_id) REFERENCES pedidos(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE pagos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        cliente_id INTEGER NOT NULL,
        monto REAL NOT NULL,
        tipo TEXT NOT NULL,
        yape_confirmado INTEGER DEFAULT 0,
        fecha TEXT DEFAULT CURRENT_TIMESTAMP,
        notas TEXT,
        FOREIGN KEY (cliente_id) REFERENCES clientes(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE configuracion (
        clave TEXT PRIMARY KEY,
        valor TEXT NOT NULL
      )
    ''');

    // Seeds iniciales de configuración
    await db.execute(
        "INSERT OR IGNORE INTO configuracion VALUES ('dias_alerta_deuda', '14')");
    await db.execute(
        "INSERT OR IGNORE INTO configuracion VALUES ('nombre_bodega', 'Mi Bodega')");
  }

  // ─── CLIENTES ────────────────────────────────────────────────────────────────

  Future<List<Cliente>> obtenerClientes() async {
    final db = await database;
    final rows = await db.query('clientes', orderBy: 'nombre ASC');
    return rows.map(Cliente.fromMap).toList();
  }

  Future<Cliente?> obtenerClientePorId(int id) async {
    final db = await database;
    final rows =
        await db.query('clientes', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return Cliente.fromMap(rows.first);
  }

  Future<int> insertarCliente(Cliente cliente) async {
    final db = await database;
    // Usar fecha/hora local en vez de CURRENT_TIMESTAMP
    final clienteMap = cliente.toMap();
    clienteMap['created_at'] = DateTime.now().toIso8601String();
    return db.insert('clientes', clienteMap);
  }

  Future<void> actualizarCliente(Cliente cliente) async {
    final db = await database;
    await db.update('clientes', cliente.toMap(),
        where: 'id = ?', whereArgs: [cliente.id]);
  }

  /// Elimina cliente solo si su deuda es 0
  Future<bool> eliminarCliente(int clienteId) async {
    final deuda = await obtenerDeudaCliente(clienteId);
    if (deuda > 0) return false;
    final db = await database;
    await db.delete('clientes', where: 'id = ?', whereArgs: [clienteId]);
    return true;
  }

  // ─── DEUDA ───────────────────────────────────────────────────────────────────

  /// deuda = SUM(pedidos) − SUM(pagos confirmados)
  /// Yapes no confirmados NO descuentan.
  Future<double> obtenerDeudaCliente(int clienteId) async {
    final db = await database;

    final pedidosResult = await db.rawQuery(
      'SELECT COALESCE(SUM(total), 0) as total FROM pedidos WHERE cliente_id = ?',
      [clienteId],
    );
    final totalPedidos =
        (pedidosResult.first['total'] as num?)?.toDouble() ?? 0.0;

    final pagosResult = await db.rawQuery(
      '''SELECT COALESCE(SUM(monto), 0) as total FROM pagos
         WHERE cliente_id = ?
           AND (tipo = 'tienda' OR (tipo = 'yape' AND yape_confirmado = 1))''',
      [clienteId],
    );
    final totalPagos =
        (pagosResult.first['total'] as num?)?.toDouble() ?? 0.0;

    final deuda = totalPedidos - totalPagos;
    return deuda < 0 ? 0 : deuda;
  }

  /// Retorna mapa clienteId → deuda para todos los clientes con deuda > 0
  Future<Map<int, double>> obtenerDeudasTodos() async {
    final db = await database;
    final pedidosRows = await db.rawQuery(
        'SELECT cliente_id, COALESCE(SUM(total), 0) as total FROM pedidos GROUP BY cliente_id');
    final pagosRows = await db.rawQuery(
        '''SELECT cliente_id, COALESCE(SUM(monto), 0) as total FROM pagos
           WHERE tipo = 'tienda' OR (tipo = 'yape' AND yape_confirmado = 1)
           GROUP BY cliente_id''');

    final Map<int, double> pedidosMap = {};
    for (final row in pedidosRows) {
      pedidosMap[row['cliente_id'] as int] =
          (row['total'] as num).toDouble();
    }
    final Map<int, double> pagosMap = {};
    for (final row in pagosRows) {
      pagosMap[row['cliente_id'] as int] =
          (row['total'] as num).toDouble();
    }

    final Map<int, double> deudas = {};
    for (final entry in pedidosMap.entries) {
      final deuda = entry.value - (pagosMap[entry.key] ?? 0.0);
      if (deuda > 0) deudas[entry.key] = deuda;
    }
    return deudas;
  }

  /// Fecha del pedido más antiguo que aún no está completamente saldado.
  /// Se considera "no saldado" si la deuda total del cliente > 0.
  Future<DateTime?> obtenerFechaPedidoMasAntiguo(int clienteId) async {
    final deuda = await obtenerDeudaCliente(clienteId);
    if (deuda <= 0) return null;
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT MIN(fecha) as fecha FROM pedidos WHERE cliente_id = ?',
      [clienteId],
    );
    final fechaStr = rows.first['fecha'] as String?;
    if (fechaStr == null) return null;
    return DateTime.tryParse(fechaStr);
  }

  // ─── PEDIDOS ─────────────────────────────────────────────────────────────────

  Future<List<Pedido>> obtenerPedidosCliente(int clienteId) async {
    final db = await database;
    final rows = await db.query('pedidos',
        where: 'cliente_id = ?',
        whereArgs: [clienteId],
        orderBy: 'fecha DESC');
    final pedidos = rows.map(Pedido.fromMap).toList();
    // Cargar productos de cada pedido
    for (int i = 0; i < pedidos.length; i++) {
      final productos = await obtenerProductosPedido(pedidos[i].id!);
      pedidos[i] = Pedido(
        id: pedidos[i].id,
        clienteId: pedidos[i].clienteId,
        total: pedidos[i].total,
        fecha: pedidos[i].fecha,
        notas: pedidos[i].notas,
        pagado: pedidos[i].pagado,
        productos: productos,
      );
    }
    return pedidos;
  }

  Future<int> insertarPedido(Pedido pedido, List<ProductoPedido> productos) async {
    final db = await database;
    return db.transaction((txn) async {
      // Usar fecha/hora local en vez de CURRENT_TIMESTAMP
      final pedidoMap = pedido.toMap();
      pedidoMap['fecha'] = DateTime.now().toIso8601String();
      
      final pedidoId = await txn.insert('pedidos', pedidoMap);
      for (final p in productos) {
        final prod = ProductoPedido(
          pedidoId: pedidoId,
          nombre: p.nombre,
          cantidad: p.cantidad,
          precioUnitario: p.precioUnitario,
          subtotal: p.subtotal,
        );
        await txn.insert('productos_pedido', prod.toMap());
      }
      return pedidoId;
    });
  }

  /// Marca o desmarca un pedido como pagado individualmente
  Future<void> marcarPedidoPagado(int pedidoId, bool pagado) async {
    final db = await database;
    await db.update(
      'pedidos',
      {'pagado': pagado ? 1 : 0},
      where: 'id = ?',
      whereArgs: [pedidoId],
    );
  }

  /// Actualiza un pedido y reemplaza todos sus productos
  Future<void> actualizarPedido(Pedido pedido, List<ProductoPedido> productos) async {
    final db = await database;
    await db.transaction((txn) async {
      // Actualizar total y notas del pedido
      await txn.update(
        'pedidos',
        {'total': pedido.total, 'notas': pedido.notas},
        where: 'id = ?',
        whereArgs: [pedido.id],
      );
      // Eliminar productos anteriores y reinsertar
      await txn.delete('productos_pedido',
          where: 'pedido_id = ?', whereArgs: [pedido.id]);
      for (final p in productos) {
        await txn.insert('productos_pedido', {
          'pedido_id': pedido.id,
          'nombre': p.nombre,
          'cantidad': p.cantidad,
          'precio_unitario': p.precioUnitario,
          'subtotal': p.subtotal,
        });
      }
    });
  }

  /// Elimina un pedido y todos sus productos
  Future<void> eliminarPedido(int pedidoId) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('productos_pedido',
          where: 'pedido_id = ?', whereArgs: [pedidoId]);
      await txn.delete('pedidos',
          where: 'id = ?', whereArgs: [pedidoId]);
    });
  }

  // ─── PRODUCTOS DE PEDIDO ─────────────────────────────────────────────────────

  Future<List<ProductoPedido>> obtenerProductosPedido(int pedidoId) async {
    final db = await database;
    final rows = await db.query('productos_pedido',
        where: 'pedido_id = ?', whereArgs: [pedidoId]);
    return rows.map(ProductoPedido.fromMap).toList();
  }

  // ─── PAGOS ───────────────────────────────────────────────────────────────────

  Future<List<Pago>> obtenerPagosCliente(int clienteId) async {
    final db = await database;
    final rows = await db.query('pagos',
        where: 'cliente_id = ?',
        whereArgs: [clienteId],
        orderBy: 'fecha DESC');
    return rows.map(Pago.fromMap).toList();
  }

  Future<int> registrarPago(Pago pago) async {
    final db = await database;
    // Usar fecha/hora local en vez de CURRENT_TIMESTAMP
    final pagoMap = pago.toMap();
    pagoMap['fecha'] = DateTime.now().toIso8601String();
    return db.insert('pagos', pagoMap);
  }

  /// Confirma un Yape pendiente → descuenta de la deuda
  Future<void> confirmarYape(int pagoId) async {
    final db = await database;
    await db.update(
      'pagos',
      {'yape_confirmado': 1},
      where: 'id = ?',
      whereArgs: [pagoId],
    );
  }

  /// Yapes pendientes de todos los clientes (para HomeScreen)
  Future<List<Map<String, dynamic>>> obtenerYapesPendientes() async {
    final db = await database;
    return db.rawQuery('''
      SELECT p.*, c.nombre as cliente_nombre
      FROM pagos p
      JOIN clientes c ON c.id = p.cliente_id
      WHERE p.tipo = 'yape' AND p.yape_confirmado = 0
      ORDER BY p.fecha DESC
    ''');
  }

  /// Elimina un pago
  Future<void> eliminarPago(int pagoId) async {
    final db = await database;
    await db.delete('pagos', where: 'id = ?', whereArgs: [pagoId]);
  }

  // ─── REPORTES ────────────────────────────────────────────────────────────────

  /// Resumen de un día específico (formato 'yyyy-MM-dd')
  Future<Map<String, dynamic>> obtenerResumenDia(String fecha) async {
    final db = await database;

    // Total fiado ese día - usar SUBSTR para extraer solo la fecha
    final fiadoRows = await db.rawQuery(
      "SELECT COALESCE(SUM(total), 0) as total FROM pedidos WHERE SUBSTR(fecha, 1, 10) = ?",
      [fecha],
    );
    final totalFiado =
        (fiadoRows.first['total'] as num?)?.toDouble() ?? 0.0;

    // Total cobrado ese día (tienda + yape confirmado)
    final cobradoRows = await db.rawQuery(
      '''SELECT COALESCE(SUM(monto), 0) as total FROM pagos
         WHERE SUBSTR(fecha, 1, 10) = ?
           AND (tipo = 'tienda' OR (tipo = 'yape' AND yape_confirmado = 1))''',
      [fecha],
    );
    final totalCobrado =
        (cobradoRows.first['total'] as num?)?.toDouble() ?? 0.0;

    // Yapes prometidos ese día sin confirmar
    final yapeRows = await db.rawQuery(
      '''SELECT COALESCE(SUM(monto), 0) as total FROM pagos
         WHERE SUBSTR(fecha, 1, 10) = ? AND tipo = 'yape' AND yape_confirmado = 0''',
      [fecha],
    );
    final totalYapePendiente =
        (yapeRows.first['total'] as num?)?.toDouble() ?? 0.0;

    // Movimientos del día: pedidos
    final pedidosRows = await db.rawQuery(
      '''SELECT p.id, p.total, p.fecha, c.nombre as cliente_nombre, 'pedido' as tipo_mov
         FROM pedidos p
         JOIN clientes c ON c.id = p.cliente_id
         WHERE SUBSTR(p.fecha, 1, 10) = ?
         ORDER BY p.fecha DESC''',
      [fecha],
    );

    // Movimientos del día: pagos
    final pagosRows = await db.rawQuery(
      '''SELECT pg.id, pg.monto as total, pg.fecha, pg.tipo, pg.yape_confirmado,
                c.nombre as cliente_nombre, 'pago' as tipo_mov
         FROM pagos pg
         JOIN clientes c ON c.id = pg.cliente_id
         WHERE SUBSTR(pg.fecha, 1, 10) = ?
         ORDER BY pg.fecha DESC''',
      [fecha],
    );

    return {
      'total_fiado': totalFiado,
      'total_cobrado': totalCobrado,
      'yape_pendiente': totalYapePendiente,
      'pedidos': pedidosRows,
      'pagos': pagosRows,
    };
  }

  // ─── CONFIGURACIÓN ───────────────────────────────────────────────────────────

  Future<String?> obtenerConfig(String clave) async {
    final db = await database;
    final rows = await db
        .query('configuracion', where: 'clave = ?', whereArgs: [clave]);
    if (rows.isEmpty) return null;
    return rows.first['valor'] as String?;
  }

  Future<void> guardarConfig(String clave, String valor) async {
    final db = await database;
    await db.insert(
      'configuracion',
      {'clave': clave, 'valor': valor},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Ruta del archivo de base de datos (para exportar)
  Future<String> obtenerRutaDb() async {
    final dbPath = await getDatabasesPath();
    return join(dbPath, 'bodega_fiado.db');
  }
}
