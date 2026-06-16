import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import '../providers/configuracion_provider.dart';
import '../database/database_helper.dart';

class ConfiguracionScreen extends StatelessWidget {
  const ConfiguracionScreen({super.key});

  Future<void> _editarNombreBodega(BuildContext context) async {
    final cfg = context.read<ConfiguracionProvider>();
    final ctrl = TextEditingController(text: cfg.nombreBodega);

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Nombre de la bodega',
          style: GoogleFonts.nunito(fontWeight: FontWeight.w700),
        ),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: 'Nombre',
          ),
          textCapitalization: TextCapitalization.words,
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () async {
              if (ctrl.text.trim().isNotEmpty) {
                await cfg.guardarNombreBodega(ctrl.text.trim());
                if (ctx.mounted) Navigator.pop(ctx);
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  Future<void> _editarDiasAlerta(BuildContext context) async {
    final cfg = context.read<ConfiguracionProvider>();
    final ctrl =
        TextEditingController(text: cfg.diasAlertaDeuda.toString());

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Días para alerta de deuda',
          style: GoogleFonts.nunito(fontWeight: FontWeight.w700),
        ),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: 'Días',
            helperText: 'Mínimo 1, máximo 90',
          ),
          keyboardType: TextInputType.number,
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () async {
              final dias = int.tryParse(ctrl.text);
              if (dias != null && dias >= 1 && dias <= 90) {
                await cfg.guardarDiasAlerta(dias);
                if (ctx.mounted) Navigator.pop(ctx);
              } else {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  SnackBar(
                    content: const Text('Los días deben estar entre 1 y 90.'),
                    backgroundColor: const Color(0xFFDC2626),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  Future<void> _exportarDb(BuildContext context) async {
    try {
      final dbPath = await DatabaseHelper().obtenerRutaDb();
      final dbFile = File(dbPath);
      if (!await dbFile.exists()) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('No se encontró la base de datos.'),
              backgroundColor: const Color(0xFFDC2626),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return;
      }

      // En Windows, usar la carpeta de Documentos del usuario
      String destino;
      if (Platform.isWindows) {
        final userProfile = Platform.environment['USERPROFILE'];
        if (userProfile == null) {
          throw Exception('No se pudo obtener la carpeta del usuario');
        }
        final documentsPath = '$userProfile\\Documents';
        destino = '$documentsPath\\bodega_fiado_backup.db';
      } else {
        // Android: usar almacenamiento externo
        final downloadsDir = await getExternalStorageDirectory();
        if (downloadsDir == null) {
          throw Exception('No se pudo acceder al almacenamiento externo');
        }
        destino = '${downloadsDir.path}/bodega_fiado_backup.db';
      }

      await dbFile.copy(destino);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.white),
                    SizedBox(width: 8),
                    Text('Base de datos exportada'),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  destino,
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
            backgroundColor: const Color(0xFF111827),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al exportar: $e'),
            backgroundColor: const Color(0xFFDC2626),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cfg = context.watch<ConfiguracionProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Configuración',
          style: GoogleFonts.nunito(
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: ListView(
        children: [
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(Icons.store, color: Color(0xFF111827)),
            title: Text(
              'Nombre de mi bodega',
              style: GoogleFonts.nunito(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(cfg.nombreBodega),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _editarNombreBodega(context),
          ),
          const Divider(height: 1, indent: 72),
          ListTile(
            leading: const Icon(Icons.schedule, color: Color(0xFF111827)),
            title: Text(
              'Días para alerta de deuda',
              style: GoogleFonts.nunito(fontWeight: FontWeight.w600),
            ),
            subtitle: Text('${cfg.diasAlertaDeuda} días'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _editarDiasAlerta(context),
          ),
          const Divider(height: 24, thickness: 8),
          ListTile(
            leading: const Icon(Icons.download, color: Color(0xFF111827)),
            title: Text(
              'Exportar base de datos',
              style: GoogleFonts.nunito(fontWeight: FontWeight.w600),
            ),
            subtitle: const Text('Copia de seguridad de todos los datos'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _exportarDb(context),
          ),
          const Divider(height: 24, thickness: 8),
          ListTile(
            leading: const Icon(Icons.info_outline, color: Color(0xFF111827)),
            title: Text(
              'Acerca de',
              style: GoogleFonts.nunito(fontWeight: FontWeight.w600),
            ),
            subtitle: const Text('Bodega Fiado v1.0.0'),
          ),
        ],
      ),
    );
  }
}
