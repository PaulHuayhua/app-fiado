# Bodega Fiado

Aplicación móvil desarrollada con Flutter para gestionar ventas al crédito en pequeñas bodegas y negocios.

Funciona completamente offline utilizando SQLite como base de datos local, sin necesidad de backend, autenticación ni conexión a internet.

---

## El problema que resuelve

Muchos pequeños negocios en Perú gestionan los créditos de sus clientes de forma manual, en cuadernos o de memoria. Esto genera:

- Errores en el cálculo de deudas
- Pérdida de registros
- Falta de control sobre pagos pendientes
- Dificultad para hacer seguimiento a clientes morosos

Bodega Fiado digitaliza este proceso de forma simple y accesible desde cualquier celular Android, sin depender de internet ni de servicios externos.

---

## Características

- Gestión de clientes con historial completo
- Registro de ventas al crédito por cliente
- Registro de pagos con soporte para Yape (pendiente / confirmado)
- Cálculo automático de deuda en tiempo real
- Generación de reportes exportables en PDF
- Alertas por días sin pago (configurable)
- Funcionamiento completamente offline

---

## Reglas de negocio

```
Deuda = Total de pedidos − Total de pagos confirmados
```

- Los pagos por Yape pendientes de confirmación no descuentan la deuda
- No se permite registrar un pago mayor que la deuda actual del cliente
- No se puede eliminar un cliente que tenga deuda pendiente
- Los días de alerta por falta de pago son configurables desde la app

---

## Tecnologías

| Tecnología | Uso |
|---|---|
| Flutter 3.0+ | Framework UI multiplataforma |
| Dart | Lenguaje principal |
| SQLite | Base de datos local (offline-first) |
| Provider | Gestión de estado |
| PDF package | Generación de reportes |

---

## Estructura del proyecto

```
lib/
├── database/
│   └── database_helper.dart     # Configuración y queries SQLite
├── models/                      # Entidades: Cliente, Pedido, Pago
├── providers/                   # Estado global con Provider
├── screens/                     # Vistas: clientes, pedidos, pagos
├── services/                    # Lógica de negocio y cálculos
├── widgets/                     # Componentes reutilizables
└── main.dart                    # Punto de entrada
```

---

## Requisitos

- Flutter SDK 3.0 o superior
- Android SDK
- Dispositivo físico o emulador Android

---

## Instalación

Clonar el repositorio:

```bash
git clone https://github.com/PaulHuayhua/app-fiado.git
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

---

## Generar APK de producción

```bash
flutter build apk --release
```

El APK generado estará disponible en:

```
build/app/outputs/flutter-apk/app-release.apk
```

---

## Roadmap

- Sincronización opcional con la nube
- Soporte para múltiples sucursales
- Versión iOS
- Backup automático de datos
- Exportación a Excel

---

## Autor

Paul Huayhua — [github.com/PaulHuayhua](https://github.com/PaulHuayhua)
