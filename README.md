# Bodega Fiado

App Android para gestión de crédito informal ("fiado") en bodega personal.
Funciona completamente offline, sin backend ni autenticación.

## Requisitos

- Flutter SDK >= 3.0.0 (canal stable)
- Android SDK con minSdkVersion 21
- Dispositivo o emulador Android conectado

## Correr el proyecto

```bash
# 1. Instalar dependencias
flutter pub get

# 2. Verificar dispositivo conectado
flutter devices

# 3. Correr la app
flutter run
```

## Generar APK para instalar en el celular

```bash
flutter build apk --release
```

El APK queda en: `build/app/outputs/flutter-apk/app-release.apk`

Cópialo al celular e instálalo (necesitas habilitar "Instalar apps de fuentes desconocidas" en Ajustes).

## Estructura del proyecto

```
lib/
├── main.dart                    # Entry point, router, providers, tema
├── database/
│   └── database_helper.dart     # Singleton SQLite con todo el CRUD
├── models/                      # Modelos de datos
├── providers/                   # Estado con ChangeNotifier
├── screens/                     # Pantallas
└── widgets/                     # Widgets reutilizables
```

## Reglas de negocio clave

- **Deuda** = SUM(pedidos) − SUM(pagos confirmados)
- Los Yapes no confirmados **no** descuentan de la deuda
- No se puede registrar un pago mayor a la deuda actual
- No se puede eliminar un cliente con deuda > 0
- La alerta de días sin pagar se configura en Ajustes (default: 14 días)
