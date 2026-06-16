# Bodega Fiado

Bodega Fiado es una aplicación móvil desarrollada con Flutter para gestionar ventas al crédito ("fiado") en pequeñas bodegas o negocios.

La aplicación funciona completamente **offline**, utilizando **SQLite** como base de datos local, sin necesidad de backend, autenticación o conexión a Internet.

## Descripción

El objetivo del proyecto es facilitar el registro y seguimiento de clientes, pedidos y pagos, automatizando el cálculo de deudas y permitiendo llevar un mejor control de las ventas realizadas a crédito.

## Características

* Gestión de clientes.
* Registro de pedidos fiados.
* Registro de pagos realizados por los clientes.
* Cálculo automático de la deuda pendiente.
* Generación de reportes en formato PDF.
* Configuración de alertas por días sin pago.
* Funcionamiento completamente offline.

## Tecnologías utilizadas

* Flutter
* Dart
* SQLite
* Provider
* PDF

## Requisitos

* Flutter SDK 3.0 o superior.
* Android SDK.
* Dispositivo físico o emulador Android.

## Instalación

Clonar el repositorio:

```bash
git clone https://github.com/tu-usuario/app-fiado.git
cd app-fiado
```

Instalar dependencias:

```bash
flutter pub get
```

Verificar dispositivos disponibles:

```bash
flutter devices
```

Ejecutar la aplicación:

```bash
flutter run
```

## Generar APK

Para generar una versión de producción:

```bash
flutter build apk --release
```

El archivo generado estará disponible en:

```text
build/app/outputs/flutter-apk/app-release.apk
```

## Estructura del proyecto

```text
lib/
├── database/
│   └── database_helper.dart
├── models/
├── providers/
├── screens/
├── services/
├── widgets/
└── main.dart
```

## Reglas de negocio

* La deuda de un cliente se calcula como:

```text
Deuda = Total de pedidos - Total de pagos confirmados
```

* Los pagos por Yape pendientes de confirmación no descuentan la deuda.
* No se permite registrar un pago mayor que la deuda actual del cliente.
* No se puede eliminar un cliente que tenga deuda pendiente.
* El número de días para mostrar alertas por falta de pago es configurable desde la aplicación.

## Estado del proyecto

La aplicación corresponde a un **MVP funcional**, implementando las funcionalidades esenciales para la gestión de fiados en una bodega de manera local y sin dependencias externas.
