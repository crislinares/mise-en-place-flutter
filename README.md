# Mise en Place — APK Flutter

App Android en español, igual al primer Mise en Place Dashboard de Cristhian.
Datos reales exportados del espacio el **2026-12-16**, cargados desde
`assets/data.json` con `rootBundle`. Sin valores inventados: lo que viene
en $0 se muestra como **$0 pendiente**.

## Entrada

Login solo con contraseña, sin correo: **1991**
(visible y tocable en la primera pantalla).

## Datos incluidos

- Recetas Maestras: **98**
- Subrecetas: **187**
- Insumos Grupo Paola: **1,278** (744 en $0 pendiente)
- Eventos & Banquetes: **3**
- Órdenes de Compra: **3**
- Renglones P&L: **5**
- KPIs: **5** · Alertas: **3** · Food cost semanal: **6 días**
- Estaciones: **1** · Precios de proveedor: **3**

## Módulos

Dashboard (KPIs, gráfica de food cost semanal, alertas, estaciones,
precios de proveedor), Recetas Maestras (buscador + ficha), Subrecetas,
Insumos (buscador, precio, stock, filtros Todos / $0 / Con precio /
Stock bajo), Eventos & Banquetes, Órdenes de Compra y P&L.

Diseño del primer Mise en Place: fondo gris muy claro cálido, tarjetas
blancas con bordes finos y radios amplios, botones pill/segmentados,
KPIs con badges pill y barras de progreso, selecciones negras con
check blanco.

## Icono

Logo enviado por Cristhian en `assets/icon.png` (1024×1024). Se muestra
en el login y el workflow genera los iconos Android
(`mipmap-*/ic_launcher.png`) con `flutter_launcher_icons` tras
`flutter create`.

## Compilar el APK

GitHub Actions: sube este proyecto a un repo, pestaña **Actions →
Build APK → Run workflow**. El workflow genera la carpeta `android/`
si no existe, instala dependencias, genera el icono y compila el APK
release. Artefacto descargable: **MiseEnPlace-APK**.

Local (con Flutter SDK instalado):

```bash
flutter create --platforms=android --project-name mise_en_place .
flutter pub get
dart run flutter_launcher_icons
flutter build apk --release
```

Nota: al correr `flutter create` en local, conserva `lib/main.dart` y
`pubspec.yaml` de este proyecto (el workflow ya lo hace solo).

Versión: 1.0.0+1
