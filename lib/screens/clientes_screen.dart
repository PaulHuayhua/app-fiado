import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/clientes_provider.dart';
import '../models/cliente.dart';
import '../widgets/cliente_card.dart';
import '../widgets/empty_state.dart';

class ClientesScreen extends StatefulWidget {
  const ClientesScreen({super.key});

  @override
  State<ClientesScreen> createState() => _ClientesScreenState();
}

class _ClientesScreenState extends State<ClientesScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ClientesProvider>().cargar();
    });
    _searchCtrl.addListener(() {
      setState(() => _query = _searchCtrl.text.toLowerCase());
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<Cliente> _filtrar(List<Cliente> clientes) {
    if (_query.isEmpty) return clientes;
    return clientes.where((c) {
      return c.nombre.toLowerCase().contains(_query) ||
          (c.telefono?.toLowerCase().contains(_query) ?? false);
    }).toList();
  }

  Future<void> _mostrarDialogoNuevoCliente() async {
    final nombreCtrl = TextEditingController();
    final telCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom,
          left: 16,
          right: 16,
          top: 8,
        ),
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Nuevo cliente',
                style: GoogleFonts.nunito(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: nombreCtrl,
                decoration: const InputDecoration(labelText: 'Nombre *'),
                textCapitalization: TextCapitalization.words,
                autofocus: true,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Nombre requerido' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: telCtrl,
                decoration: const InputDecoration(labelText: 'Teléfono'),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;
                  final cliente = Cliente(
                    nombre: nombreCtrl.text.trim(),
                    telefono: telCtrl.text.trim().isEmpty
                        ? null
                        : telCtrl.text.trim(),
                  );
                  final id = await context
                      .read<ClientesProvider>()
                      .agregarCliente(cliente);
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (mounted) context.push('/clientes/$id');
                },
                child: const Text('Guardar cliente'),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final clientesP = context.watch<ClientesProvider>();
    final filtrados = _filtrar(clientesP.clientes);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Clientes',
          style: GoogleFonts.nunito(
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add),
            tooltip: 'Agregar cliente',
            onPressed: _mostrarDialogoNuevoCliente,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Buscar por nombre o teléfono...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () => _searchCtrl.clear(),
                      )
                    : null,
              ),
            ),
          ),
          Expanded(
            child: filtrados.isEmpty
                ? EmptyState(
                    icon: _query.isEmpty
                        ? Icons.people_outline
                        : Icons.search_off,
                    title: _query.isEmpty
                        ? 'Aún no hay clientes'
                        : 'Sin resultados',
                    subtitle: _query.isEmpty
                        ? 'Toca + para agregar el primero'
                        : 'No se encontraron clientes con "$_query"',
                  )
                : ListView.builder(
                    itemCount: filtrados.length,
                    itemBuilder: (_, i) {
                      final c = filtrados[i];
                      return ClienteCard(
                        cliente: c,
                        deuda: clientesP.deudaDeCliente(c.id!),
                        onTap: () => context.push('/clientes/${c.id}'),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
