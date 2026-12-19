# gastro — APK Flutter (paridad completa, estilo nativo Android)

App Android en español, rehecha para **paridad con el primer Mise en
Place Dashboard Copia** de Cristhian en Muse (no la versión reducida de
7 módulos). Versión **1.7.0+8**, 2026-12-18.

## Entrada

Login igual al final de **Dashboard Preview**: fondo **gris mate
`#C4C4C4`** plano, **sin blanco, sin tarjeta/recuadro, sin borde,
sin sombra y sin altura**; solo texto sobre el gris. Sello circular
transparente de Cristhian (`assets/logo_circular.png`) grande, a
**220 px** como máximo (68 % del ancho en pantallas chicas),
“¡Yooo, bienvenido de vuelta!”, campo **Contraseña** en gris claro
sin borde, botón negro pill **Entrar** y **1991** visible y tocable
como texto. Solo contraseña, sin correo, enlace mágico ni SSO.
Nombre de la app: **gastro**. El inicio (splash nativo + pantalla de
carga) conserva el logo gastro grande (`assets/logo.png`) sobre el
gris mate; el icono Android sale de `assets/icon.png` vía
`flutter_launcher_icons`.

Diseño nativo Android **Material 3**: fondo `#f5f5f2`, tarjetas
blancas bordes `#e4e4e0`, botones pill, tipografía del sistema,
splash gastro (nativo + pantalla de carga), barra inferior nativa
con Inicio / Recetas / Insumos / Eventos / Más y drawer con las
14 vistas (las 13 de paridad + **Diseño**), selecciones con check. Iconos elegantes en tono
claro moderno (gris suave, círculos claros en el drawer, barra
inferior con iconos outline claros) y gráficas pro en grises
(dona y barras) en Dashboard, Nova · Dashboard y Reportes.

## Las 14 vistas

1. **Dashboard Ejecutivo** — KPIs editables, gráficas pro (dona de
   insumos por precio, barras de eventos por monto y recetas de mayor
   costo; sin curva de food cost semanal), matriz P&L, alertas
   (agregar/descartar), estaciones KDS, acceso a fichas GO DELI.
2. **Nova · Dashboard** — KPIs calculados, gráficas de barras
   elegantes insumos por proveedor / recetas más caras / insumos más
   usados, alertas, favoritas ★, pedido automático.
3. **Nova · Insumos** — importar Excel/CSV (pegar renglones, aditivo
   sin duplicar), buscador, **Modificar** por renglón, selección
   múltiple con barra negra inferior.
4. **Recetas Maestras** — buscador, favoritas, CRUD, ficha con
   escandallo editable y recálculo de costo, “Usar receta · a compras”,
   fotos reales desde la galería del dispositivo con `image_picker`
   (buscar imagen en galería / tomar foto, miniaturas, portada y
   eliminar; se copian a documentos de la app y persisten), pendientes
   mano de obra / overhead / costos fijos / vida útil / PVP en
   **$0 pendiente** sin inventar. Cantidades para **1 persona**.
5. **Subrecetas** — buscador y CRUD completo.
6. **Catálogo de Insumos** — filtros Todos / $0 / Con precio /
   Stock bajo, buscador y CRUD.
7. **Inventarios & Almacén** — valorización, stock bajo, almacenes,
   ajuste de stock +/−.
8. **Compras & Proveedores** — órdenes de compra CRUD con estado en
   menú negro, precios críticos, proveedores del catálogo.
9. **Planificador Producción** — estaciones KDS con avance,
   planificador semanal, producción GO DELI, eventos.
10. **Eventos & Banquetes** — CRUD, estado en menú negro, pax,
    monto, % cobrado con barra.
11. **Herramientas** — lista de compras automática/manual/exportable,
    calculadora de costos por receta y personas, planificador
    semanal, respaldo JSON exportar/importar, importar insumos CSV.
12. **Reportes & Métricas** — reporte exportable en texto, recetas
    más caras, matriz P&L.
13. **Configuración** — sede/chef editables, importaciones, datos
    locales y restablecer originales.
14. **Diseño** — logo circular de Cristhian sin fondo
    (`assets/logo_circular.png`, transparente, GASTRO · CHRISTIAN
    LINARES · 199 · CREATIVA) y módulo para corregir/modificar la
    paleta de colores de toda la app: presets **Gris mate**,
    **Claro moderno** y **Oscuro**, y **Personalizado** con sliders
    RGB + hex por color (fondo, tarjetas, bordes, texto, texto
    secundario, botones/acento, inicio/login, iconos, rellenos).
    Vista previa en vivo; la paleta se guarda en el teléfono
    (`shared_preferences`, clave `gastro_palette_v1`) y se aplica al
    abrir la app, incluido el inicio. Restablecer datos no la borra.

Las **20 fichas técnicas GO DELI** tienen lista y detalle con
componentes e ingredientes, costos Light/Balanceado/Alto, galería de
fotos y captura de pendientes.

## Datos incluidos (`assets/data.json`)

- Recetas Maestras: **98** · Subrecetas: **187**
- Insumos Grupo Paola: **1,278**
- Fichas GO DELI: **20** · Componentes: **71** · Ingredientes: **574**
- Escandallo de recetas: **1,398 renglones** incluidos en el asset
  (la app en Muse reporta 1,440; la diferencia no está en los datos
  exportados disponibles, no se inventó)
- Eventos: **3** · Órdenes de compra: **3** · P&L: **5**
- KPIs: **5** · Alertas: **3** · Food cost semanal: **6 días** en los
  datos (ya no se muestra la curva en la app)
- Estaciones: **1** · Precios de proveedor: **3**

## Persistencia

Cambios (CRUD, favoritas, compras, planificador, fotos registradas,
configuración) se guardan en el teléfono con **shared_preferences**;
las fotos elegidas se copian a documentos de la app
(`gastro_photos/`, vía `path_provider`) y sus rutas quedan en el
estado guardado
y sobreviven al cerrar la app. Restablecer en Configuración vuelve
a la data original.

## Compilar el APK

GitHub Actions: **Actions → Build APK → Run workflow**. El workflow
genera `android/` si no existe, instala dependencias, genera el
icono desde el logo y compila release. Artefacto: **MiseEnPlace-APK**.

Local (con Flutter SDK):

```bash
flutter create --platforms=android --project-name mise_en_place .
flutter pub get
dart run flutter_launcher_icons
flutter build apk --release
```

Al correr `flutter create` en local, conserva `lib/main.dart` y
`pubspec.yaml` de este proyecto (el workflow ya lo hace solo).
