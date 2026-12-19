import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

// ===== Paleta de colores de la app (módulo Diseño) =====
// Variables vivas: al cambiarlas y notificar, toda la app se repinta.
Color bg = Color(0xFFF8F8F5); // fondo
Color cardC = Colors.white; // tarjetas / superficies
Color borderC = Color(0xFFE8E8E1); // bordes
Color ink = Color(0xFF23231F); // texto principal
Color muted = Color(0xFF8B8B83); // texto secundario
Color accent = Color(0xFF23231F); // botones / selecciones
Color matteGray = Color(0xFFC4C4C4); // inicio / login
Color graphite = Color(0xFF4A4A44);
Color iconSoft = Color(0xFF9A9A91); // iconos
Color softFill = Color(0xFFF0F0EA); // rellenos suaves
List<Color> chartColors = [
  Color(0xFF2E2E2A),
  Color(0xFF7C7C73),
  Color(0xFFB7B7AC),
  Color(0xFFD9D9D0),
  Color(0xFF55554E),
];
final red = Color(0xFFE63A3A);

/// Texto legible sobre el acento (blanco o negro según contraste).
Color get onAccent =>
    accent.computeLuminance() > 0.45 ? Color(0xFF141412) : Colors.white;
bool get isDarkPalette => bg.computeLuminance() < 0.25;

final paletteNotifier = ValueNotifier<int>(0);
final paletteKey = 'gastro_palette_v1';
String paletteName = 'Claro moderno';

class PalettePreset {
  final String name;
  final Map<String, int> colors;
  PalettePreset(this.name, this.colors);
}

final palettePresets = [
  PalettePreset('Gris mate', {
    'bg': 0xFFF2F2F2, 'card': 0xFFFFFFFF, 'border': 0xFFC4C4C4,
    'ink': 0xFF0F0F0F, 'muted': 0xFF333333, 'accent': 0xFF333333,
    'login': 0xFFC4C4C4, 'icon': 0xFF717171, 'soft': 0xFFE7E7E7,
  }),
  PalettePreset('Claro moderno', {
    'bg': 0xFFF8F8F5, 'card': 0xFFFFFFFF, 'border': 0xFFE8E8E1,
    'ink': 0xFF23231F, 'muted': 0xFF8B8B83, 'accent': 0xFF23231F,
    'login': 0xFFC4C4C4, 'icon': 0xFF9A9A91, 'soft': 0xFFF0F0EA,
  }),
  PalettePreset('Oscuro', {
    'bg': 0xFF111110, 'card': 0xFF1E1E1C, 'border': 0xFF33332F,
    'ink': 0xFFF2F2ED, 'muted': 0xFFA9A9A0, 'accent': 0xFFF2F2ED,
    'login': 0xFF23231F, 'icon': 0xFF9A9A91, 'soft': 0xFF2A2A27,
  }),
];

Map<String, int> currentPaletteMap() => {
      'bg': bg.toARGB32(), 'card': cardC.toARGB32(),
      'border': borderC.toARGB32(), 'ink': ink.toARGB32(),
      'muted': muted.toARGB32(), 'accent': accent.toARGB32(),
      'login': matteGray.toARGB32(), 'icon': iconSoft.toARGB32(),
      'soft': softFill.toARGB32(),
    };

void applyPaletteMap(Map<String, dynamic> m, {bool notify = true}) {
  Color c(String k, Color fallback) =>
      m[k] is num ? Color((m[k] as num).toInt()) : fallback;
  bg = c('bg', bg);
  cardC = c('card', cardC);
  borderC = c('border', borderC);
  ink = c('ink', ink);
  muted = c('muted', muted);
  accent = c('accent', accent);
  matteGray = c('login', matteGray);
  iconSoft = c('icon', iconSoft);
  softFill = c('soft', softFill);
  graphite = muted;
  chartColors = [accent, muted, borderC, softFill, iconSoft];
  if (notify) paletteNotifier.value++;
}

Future<void> savePalette() async {
  await prefs.setString(
      paletteKey,
      jsonEncode({'name': paletteName, 'colors': currentPaletteMap()}));
}

void loadPalette() {
  final raw = prefs.getString(paletteKey);
  if (raw == null) return;
  try {
    final m = Map<String, dynamic>.from(jsonDecode(raw) as Map);
    paletteName = '${m['name'] ?? 'Personalizado'}';
    applyPaletteMap(Map<String, dynamic>.from(m['colors'] as Map),
        notify: false);
  } catch (_) {
    // Paleta guardada dañada: se queda la de fábrica, sin inventar.
  }
}

/// Logo automático: negro si el fondo es claro, blanco si es oscuro.
/// Los assets del logo son negros con transparencia; se tiñen con srcIn.
Color logoColorOn(Color background) =>
    background.computeLuminance() > 0.35 ? Color(0xFF0F0F0F) : Colors.white;
bool isLightBg(Color background) => background.computeLuminance() > 0.35;

Widget autoLogo(String asset, Color background,
        {double? width, double? height}) =>
    Image.asset(asset,
        width: width,
        height: height,
        fit: BoxFit.contain,
        color: logoColorOn(background),
        colorBlendMode: BlendMode.srcIn);

// ===== Modo Escritorio / Cel =====
// 'auto' = según el ancho del equipo; el toggle fuerza Escritorio o Cel
// en cualquier dispositivo y se guarda en el teléfono.
final displayModeNotifier = ValueNotifier<String>('auto');
final displayModeKey = 'gastro_display_mode_v1';
String displayMode = 'auto';

bool isDesktopMode(BuildContext context) {
  if (displayMode == 'escritorio') return true;
  if (displayMode == 'cel') return false;
  return MediaQuery.sizeOf(context).width >= 900;
}

Future<void> setDisplayMode(String mode) async {
  displayMode = mode;
  displayModeNotifier.value = mode;
  await prefs.setString(displayModeKey, mode);
}

void loadDisplayMode() {
  final saved = prefs.getString(displayModeKey);
  if (saved == 'escritorio' || saved == 'cel') {
    displayMode = saved!;
    displayModeNotifier.value = saved;
  }
}

/// Toggle pill «Escritorio | Cel» (login y encabezado), como en
/// Dashboard Preview Guardado.
Widget modeToggle(BuildContext context, {Color? background}) {
  final desktop = isDesktopMode(context);
  final onLight = isLightBg(background ?? bg);
  final track = onLight ? Color(0x1A000000) : Color(0x33FFFFFF);
  final selBg = onLight ? Color(0xFF0F0F0F) : Colors.white;
  final selFg = onLight ? Color(0xFFE8E8E8) : Color(0xFF0F0F0F);
  final fg = onLight ? Color(0xFF0F0F0F) : Colors.white;
  Widget option(String label, IconData icon, bool selected, String mode) =>
      InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => setDisplayMode(mode),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
              color: selected ? selBg : Colors.transparent,
              borderRadius: BorderRadius.circular(999)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 16, color: selected ? selFg : fg),
            SizedBox(width: 6),
            Text(label,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: selected ? selFg : fg)),
          ]),
        ),
      );
  return Container(
    padding: EdgeInsets.all(4),
    decoration:
        BoxDecoration(color: track, borderRadius: BorderRadius.circular(999)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      option('Escritorio', Icons.desktop_windows_outlined, desktop,
          'escritorio'),
      option('Cel', Icons.smartphone_outlined, !desktop, 'cel'),
    ]),
  );
}

String hexOf(Color c) =>
    '#${c.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';
Color? parseHex(String t) {
  final h = t.trim().replaceAll('#', '');
  if (h.length != 6) return null;
  final v = int.tryParse(h, radix: 16);
  return v == null ? null : Color(0xFF000000 | v);
}

Map<String, dynamic> D = {};
late SharedPreferences prefs;
final stateKey = 'mise_state_v11';

List<dynamic> L(String k) => (D[k] as List?) ?? [];
Map<String, dynamic> M(dynamic v) => Map<String, dynamic>.from(v as Map);
String S(dynamic v) => v == null ? '' : '$v';
double N(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;
String money(dynamic v) =>
    '\$${N(v).toStringAsFixed(N(v) % 1 == 0 ? 0 : 2)}';

Future<void> save() async => prefs.setString(stateKey, jsonEncode(D));
void ensureDefaults() {
  D['_favs'] ??= [];
  D['_shopping'] ??= [];
  D['_planner'] ??= {};
  D['_photos'] ??= {};
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Estilo nativo Android: barra de estado transparente, iconos oscuros,
  // contenido de borde a borde (edge-to-edge).
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: Colors.white,
    systemNavigationBarIconBrightness: Brightness.dark,
  ));
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  prefs = await SharedPreferences.getInstance();
  final saved = prefs.getString(stateKey);
  if (saved != null) {
    D = Map<String, dynamic>.from(jsonDecode(saved) as Map);
  } else {
    D = Map<String, dynamic>.from(
        jsonDecode(await rootBundle.loadString('assets/data.json')) as Map);
  }
  ensureDefaults();
  loadPalette();
  loadDisplayMode();
  loadWebRecipes();
  runApp(App());
}

class App extends StatelessWidget {
  App({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
        valueListenable: paletteNotifier,
        builder: (context, _, __) => ValueListenableBuilder<String>(
        valueListenable: displayModeNotifier,
        builder: (context, ___, ____) => MaterialApp(
        title: 'gastro',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          // Material 3 nativo Android, tipografía del sistema (Roboto).
          useMaterial3: true,
          brightness: isDarkPalette ? Brightness.dark : Brightness.light,
          scaffoldBackgroundColor: bg,
          colorScheme: ColorScheme.fromSeed(
            seedColor: accent,
            brightness: isDarkPalette ? Brightness.dark : Brightness.light,
            primary: accent,
            onPrimary: onAccent,
            surface: cardC,
            onSurface: ink,
          ),
          appBarTheme: AppBarTheme(
            backgroundColor: bg,
            foregroundColor: ink,
            elevation: 0,
            scrolledUnderElevation: 0,
            centerTitle: false,
            systemOverlayStyle: SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness:
                  isDarkPalette ? Brightness.light : Brightness.dark,
              statusBarBrightness:
                  isDarkPalette ? Brightness.dark : Brightness.light,
            ),
          ),
          chipTheme: ChipThemeData(
            backgroundColor: cardC,
            selectedColor: accent,
            checkmarkColor: onAccent,
            side: BorderSide(color: borderC),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999)),
          ),
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
              backgroundColor: accent,
              foregroundColor: onAccent,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999)),
              padding:
                  EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            ),
          ),
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
              foregroundColor: ink,
              side: BorderSide(color: borderC),
              backgroundColor: cardC,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999)),
              padding:
                  EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            ),
          ),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(foregroundColor: ink),
          ),
          navigationBarTheme: NavigationBarThemeData(
            backgroundColor: cardC,
            elevation: 0,
            height: 72,
            indicatorColor: softFill,
            labelTextStyle: WidgetStateProperty.resolveWith(
              (states) => TextStyle(
                fontSize: 12,
                fontWeight: states.contains(WidgetState.selected)
                    ? FontWeight.w700
                    : FontWeight.w500,
                color: states.contains(WidgetState.selected) ? ink : muted,
              ),
            ),
            iconTheme: WidgetStateProperty.resolveWith(
              (states) => IconThemeData(
                color: states.contains(WidgetState.selected) ? ink : iconSoft,
                size: states.contains(WidgetState.selected) ? 25 : 23,
              ),
            ),
          ),
          drawerTheme: DrawerThemeData(
            backgroundColor: cardC,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.horizontal(right: Radius.circular(24)),
            ),
          ),
          iconTheme: IconThemeData(color: iconSoft, size: 22),
          listTileTheme: ListTileThemeData(
            iconColor: iconSoft,
            textColor: ink,
          ),
          snackBarTheme: SnackBarThemeData(
            backgroundColor: accent,
            contentTextStyle: TextStyle(color: onAccent),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14)),
          ),
          progressIndicatorTheme:
              ProgressIndicatorThemeData(color: accent),
          dividerTheme: DividerThemeData(color: borderC, thickness: 1),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: cardC,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: borderC)),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: borderC)),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: accent, width: 1.5)),
          ),
        ),
        home: Splash(),
        ),
        ),
      );
}

/// Splash nativo gastro: logo, nombre y carga breve antes del login.
class Splash extends StatefulWidget {
  Splash({super.key});
  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> {
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    _timer = Timer(Duration(milliseconds: 1100), () {
      if (!mounted) return;
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => Login()));
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: matteGray,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 18, vertical: 32),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                // Logo recortado y transparente, grande sobre el gris mate.
                autoLogo('assets/logo.png', matteGray,
                    width: (MediaQuery.sizeOf(context).width * 0.94)
                        .clamp(320.0, 560.0)
                        .toDouble()),
                SizedBox(height: 18),
                Text('gastro',
                    style: TextStyle(
                        color: logoColorOn(matteGray),
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5)),
                SizedBox(height: 4),
                Text('Recipes cuisine book',
                    style: TextStyle(
                        color: isLightBg(matteGray)
                            ? Color(0xFF333333)
                            : Color(0xFFD6D6D6),
                        fontSize: 14)),
                SizedBox(height: 32),
                SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(strokeWidth: 3)),
              ]),
            ),
          ),
        ),
      );
}

class Login extends StatefulWidget {
  Login({super.key});
  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  final c = TextEditingController();
  String err = '';
  void enter() {
    if (c.text.trim() == '1991') {
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => Home()));
    } else {
      setState(() => err = 'Contraseña incorrecta. Toca 1991 para entrar.');
    }
  }

  @override
  Widget build(BuildContext context) {
    // Login final de Dashboard Preview: gris mate plano, sin blanco,
    // sin tarjeta, sin borde, sin sombra y sin altura; solo texto.
    final loginGray = matteGray;
    final loginLight = isLightBg(loginGray);
    final loginInk = logoColorOn(loginGray);
    final loginMuted =
        loginLight ? Color(0xFF333333) : Color(0xFFD6D6D6);
    final loginField =
        loginLight ? Color(0xFFD6D6D6) : Color(0xFF333333);
    final loginButtonText =
        loginLight ? Color(0xFFE8E8E8) : Color(0xFF0F0F0F);
    final desktop = isDesktopMode(context);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final sealWidth = screenWidth * 0.68 > 220 ? 220.0 : screenWidth * 0.68;

    return Scaffold(
      backgroundColor: loginGray,
      body: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: desktop ? 560 : 430),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              // Sello circular transparente, grande: 220 px como máximo.
              // Negro en automático si el fondo es claro; blanco si oscuro.
              autoLogo('assets/logo_circular.png', loginGray,
                  width: sealWidth),
              SizedBox(height: 24),
              Text('¡Yooo, bienvenido de vuelta!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: loginInk,
                      fontSize: 26,
                      fontWeight: FontWeight.w800)),
              SizedBox(height: 8),
              Text('Ingresa tu contraseña para continuar.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: loginMuted)),
              SizedBox(height: 22),
              TextField(
                controller: c,
                obscureText: true,
                keyboardType: TextInputType.number,
                onSubmitted: (_) => enter(),
                style: TextStyle(color: loginInk),
                cursorColor: loginInk,
                decoration: InputDecoration(
                  labelText: 'Contraseña',
                  labelStyle: TextStyle(color: loginMuted),
                  floatingLabelStyle: TextStyle(color: loginInk),
                  prefixIcon:
                      Icon(Icons.lock_outline, color: loginMuted),
                  filled: true,
                  fillColor: loginField,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide: BorderSide.none),
                  enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide: BorderSide.none),
                  focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide: BorderSide.none),
                ),
              ),
              if (err.isNotEmpty)
                Padding(
                    padding: EdgeInsets.only(top: 10),
                    child: Text(err,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: red, fontSize: 13))),
              SizedBox(height: 14),
              SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                      style: FilledButton.styleFrom(
                          backgroundColor: loginInk,
                          foregroundColor: loginButtonText,
                          elevation: 0,
                          shadowColor: Colors.transparent,
                          padding: EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999))),
                      onPressed: enter,
                      child: Text('Entrar'))),
              SizedBox(height: 8),
              TextButton(
                  style: TextButton.styleFrom(
                      foregroundColor: loginInk,
                      backgroundColor: Colors.transparent,
                      elevation: 0,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999))),
                  onPressed: () {
                    c.text = '1991';
                    enter();
                  },
                  child: Text('1991')),
              SizedBox(height: 20),
              modeToggle(context, background: loginGray),
              SizedBox(height: 16),
              Text('gastro · Recipes cuisine book',
                  style: TextStyle(color: loginMuted, fontSize: 12)),
            ]),
          ),
        ),
      ),
    );
  }
}

Widget card(Widget child, {EdgeInsets? p}) => Container(
      margin: EdgeInsets.only(bottom: 12),
      padding: p ?? EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: cardC,
          border: Border.all(color: borderC),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
                color: Color(0x0A000000), blurRadius: 10, offset: Offset(0, 3))
          ]),
      child: child,
    );

Widget badge(String t, {bool dark = false}) => Container(
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
          color: dark ? accent : softFill,
          borderRadius: BorderRadius.circular(999)),
      child: Text(t,
          style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: dark ? onAccent : ink)),
    );

Widget section(String t, [String? sub]) => Padding(
      padding: EdgeInsets.only(top: 8, bottom: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(t,
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
        if (sub != null)
          Text(sub, style: TextStyle(color: muted, fontSize: 13)),
      ]),
    );

Widget chips(List<String> opts, String sel, ValueChanged<String> on) =>
    SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
          children: opts
              .map((o) => Padding(
                    padding: EdgeInsets.only(right: 8, bottom: 10),
                    child: ChoiceChip(
                      label: Text(o),
                      selected: sel == o,
                      onSelected: (_) => on(o),
                      selectedColor: accent,
                      backgroundColor: cardC,
                      labelStyle: TextStyle(
                          color: sel == o ? onAccent : ink, fontSize: 13),
                      side: BorderSide(color: borderC),
                      showCheckmark: true,
                      checkmarkColor: onAccent,
                    ),
                  ))
              .toList()),
    );

Widget searchBox(String hint, ValueChanged<String> on) => Padding(
      padding: EdgeInsets.only(bottom: 12),
      child: TextField(
          onChanged: on,
          decoration:
              InputDecoration(hintText: hint, prefixIcon: Icon(Icons.search))),
    );

Widget bar(double pct) => ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: LinearProgressIndicator(
          value: (pct / 100).clamp(0, 1).toDouble(),
          minHeight: 8,
          backgroundColor: softFill,
          color: accent),
    );

/// Gráfica de dona elegante (sin paquetes externos).
class DonutPainter extends CustomPainter {
  final List<double> values;
  final List<Color> colors;
  DonutPainter(this.values, this.colors);
  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<double>(0, (a, b) => a + b);
    if (total <= 0) return;
    final rect = Offset.zero & size;
    var start = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final sweep = values[i] / total * math.pi * 2;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 22
        ..strokeCap = StrokeCap.butt
        ..color = colors[i % colors.length];
      canvas.drawArc(rect.deflate(13), start + 0.015, sweep - 0.03, false, paint);
      start += sweep;
    }
  }
  @override
  bool shouldRepaint(DonutPainter old) => old.values != values;
}

Widget donutChart(String title, List<MapEntry<String, num>> rows,
    {String centerTop = '', String centerBottom = ''}) {
  final total = rows.fold<double>(0, (a, e) => a + e.value.toDouble());
  return card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(title, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
    SizedBox(height: 14),
    Row(children: [
      SizedBox(
        width: 132, height: 132,
        child: Stack(alignment: Alignment.center, children: [
          CustomPaint(
              size: Size(132, 132),
              painter: DonutPainter(
                  rows.map((e) => e.value.toDouble()).toList(), chartColors)),
          Column(mainAxisSize: MainAxisSize.min, children: [
            Text(centerTop,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            Text(centerBottom,
                style: TextStyle(fontSize: 10, color: muted)),
          ]),
        ]),
      ),
      SizedBox(width: 18),
      Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (var i = 0; i < rows.length; i++) ...[
          Row(children: [
            Container(
                width: 10, height: 10,
                decoration: BoxDecoration(
                    color: chartColors[i % chartColors.length],
                    borderRadius: BorderRadius.circular(3))),
            SizedBox(width: 8),
            Expanded(child: Text(rows[i].key,
                style: TextStyle(fontSize: 13),
                overflow: TextOverflow.ellipsis)),
            Text('${rows[i].value}',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
          ]),
          Padding(
              padding: EdgeInsets.only(left: 18, top: 2, bottom: 8),
              child: Text(
                  total == 0 ? '0%' : '${(rows[i].value / total * 100).toStringAsFixed(1)}%',
                  style: TextStyle(fontSize: 11, color: muted))),
        ],
      ])),
    ]),
  ]));
}

/// Barras verticales elegantes con etiquetas y valores.
Widget verticalBars(String title, List<MapEntry<String, num>> rows,
    {String Function(num)? fmt}) {
  final maxV = rows.fold<double>(1, (a, e) => e.value > a ? e.value.toDouble() : a);
  return card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(title, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
    SizedBox(height: 16),
    SizedBox(
      height: 168,
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        for (var i = 0; i < rows.length; i++)
          Expanded(
              child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
            Text(fmt != null ? fmt(rows[i].value) : '${rows[i].value}',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
                maxLines: 1, overflow: TextOverflow.ellipsis),
            SizedBox(height: 6),
            Container(
                height: (108 * rows[i].value / maxV).clamp(4, 108).toDouble(),
                margin: EdgeInsets.symmetric(horizontal: 7),
                decoration: BoxDecoration(
                    gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          chartColors[i % chartColors.length].withValues(alpha: 0.72),
                          chartColors[i % chartColors.length],
                        ]),
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(9)))),
            SizedBox(height: 8),
            Text(rows[i].key,
                style: TextStyle(fontSize: 10, color: muted),
                maxLines: 2, textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis),
          ])),
      ]),
    ),
  ]));
}

/// Barras horizontales elegantes (reemplaza las barras simples anteriores).
Widget horizontalBars(String title, List<MapEntry<String, num>> rows,
    {String Function(num)? fmt, int take = 6}) {
  final shown = rows.take(take).toList();
  final maxV = shown.fold<double>(1, (a, e) => e.value > a ? e.value.toDouble() : a);
  return card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(title, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
    SizedBox(height: 14),
    if (shown.isEmpty)
      Text('Sin datos todavía.', style: TextStyle(color: muted)),
    for (var i = 0; i < shown.length; i++) ...[
      Row(children: [
        Expanded(child: Text(shown[i].key,
            style: TextStyle(fontSize: 13),
            overflow: TextOverflow.ellipsis)),
        SizedBox(width: 8),
        Text(fmt != null ? fmt(shown[i].value) : '${shown[i].value}',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
      ]),
      SizedBox(height: 5),
      ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
              value: (shown[i].value / maxV).clamp(0, 1).toDouble(),
              minHeight: 9,
              backgroundColor: softFill,
              color: chartColors[i % chartColors.length])),
      SizedBox(height: 12),
    ],
  ]));
}

Widget blackDropdown(String value, List<String> opts, ValueChanged<String> on) =>
    Container(
      padding: EdgeInsets.symmetric(horizontal: 12),
      decoration:
          BoxDecoration(color: accent, borderRadius: BorderRadius.circular(999)),
      child: DropdownButton<String>(
        value: opts.contains(value) ? value : opts.first,
        dropdownColor: accent,
        underline: SizedBox(),
        iconEnabledColor: onAccent,
        style: TextStyle(color: onAccent, fontSize: 13),
        items: opts
            .map((o) => DropdownMenuItem(
                value: o,
                child: Text(o, style: TextStyle(color: onAccent))))
            .toList(),
        onChanged: (v) {
          if (v != null) on(v);
        },
      ),
    );

Future<Map<String, String>?> formDialog(
    BuildContext ctx, String title, List<String> fields,
    [Map<String, dynamic>? init]) async {
  final ctrls = {
    for (final f in fields) f: TextEditingController(text: S(init?[f]))
  };
  final ok = await showDialog<bool>(
    context: ctx,
    builder: (_) => AlertDialog(
      title: Text(title),
      content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        for (final f in fields)
          Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: TextField(
                  controller: ctrls[f],
                  decoration: InputDecoration(labelText: f)))
      ])),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancelar')),
        FilledButton(
            style: FilledButton.styleFrom(backgroundColor: accent, foregroundColor: onAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Guardar')),
      ],
    ),
  );
  if (ok != true) return null;
  return {for (final f in fields) f: ctrls[f]!.text.trim()};
}

void snack(BuildContext ctx, String t) =>
    ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(t)));

Future<void> textDialog(BuildContext ctx, String title, String text) =>
    showDialog(
        context: ctx,
        builder: (_) => AlertDialog(
              title: Text(title),
              content: SingleChildScrollView(child: SelectableText(text)),
              actions: [
                TextButton(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: text));
                      snack(ctx, 'Copiado');
                    },
                    child: Text('Copiar')),
                FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: accent, foregroundColor: onAccent),
                    onPressed: () => Navigator.pop(ctx),
                    child: Text('Cerrar')),
              ],
            ));

final views = [
  'Dashboard Ejecutivo',
  'Nova · Dashboard',
  'Nova · Insumos',
  'Recetas Maestras',
  'Buscar en web',
  'Subrecetas',
  'Catálogo de Insumos',
  'Inventarios & Almacén',
  'Compras & Proveedores',
  'Planificador Producción',
  'Eventos & Banquetes',
  'Herramientas',
  'Reportes & Métricas',
  'Configuración',
  'Diseño',
];
final viewIcons = [
  Icons.space_dashboard_outlined,
  Icons.insights_outlined,
  Icons.inventory_2_outlined,
  Icons.restaurant_menu_outlined,
  Icons.travel_explore_outlined,
  Icons.soup_kitchen_outlined,
  Icons.category_outlined,
  Icons.warehouse_outlined,
  Icons.shopping_bag_outlined,
  Icons.event_note_outlined,
  Icons.wine_bar_outlined,
  Icons.tune_outlined,
  Icons.analytics_outlined,
  Icons.settings_outlined,
  Icons.palette_outlined,
];

class Home extends StatefulWidget {
  Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int idx = 0;
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  // Destinos principales de la barra inferior nativa; el resto va en el drawer.
  static final _mainViews = [0, 3, 6, 10];
  void refresh() {
    save();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final settings = M(D['settings'] ?? {});
    final body = switch (idx) {
      0 => DashboardView(refresh: refresh, go: (i) => setState(() => idx = i)),
      1 => NovaDashboard(refresh: refresh),
      2 => NovaInsumos(refresh: refresh),
      3 => RecipesView(refresh: refresh),
      4 => WebSearchView(refresh: refresh),
      5 => SubrecipesView(refresh: refresh),
      6 => CatalogView(refresh: refresh),
      7 => InventoryView(refresh: refresh),
      8 => PurchasesView(refresh: refresh),
      9 => PlannerView(refresh: refresh),
      10 => EventsView(refresh: refresh),
      11 => ToolsView(refresh: refresh),
      12 => ReportsView(refresh: refresh),
      13 => ConfigView(refresh: refresh),
      _ => DesignView(refresh: refresh),
    };
    final desktop = isDesktopMode(context);
    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(views[idx],
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
          Text('${S(settings['sede'])} · ${S(settings['chef'])}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, color: muted)),
        ]),
        actions: [
          modeToggle(context),
          SizedBox(width: 4),
          IconButton(
              tooltip: 'Salir',
              onPressed: () => Navigator.pushReplacement(
                  context, MaterialPageRoute(builder: (_) => Login())),
              icon: Icon(Icons.logout_outlined)),
        ],
      ),
      drawer: Drawer(
        backgroundColor: cardC,
        child: ListView(padding: EdgeInsets.zero, children: [
          DrawerHeader(
              decoration: BoxDecoration(color: bg),
              child: Row(children: [
                autoLogo('assets/logo_circular.png', bg,
                    width: 72, height: 72),
                SizedBox(width: 12),
                Expanded(
                    child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text('gastro',
                          style: TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 18)),
                      Text('Recipes cuisine book',
                          style: TextStyle(color: muted, fontSize: 12)),
                    ])),
              ])),
          for (var i = 0; i < views.length; i++)
            ListTile(
              contentPadding:
                  EdgeInsets.symmetric(horizontal: 20, vertical: 2),
              leading: Container(
                  width: 38, height: 38,
                  decoration: BoxDecoration(
                      color: idx == i ? accent : softFill,
                      shape: BoxShape.circle),
                  child: Icon(viewIcons[i],
                      size: 20, color: idx == i ? onAccent : iconSoft)),
              title: Text(views[i],
                  style: TextStyle(
                      color: ink,
                      fontWeight:
                          idx == i ? FontWeight.w800 : FontWeight.w500)),
              tileColor: idx == i ? softFill : null,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999)),
              onTap: () {
                setState(() => idx = i);
                Navigator.pop(context);
              },
            ),
        ]),
      ),
      body: desktop
          ? Column(children: [
              // Escritorio: menú pill arriba, vista ancha en columnas.
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.fromLTRB(16, 2, 16, 10),
                child: Row(children: [
                  for (var i = 0; i < views.length; i++)
                    Padding(
                      padding: EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        avatar: Icon(viewIcons[i],
                            size: 17,
                            color: idx == i ? onAccent : iconSoft),
                        label: Text(views[i]),
                        selected: idx == i,
                        onSelected: (_) => setState(() => idx = i),
                        selectedColor: accent,
                        backgroundColor: cardC,
                        labelStyle: TextStyle(
                            color: idx == i ? onAccent : ink, fontSize: 13),
                        side: BorderSide(color: borderC),
                        showCheckmark: false,
                      ),
                    ),
                ]),
              ),
              Expanded(
                  child: Center(
                      child: ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: 1180),
                          child: body))),
            ])
          // Cel: columna tipo teléfono centrada, una columna.
          : Center(
              child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: 430), child: body)),
      bottomNavigationBar: desktop
          ? null
          : NavigationBar(
        selectedIndex:
            _mainViews.contains(idx) ? _mainViews.indexOf(idx) : 4,
        onDestinationSelected: (i) {
          if (i == 4) {
            _scaffoldKey.currentState?.openDrawer();
          } else {
            setState(() => idx = _mainViews[i]);
          }
        },
        destinations: [
          NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Inicio'),
          NavigationDestination(
              icon: Icon(Icons.restaurant_menu_outlined),
              selectedIcon: Icon(Icons.restaurant_menu),
              label: 'Recetas'),
          NavigationDestination(
              icon: Icon(Icons.category_outlined),
              selectedIcon: Icon(Icons.category),
              label: 'Insumos'),
          NavigationDestination(
              icon: Icon(Icons.event_available_outlined),
              selectedIcon: Icon(Icons.event_available),
              label: 'Eventos'),
          NavigationDestination(
              icon: Icon(Icons.apps_outlined),
              selectedIcon: Icon(Icons.apps),
              label: 'Más'),
            ],
            ),
    );
  }
}

Widget page(List<Widget> children) => ListView(
    padding: EdgeInsets.fromLTRB(16, 4, 16, 32), children: children);

class DashboardView extends StatelessWidget {
  final VoidCallback refresh;
  final ValueChanged<int> go;
  DashboardView({super.key, required this.refresh, required this.go});
  @override
  Widget build(BuildContext context) {
    final kpis = L('kpis');
    final insumos = L('insumos');
    final conPrecio = insumos.where((e) => N(M(e)['price']) > 0).length;
    final sinPrecio = insumos.length - conPrecio;
    final expensive = [...L('recipes')]
      ..sort((a, b) => N(M(b)['cost']).compareTo(N(M(a)['cost'])));
    return page([
      section('Dashboard Ejecutivo',
          '${L('recipes').length} recetas · ${L('subrecipes').length} subrecetas · ${L('insumos').length} insumos · ${L('fichas').length} fichas GO DELI'),
      Wrap(spacing: 10, runSpacing: 10, children: [
        for (final k in kpis)
          SizedBox(
            width: 170,
            child: InkWell(
              onTap: () async {
                final m = M(k);
                final r = await formDialog(context, 'Editar KPI',
                    ['label', 'primaryValue', 'secondaryValue', 'detailLeft', 'detailRight', 'progress'], m);
                if (r != null) {
                  m.addAll(r);
                  m['progress'] = N(r['progress']);
                  replaceById('kpis', m);
                  refresh();
                }
              },
              child: card(Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(S(M(k)['label']),
                        style: TextStyle(color: muted, fontSize: 12)),
                    SizedBox(height: 6),
                    Text('${S(M(k)['primaryValue'])} ${S(M(k)['secondaryValue'])}',
                        style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w800)),
                    SizedBox(height: 8),
                    bar(N(M(k)['progress'])),
                    SizedBox(height: 6),
                    Text(S(M(k)['detailLeft']),
                        style: TextStyle(fontSize: 11, color: muted)),
                    Text(S(M(k)['detailRight']),
                        style: TextStyle(fontSize: 11, color: muted)),
                    Text('Toca para editar',
                        style: TextStyle(fontSize: 10, color: muted)),
                  ])),
            ),
          ),
      ]),
      section('Gráficas', 'Resumen visual de tu operación'),
      donutChart(
          'Insumos por precio',
          [
            MapEntry('Con precio', conPrecio),
            MapEntry('En \$0 pendiente', sinPrecio),
          ],
          centerTop: '${insumos.length}',
          centerBottom: 'insumos'),
      verticalBars(
          'Eventos por monto',
          L('events')
              .map((e) => MapEntry(
                  S(M(e)['name']).split(' ').take(2).join(' '),
                  N(M(e)['amount'])))
              .toList(),
          fmt: (v) => money(v)),
      horizontalBars(
          'Recetas de mayor costo',
          expensive
              .map((e) => MapEntry(S(M(e)['name']), N(M(e)['cost'])))
              .toList(),
          fmt: (v) => money(v),
          take: 5),
      section('Matriz P&L operativa'),
      for (final p in L('plRows'))
        card(Row(children: [
          Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(S(M(p)['module']),
                style: TextStyle(fontWeight: FontWeight.w800)),
            Text(S(M(p)['detail']),
                style: TextStyle(color: muted, fontSize: 12)),
            SizedBox(height: 6),
            Wrap(spacing: 6, children: [
              badge(S(M(p)['volume'])),
              badge(S(M(p)['foodCost'])),
              badge(S(M(p)['status']), dark: true),
            ]),
          ])),
          Text(S(M(p)['amount']),
              style: TextStyle(fontWeight: FontWeight.w800)),
        ])),
      section('Alertas ejecutivas'),
      for (final a in L('alerts'))
        card(ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.warning_amber_outlined, color: red),
          title: Text(S(M(a)['title']),
              style: TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text(S(M(a)['detail'])),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            badge(S(M(a)['badge']), dark: true),
            IconButton(
                icon: Icon(Icons.close),
                onPressed: () {
                  L('alerts').removeWhere((e) => M(e)['id'] == M(a)['id']);
                  refresh();
                }),
          ]),
        )),
      OutlinedButton.icon(
          onPressed: () async {
            final r = await formDialog(
                context, 'Nueva alerta', ['title', 'detail', 'badge']);
            if (r != null) {
              L('alerts').add({...r, 'id': nextId('alerts'), 'severity': 'info'});
              refresh();
            }
          },
          icon: Icon(Icons.add),
          label: Text('Agregar alerta')),
      section('Estaciones KDS'),
      for (final s in L('stations'))
        card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
                child: Text(S(M(s)['name']),
                    style: TextStyle(fontWeight: FontWeight.w800))),
            badge('${N(M(s)['progress']).round()}%', dark: true),
          ]),
          Text(S(M(s)['note']), style: TextStyle(color: muted, fontSize: 12)),
          SizedBox(height: 8),
          bar(N(M(s)['progress'])),
        ])),
      section('Fichas técnicas GO DELI',
          '${L('fichas').length} fichas · ${L('fichaComponents').length} componentes · ${L('fichaIngredients').length} ingredientes'),
      FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: accent, foregroundColor: onAccent),
          onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => FichasPage(refresh: refresh))),
          icon: Icon(Icons.description_outlined),
          label: Text('Ver las 20 fichas GO DELI')),
      SizedBox(height: 10),
      Wrap(spacing: 8, children: [
        for (final (label, i) in [
          ('Recetas', 3), ('Buscar en web', 4), ('Insumos', 6),
          ('Eventos', 10), ('Herramientas', 11)
        ])
          OutlinedButton(onPressed: () => go(i), child: Text(label)),
      ]),
    ]);
  }
}

int nextId(String k) =>
    L(k).fold<int>(0, (a, e) => N(M(e)['id']).round() > a ? N(M(e)['id']).round() : a) + 1;
void replaceById(String k, Map<String, dynamic> m) {
  final list = L(k);
  final i = list.indexWhere((e) => M(e)['id'] == m['id']);
  if (i >= 0) list[i] = m;
}

class NovaDashboard extends StatelessWidget {
  final VoidCallback refresh;
  NovaDashboard({super.key, required this.refresh});
  @override
  Widget build(BuildContext context) {
    final insumos = L('insumos');
    final cero = insumos.where((e) => N(M(e)['price']) == 0).length;
    final bySupplier = <String, int>{};
    for (final e in insumos) {
      final s = S(M(e)['supplier']);
      if (s.isNotEmpty) bySupplier[s] = (bySupplier[s] ?? 0) + 1;
    }
    final topSup = bySupplier.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final expensive = [...L('recipes')]
      ..sort((a, b) => N(M(b)['cost']).compareTo(N(M(a)['cost'])));
    final used = <String, int>{};
    for (final e in L('recipeIngredients')) {
      used[S(M(e)['name'])] = (used[S(M(e)['name'])] ?? 0) + 1;
    }
    final topUsed = used.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final favs = (D['_favs'] as List).map((e) => '$e').toSet();
    Widget stat(String l, String v) => SizedBox(
        width: 160,
        child: card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l, style: TextStyle(color: muted, fontSize: 12)),
          Text(v, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        ])));
    Widget chart(String title, List<MapEntry<String, num>> rows) =>
        horizontalBars(title, rows);
    return page([
      section('Nova · Dashboard', 'KPIs, gráficas, alertas y favoritas'),
      Wrap(spacing: 10, runSpacing: 10, children: [
        stat('Insumos', '${insumos.length}'),
        stat('Recetas', '${L('recipes').length}'),
        stat('Subrecetas', '${L('subrecipes').length}'),
        stat('Insumos en \$0', '$cero'),
        stat('Eventos', '${L('events').length}'),
        stat('Escandallo', '${L('recipeIngredients').length} renglones'),
      ]),
      chart('Insumos por proveedor',
          topSup.map((e) => MapEntry(e.key, e.value)).toList()),
      chart(
          'Recetas más caras',
          expensive
              .map((e) => MapEntry(S(M(e)['name']), N(M(e)['cost'])))
              .toList()),
      chart('Insumos más usados en escandallo',
          topUsed.map((e) => MapEntry(e.key, e.value)).toList()),
      section('Alertas'),
      for (final a in L('alerts'))
        card(ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(S(M(a)['title'])),
            subtitle: Text(S(M(a)['detail'])),
            trailing: badge(S(M(a)['badge']), dark: true))),
      section('Favoritas ★', 'Toca la estrella en Recetas Maestras'),
      if (favs.isEmpty)
        card(Text('Sin favoritas todavía.', style: TextStyle(color: muted))),
      for (final r in L('recipes').where((e) => favs.contains('${M(e)['id']}')))
        card(ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.star, color: ink),
            title: Text(S(M(r)['name'])),
            subtitle: Text('${S(M(r)['code'])} · 1 persona'),
            trailing: Text(money(M(r)['cost'])))),
      section('Pedido automático',
          'Insumos bajo stock mínimo: ${insumos.where((e) => N(M(e)['minStock']) > 0 && N(M(e)['stock']) < N(M(e)['minStock'])).length}'),
      FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: accent, foregroundColor: onAccent),
          onPressed: () {
            final low = insumos
                .where((e) =>
                    N(M(e)['minStock']) > 0 && N(M(e)['stock']) < N(M(e)['minStock']))
                .toList();
            L('purchaseOrders').add({
              'id': nextId('purchaseOrders'),
              'code': 'PO-${1040 + L('purchaseOrders').length + 1}',
              'supplier': 'Pedido automático',
              'amount': low.fold<double>(0,
                  (a, e) => a + N(M(e)['price']) * (N(M(e)['minStock']) - N(M(e)['stock']))),
              'dateStr': 'Hoy',
              'status': 'Pendiente',
            });
            refresh();
            snack(context, 'Orden de compra creada en Compras & Proveedores');
          },
          icon: Icon(Icons.shopping_cart_outlined),
          label: Text('Generar pedido automático')),
    ]);
  }
}

final insumoFields = [
  'name', 'brand', 'category', 'unit', 'presentation', 'price', 'stock',
  'minStock', 'supplier', 'warehouse'
];

Future<void> editInsumo(BuildContext ctx, Map<String, dynamic>? init,
    VoidCallback refresh) async {
  final r = await formDialog(
      ctx, init == null ? 'Nuevo insumo' : 'Modificar insumo', insumoFields, init);
  if (r == null) return;
  final m = {...?init, ...r};
  m['price'] = N(r['price']);
  m['stock'] = N(r['stock']);
  m['minStock'] = N(r['minStock']);
  if (init == null) {
    m['id'] = nextId('insumos');
    L('insumos').add(m);
  } else {
    replaceById('insumos', m);
  }
  refresh();
}

Widget insumoTile(BuildContext ctx, dynamic e, VoidCallback refresh,
    {bool nova = false, bool? selected, ValueChanged<bool>? onSelect}) {
  final m = M(e);
  return card(Row(children: [
    if (onSelect != null)
      Checkbox(
          value: selected ?? false,
          activeColor: accent,
          checkColor: onAccent,
          onChanged: (v) => onSelect(v ?? false)),
    Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(S(m['name']), style: TextStyle(fontWeight: FontWeight.w700)),
      Text(
          '${S(m['brand'])} · ${S(m['category'])} · ${S(m['supplier'])} · ${S(m['warehouse'])}',
          style: TextStyle(color: muted, fontSize: 12)),
      SizedBox(height: 6),
      Wrap(spacing: 6, children: [
        badge(N(m['price']) == 0
            ? '\$0 pendiente'
            : '${money(m['price'])}/${S(m['unit'])}'),
        badge('Stock ${N(m['stock']).round()} ${S(m['unit'])}'),
        if (N(m['minStock']) > 0 && N(m['stock']) < N(m['minStock']))
          badge('Stock bajo', dark: true),
      ]),
    ])),
    if (nova)
      FilledButton(
          style: FilledButton.styleFrom(backgroundColor: accent, foregroundColor: onAccent),
          onPressed: () => editInsumo(ctx, m, refresh),
          child: Text('Modificar'))
    else ...[
      IconButton(
          icon: Icon(Icons.edit_outlined),
          onPressed: () => editInsumo(ctx, m, refresh)),
      IconButton(
          icon: Icon(Icons.delete_outline),
          onPressed: () {
            L('insumos').removeWhere((x) => M(x)['id'] == m['id']);
            refresh();
          }),
    ],
  ]));
}

class NovaInsumos extends StatefulWidget {
  final VoidCallback refresh;
  NovaInsumos({super.key, required this.refresh});
  @override
  State<NovaInsumos> createState() => _NovaInsumosState();
}

class _NovaInsumosState extends State<NovaInsumos> {
  String q = '';
  final sel = <String>{};
  @override
  Widget build(BuildContext context) {
    final rows = L('insumos')
        .where((e) =>
            S(M(e)['name']).toLowerCase().contains(q.toLowerCase()) ||
            S(M(e)['supplier']).toLowerCase().contains(q.toLowerCase()))
        .toList();
    return Stack(children: [
      ListView.builder(
        padding: EdgeInsets.fromLTRB(16, 4, 16, 90),
        itemCount: rows.length + 1,
        itemBuilder: (_, i) {
          if (i == 0) {
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              section('Nova · Insumos',
                  '${L('insumos').length} insumos · importación, buscador y Modificar'),
              Wrap(spacing: 8, children: [
                FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: accent, foregroundColor: onAccent),
                    onPressed: () => importCsv(context, widget.refresh),
                    icon: Icon(Icons.upload_file_outlined),
                    label: Text('Importar Excel/CSV')),
                OutlinedButton.icon(
                    onPressed: () => editInsumo(context, null, widget.refresh),
                    icon: Icon(Icons.add),
                    label: Text('Nuevo insumo')),
              ]),
              SizedBox(height: 12),
              searchBox('Buscar insumo o proveedor…',
                  (v) => setState(() => q = v)),
              Text('${rows.length} resultados',
                  style: TextStyle(color: muted, fontSize: 12)),
              SizedBox(height: 8),
            ]);
          }
          final e = rows[i - 1];
          final id = '${M(e)['id']}';
          return insumoTile(context, e, widget.refresh,
              nova: true,
              selected: sel.contains(id),
              onSelect: (v) =>
                  setState(() => v ? sel.add(id) : sel.remove(id)));
        },
      ),
      if (sel.isNotEmpty)
        Positioned(
          left: 16,
          right: 16,
          bottom: 16,
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
                color: accent, borderRadius: BorderRadius.circular(999)),
            child: Row(children: [
              Text('${sel.length} seleccionados',
                  style: TextStyle(color: onAccent)),
              Spacer(),
              TextButton(
                  onPressed: () {
                    L('insumos')
                        .removeWhere((e) => sel.contains('${M(e)['id']}'));
                    sel.clear();
                    widget.refresh();
                  },
                  child: Text('Eliminar',
                      style: TextStyle(color: onAccent))),
              TextButton(
                  onPressed: () => setState(sel.clear),
                  child: Text('Limpiar',
                      style: TextStyle(color: onAccent))),
            ]),
          ),
        ),
    ]);
  }
}

Future<void> importCsv(BuildContext ctx, VoidCallback refresh) async {
  final c = TextEditingController();
  final ok = await showDialog<bool>(
      context: ctx,
      builder: (_) => AlertDialog(
            title: Text('Importar insumos Excel/CSV'),
            content: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(
                  'Pega renglones: Nombre,Unidad,Costo,Proveedor. Se agregan solo los que no existen, sin duplicar ni borrar.',
                  style: TextStyle(fontSize: 12, color: muted)),
              SizedBox(height: 10),
              TextField(
                  controller: c,
                  maxLines: 8,
                  decoration: InputDecoration(
                      hintText: 'Aguacate hass,kg,85,Proveedor')),
            ]),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text('Cancelar')),
              FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: accent, foregroundColor: onAccent),
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text('Importar')),
            ],
          ));
  if (ok != true) return;
  final existing =
      L('insumos').map((e) => S(M(e)['name']).toLowerCase()).toSet();
  var added = 0;
  for (final line in c.text.split('\n')) {
    final p = line.split(',').map((e) => e.trim()).toList();
    if (p.isEmpty || p.first.isEmpty) continue;
    if (existing.contains(p.first.toLowerCase())) continue;
    L('insumos').add({
      'id': nextId('insumos'),
      'name': p[0],
      'unit': p.length > 1 ? p[1] : '',
      'price': p.length > 2 ? N(p[2]) : 0,
      'supplier': p.length > 3 ? p[3] : '',
      'brand': '', 'category': '', 'presentation': '',
      'stock': 0, 'minStock': 0, 'warehouse': '',
    });
    existing.add(p.first.toLowerCase());
    added++;
  }
  refresh();
  if (ctx.mounted) snack(ctx, 'Importados $added insumos nuevos');
}

class CatalogView extends StatefulWidget {
  final VoidCallback refresh;
  CatalogView({super.key, required this.refresh});
  @override
  State<CatalogView> createState() => _CatalogViewState();
}

class _CatalogViewState extends State<CatalogView> {
  String q = '', filter = 'Todos';
  @override
  Widget build(BuildContext context) {
    var rows = L('insumos')
        .where((e) => S(M(e)['name']).toLowerCase().contains(q.toLowerCase()))
        .toList();
    if (filter == '\$0') rows = rows.where((e) => N(M(e)['price']) == 0).toList();
    if (filter == 'Con precio') {
      rows = rows.where((e) => N(M(e)['price']) > 0).toList();
    }
    if (filter == 'Stock bajo') {
      rows = rows
          .where((e) => N(M(e)['minStock']) > 0 && N(M(e)['stock']) < N(M(e)['minStock']))
          .toList();
    }
    return ListView.builder(
      padding: EdgeInsets.fromLTRB(16, 4, 16, 32),
      itemCount: rows.length + 1,
      itemBuilder: (_, i) {
        if (i == 0) {
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            section('Catálogo de Insumos',
                '${L('insumos').length} insumos Grupo Paola'),
            chips(['Todos', '\$0', 'Con precio', 'Stock bajo'], filter,
                (v) => setState(() => filter = v)),
            searchBox('Buscar insumo…', (v) => setState(() => q = v)),
            OutlinedButton.icon(
                onPressed: () => editInsumo(context, null, widget.refresh),
                icon: Icon(Icons.add),
                label: Text('Nuevo insumo')),
            SizedBox(height: 10),
          ]);
        }
        return insumoTile(context, rows[i - 1], widget.refresh);
      },
    );
  }
}

void toggleFav(dynamic id, VoidCallback refresh) {
  final favs = D['_favs'] as List;
  if (favs.contains('$id')) {
    favs.remove('$id');
  } else {
    favs.add('$id');
  }
  refresh();
}

/// Rutas de fotos guardadas en el teléfono para una receta/ficha.
/// Compatibilidad: versiones anteriores guardaban solo el conteo (número);
/// esos registros se leen como sin rutas y no se inventan fotos.
List<String> photoPaths(String key) {
  final photos = M(D['_photos'] ?? {});
  final v = photos[key];
  if (v is List) return v.map((e) => '$e').where((e) => e.isNotEmpty).toList();
  return [];
}

String? coverPhoto(String key) {
  final paths = photoPaths(key);
  for (final path in paths) {
    if (File(path).existsSync()) return path;
  }
  return null;
}

Widget coverThumb(String key, {double size = 52}) {
  final path = coverPhoto(key);
  if (path == null) {
    return Container(
        width: size, height: size,
        decoration: BoxDecoration(
            color: softFill, borderRadius: BorderRadius.circular(14)),
        child: Icon(Icons.restaurant_outlined, color: iconSoft));
  }
  return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Image.file(File(path),
          width: size, height: size, fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(
              width: size, height: size, color: softFill,
              child: Icon(Icons.image_not_supported_outlined,
                  color: iconSoft))));
}

Widget photoSection(BuildContext ctx, String key, VoidCallback refresh) {
  final paths = photoPaths(key);

  Future<void> pick(ImageSource source) async {
    try {
      // Busca la imagen en la galería del dispositivo (o cámara).
      final picked = await ImagePicker().pickImage(
          source: source, maxWidth: 1800, imageQuality: 88);
      if (picked == null) return; // canceló en la galería
      // Copia a documentos de la app: persiste al cerrar y no depende
      // de la caché temporal del selector.
      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory('${docs.path}/gastro_photos');
      if (!await dir.exists()) await dir.create(recursive: true);
      final ext = picked.path.contains('.')
          ? picked.path.split('.').last.toLowerCase()
          : 'jpg';
      final dest =
          '${dir.path}/$key-${DateTime.now().millisecondsSinceEpoch}.$ext';
      await File(picked.path).copy(dest);
      final photos = M(D['_photos'] ?? {});
      photos[key] = [...photoPaths(key), dest];
      D['_photos'] = photos;
      refresh();
      if (ctx.mounted) {
        snack(ctx, source == ImageSource.gallery
            ? 'Foto agregada desde la galería. La primera es portada.'
            : 'Foto agregada. La primera es portada.');
      }
    } catch (_) {
      if (ctx.mounted) {
        snack(ctx, 'No se pudo abrir la galería. Inténtalo de nuevo.');
      }
    }
  }

  Future<void> remove(String path) async {
    final photos = M(D['_photos'] ?? {});
    photos[key] = photoPaths(key).where((e) => e != path).toList();
    D['_photos'] = photos;
    refresh();
    try {
      final f = File(path);
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }

  return card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [
      Icon(Icons.photo_library_outlined, color: iconSoft, size: 20),
      SizedBox(width: 8),
      Text('Fotos del platillo',
          style: TextStyle(fontWeight: FontWeight.w800)),
    ]),
    SizedBox(height: 4),
    Text(
        paths.isEmpty
            ? 'Sin fotos todavía. Busca una imagen en la galería de tu dispositivo.'
            : '${paths.length} foto(s) · la primera es portada',
        style: TextStyle(color: muted, fontSize: 12)),
    if (paths.isNotEmpty) ...[
      SizedBox(height: 12),
      SizedBox(
        height: 112,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: paths.length,
          separatorBuilder: (_, __) => SizedBox(width: 10),
          itemBuilder: (_, i) => Stack(children: [
            GestureDetector(
              onTap: () => showDialog(
                  context: ctx,
                  builder: (_) => Dialog(
                      insetPadding: EdgeInsets.all(16),
                      child: ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: Image.file(File(paths[i]),
                              fit: BoxFit.contain)))),
              child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.file(File(paths[i]),
                      width: 112, height: 112, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                          width: 112, height: 112, color: softFill,
                          child: Icon(
                              Icons.image_not_supported_outlined,
                              color: iconSoft)))),
            ),
            if (i == 0)
              Positioned(
                  left: 6, top: 6,
                  child: Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(999)),
                      child: Text('Portada',
                          style: TextStyle(
                              fontSize: 10, fontWeight: FontWeight.w800)))),
            Positioned(
                right: 2, top: 2,
                child: IconButton(
                    tooltip: 'Eliminar foto',
                    style: IconButton.styleFrom(
                        backgroundColor:
                            Colors.white.withValues(alpha: 0.92),
                        minimumSize: Size(32, 32),
                        padding: EdgeInsets.zero),
                    icon: Icon(Icons.delete_outline,
                        size: 17, color: graphite),
                    onPressed: () => remove(paths[i]))),
          ]),
        ),
      ),
    ],
    SizedBox(height: 12),
    Wrap(spacing: 8, runSpacing: 8, children: [
      FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: accent, foregroundColor: onAccent),
          onPressed: () => pick(ImageSource.gallery),
          icon: Icon(Icons.photo_library_outlined),
          label: Text('Buscar imagen en galería')),
      OutlinedButton.icon(
          onPressed: () => pick(ImageSource.camera),
          icon: Icon(Icons.camera_alt_outlined),
          label: Text('Tomar foto')),
    ]),
  ]));
}

// ===== Buscar en web: receta pegada, guardada permanente =====
// Las recetas web viven en su propia clave de shared_preferences
// (gastro_web_recipes_v1): sobreviven al cerrar la app y no tocan
// las 98 recetas / 187 subrecetas / 1,278 insumos / 20 fichas.
final webRecipesKey = 'gastro_web_recipes_v1';
List<Map<String, dynamic>> webRecipes = [];

void loadWebRecipes() {
  final raw = prefs.getString(webRecipesKey);
  if (raw == null) return;
  try {
    webRecipes = (jsonDecode(raw) as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  } catch (_) {
    webRecipes = [];
  }
}

Future<void> saveWebRecipes() async =>
    prefs.setString(webRecipesKey, jsonEncode(webRecipes));

String nextWebCode() {
  var maxN = 0;
  for (final r in webRecipes) {
    final n = int.tryParse(S(r['code']).replaceAll('WEB-', '')) ?? 0;
    if (n > maxN) maxN = n;
  }
  return 'WEB-${(maxN + 1).toString().padLeft(2, '0')}';
}

double? parseQtyToken(String t) {
  final v = t.trim().replaceAll(',', '.');
  const fracs = {'½': 0.5, '¼': 0.25, '¾': 0.75, '⅓': 1 / 3, '⅔': 2 / 3};
  if (fracs.containsKey(v)) return fracs[v];
  if (v.contains('/')) {
    final parts = v.split('/');
    if (parts.length == 2) {
      final a = double.tryParse(parts[0]);
      final b = double.tryParse(parts[1]);
      if (a != null && b != null && b != 0) return a / b;
    }
    return null;
  }
  return double.tryParse(v);
}

String fmtQty(double q) {
  final r = (q * 100).round() / 100;
  return r % 1 == 0 ? '${r.round()}' : '$r';
}

/// Lee un renglón pegado: «200 g queso mascarpone», «3 pza huevo»,
/// «1/2 taza azúcar», «Harina — 200 g», «cacao» (sin cantidad).
/// La cantidad se ajusta a 1 persona dividiendo entre [servings].
Map<String, dynamic> parseWebIngredient(String line, double servings) {
  var text = line.trim().replaceFirst(RegExp(r'^[-•*·]\s*'), '');
  const units = [
    'cucharadas', 'cucharada', 'cucharaditas', 'cucharadita', 'cdas', 'cda',
    'cdtas', 'cdta', 'tazas', 'taza', 'kg', 'kilos', 'kilo', 'grs', 'gr',
    'g', 'ml', 'litros', 'litro', 'l', 'pzas', 'pza', 'piezas', 'pieza',
    'dientes', 'diente', 'hojas', 'hoja', 'ramas', 'rama', 'latas', 'lata',
    'paquetes', 'paquete', 'sobres', 'sobre', 'pizcas', 'pizca', 'unidades',
    'unidad', 'rebanadas', 'rebanada',
  ];
  // Formato «Nombre — 200 g» / «Nombre: 200 g»
  final tail = RegExp(
          r'^(.+?)\s*[—–:\-]\s*(\d+(?:[.,]\d+)?|\d+/\d+|[½¼¾⅓⅔])\s*([a-zA-Záéíóúñ]+)?\.?$')
      .firstMatch(text);
  if (tail != null &&
      parseQtyToken(tail.group(2)!) != null &&
      !RegExp(r'^\d').hasMatch(text)) {
    final qty = parseQtyToken(tail.group(2)!)! / servings;
    return {
      'name': tail.group(1)!.trim(),
      'qty': qty,
      'unit': (tail.group(3) ?? '').trim(),
      'raw': line.trim(),
    };
  }
  // Formato «200 g queso» / «1 1/2 taza azúcar» / «3 huevos»
  final head = RegExp(
          r'^(\d+/\d+|\d+(?:[.,]\d+)?(?:\s+\d+/\d+)?|[½¼¾⅓⅔])\s*(.*)$')
      .firstMatch(text);
  if (head != null) {
    var qty = 0.0;
    for (final tok in head.group(1)!.split(RegExp(r'\s+'))) {
      qty += parseQtyToken(tok) ?? 0;
    }
    var rest = head.group(2)!.trim();
    var unit = '';
    final firstWord = rest.split(RegExp(r'\s+')).first.toLowerCase();
    if (units.contains(firstWord)) {
      unit = firstWord;
      rest = rest.substring(firstWord.length).trim();
      rest = rest.replaceFirst(RegExp(r'^de\s+', caseSensitive: false), '');
    }
    if (rest.isNotEmpty) {
      return {
        'name': rest,
        'qty': qty / servings,
        'unit': unit,
        'raw': line.trim(),
      };
    }
  }
  return {'name': text, 'qty': 0, 'unit': '', 'raw': line.trim()};
}

class WebSearchView extends StatefulWidget {
  final VoidCallback refresh;
  final bool embedded;
  WebSearchView({super.key, required this.refresh, this.embedded = true});
  @override
  State<WebSearchView> createState() => _WebSearchViewState();
}

class _WebSearchViewState extends State<WebSearchView> {
  final dish = TextEditingController();
  final name = TextEditingController();
  final source = TextEditingController();
  final servings = TextEditingController(text: '1');
  final ingredients = TextEditingController();
  final procedure = TextEditingController();

  @override
  void dispose() {
    for (final c in [dish, name, source, servings, ingredients, procedure]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> openSearch(String site) async {
    final q = dish.text.trim().isEmpty
        ? 'receta'
        : '${dish.text.trim()} receta';
    final enc = Uri.encodeQueryComponent(q);
    final url = switch (site) {
      'Kiwilimón' => 'https://www.kiwilimon.com/buscar/$enc',
      'RecetasGratis' => 'https://www.recetasgratis.net/busqueda?q=$enc',
      'Directo al Paladar' =>
        'https://www.directoalpaladar.com/buscar?q=$enc',
      'YouTube' => 'https://www.youtube.com/results?search_query=$enc',
      _ => 'https://www.google.com/search?q=$enc',
    };
    final uri = Uri.parse(url);
    var ok = false;
    try {
      ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      ok = false;
    }
    if (!ok && mounted) {
      await Clipboard.setData(ClipboardData(text: url));
      if (mounted) snack(context, 'Link de búsqueda copiado: $url');
    }
  }

  Future<void> addRecipe() async {
    final recipeName =
        name.text.trim().isEmpty ? dish.text.trim() : name.text.trim();
    final lines = ingredients.text
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (recipeName.isEmpty || lines.isEmpty) {
      snack(context, 'Escribe el nombre y pega los ingredientes.');
      return;
    }
    final serv = double.tryParse(servings.text.replaceAll(',', '.')) ?? 1;
    final safeServ = serv <= 0 ? 1.0 : serv;
    final recipe = <String, dynamic>{
      'code': nextWebCode(),
      'name': recipeName,
      'source': source.text.trim(),
      'servingsOriginal': safeServ,
      'servings': 1,
      'ingredients': [for (final l in lines) parseWebIngredient(l, safeServ)],
      'procedure': procedure.text.trim(),
      'cost': 0,
      'costPending': true,
      'createdAt': DateTime.now().toIso8601String(),
    };
    webRecipes.add(recipe);
    await saveWebRecipes();
    widget.refresh();
    if (!mounted) return;
    setState(() {
      name.clear();
      source.clear();
      ingredients.clear();
      procedure.clear();
      servings.text = '1';
    });
    snack(context,
        '${recipe['code']} guardada para 1 persona · costo pendiente');
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) =>
                WebRecipeDetail(recipe: recipe, refresh: widget.refresh)));
  }

  Widget field(TextEditingController c, String label,
          {int lines = 1, String? hint, TextInputType? keyboard}) =>
      Padding(
        padding: EdgeInsets.only(bottom: 10),
        child: TextField(
          controller: c,
          maxLines: lines,
          keyboardType: keyboard,
          decoration: InputDecoration(labelText: label, hintText: hint),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final content = page([
      section('Buscar en web',
          'Busca el platillo, pega la receta y queda guardada en este teléfono aunque cierres la app'),
      card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        field(dish, 'Platillo a buscar', hint: 'Ej. tiramisú clásico'),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final site in [
            'Google',
            'Kiwilimón',
            'RecetasGratis',
            'Directo al Paladar',
            'YouTube'
          ])
            OutlinedButton.icon(
                onPressed: () => openSearch(site),
                icon: Icon(Icons.open_in_new_outlined, size: 17),
                label: Text(site)),
        ]),
      ])),
      section('Pegar la receta encontrada',
          'Cantidades ajustadas a 1 persona · costo pendiente, sin inventar precios'),
      card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        field(name, 'Nombre de la receta'),
        field(source, 'Fuente (link o sitio)'),
        field(servings, 'Porciones de la receta original',
            keyboard: TextInputType.number),
        field(ingredients, 'Ingredientes (uno por renglón)',
            lines: 7, hint: '200 g queso mascarpone\n3 pza huevo\n100 g azúcar'),
        field(procedure, 'Procedimiento', lines: 5),
        FilledButton.icon(
            style: FilledButton.styleFrom(
                backgroundColor: accent, foregroundColor: onAccent),
            onPressed: addRecipe,
            icon: Icon(Icons.bookmark_add_outlined),
            label: Text('Agregar ficha y guardar')),
      ])),
      section('Recetas web guardadas',
          '${webRecipes.length} guardadas en este teléfono · 1 persona · costo pendiente'),
      if (webRecipes.isEmpty)
        card(Text('Todavía no agregas recetas de web.',
            style: TextStyle(color: muted))),
      for (final r in webRecipes.reversed)
        card(ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                  color: softFill, borderRadius: BorderRadius.circular(14)),
              child: Icon(Icons.travel_explore_outlined, color: iconSoft)),
          title: Text(S(r['name']),
              style: TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(
              '${S(r['code'])} · 1 persona · ${(r['ingredients'] as List).length} ingredientes · costo pendiente',
              maxLines: 2,
              overflow: TextOverflow.ellipsis),
          trailing: IconButton(
              icon: Icon(Icons.delete_outline),
              tooltip: 'Eliminar receta guardada',
              onPressed: () async {
                webRecipes.remove(r);
                await saveWebRecipes();
                widget.refresh();
                if (mounted) setState(() {});
              }),
          onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) =>
                      WebRecipeDetail(recipe: r, refresh: widget.refresh))),
        )),
    ]);
    if (widget.embedded) return content;
    return Scaffold(
        appBar: AppBar(
            backgroundColor: bg, elevation: 0, title: Text('Buscar en web')),
        body: content);
  }
}

class WebRecipeDetail extends StatelessWidget {
  final Map<String, dynamic> recipe;
  final VoidCallback refresh;
  WebRecipeDetail({super.key, required this.recipe, required this.refresh});
  @override
  Widget build(BuildContext context) {
    final ings = (recipe['ingredients'] as List? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    return Scaffold(
      appBar: AppBar(
          backgroundColor: bg,
          elevation: 0,
          title: Text(S(recipe['code']))),
      body: page([
        section(S(recipe['name']),
            '${S(recipe['code'])} · 1 persona · receta de web guardada'),
        if (S(recipe['source']).isNotEmpty)
          card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Fuente', style: TextStyle(fontWeight: FontWeight.w800)),
            SelectableText(S(recipe['source']),
                style: TextStyle(color: muted, fontSize: 13)),
            if (N(recipe['servingsOriginal']) != 1)
              Text(
                  'Receta original para ${fmtQty(N(recipe['servingsOriginal']))} porciones; cantidades ajustadas a 1 persona.',
                  style: TextStyle(color: muted, fontSize: 13)),
          ])),
        section('Escandallo', '${ings.length} ingredientes · costo pendiente'),
        for (final e in ings)
          card(ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(S(e['name'])),
            subtitle: Text(N(e['qty']) > 0
                ? '${fmtQty(N(e['qty']))} ${S(e['unit'])} · 1 persona'
                : 'Sin cantidad · pendiente'),
            trailing: badge('Costo pendiente'),
          )),
        if (S(recipe['procedure']).isNotEmpty) ...[
          section('Procedimiento'),
          card(Text(S(recipe['procedure']))),
        ],
        card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Costo: pendiente de costear con tu catálogo',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: [
            badge('Mano de obra: \$0 pendiente'),
            badge('Overhead: \$0 pendiente'),
            badge('Costos fijos: \$0 pendiente'),
            badge('Vida útil: pendiente'),
            badge('PVP: \$0 pendiente', dark: true),
          ]),
        ])),
        Wrap(spacing: 8, runSpacing: 8, children: [
          FilledButton.icon(
              style: FilledButton.styleFrom(
                  backgroundColor: accent, foregroundColor: onAccent),
              onPressed: () {
                for (final e in ings) {
                  (D['_shopping'] as List).add({
                    'name': S(e['name']),
                    'qty': N(e['qty']) > 0
                        ? '${fmtQty(N(e['qty']))} ${S(e['unit'])}'
                        : 'sin cantidad',
                    'done': false,
                  });
                }
                refresh();
                snack(context,
                    'Ingredientes agregados a lista de compras en Herramientas');
              },
              icon: Icon(Icons.shopping_cart_outlined),
              label: Text('Usar receta · a compras')),
          OutlinedButton.icon(
              onPressed: () async {
                webRecipes.remove(recipe);
                await saveWebRecipes();
                refresh();
                if (context.mounted) Navigator.pop(context);
              },
              icon: Icon(Icons.delete_outline),
              label: Text('Eliminar guardada')),
        ]),
      ]),
    );
  }
}

class RecipesView extends StatefulWidget {
  final VoidCallback refresh;
  RecipesView({super.key, required this.refresh});
  @override
  State<RecipesView> createState() => _RecipesViewState();
}

class _RecipesViewState extends State<RecipesView> {
  String q = '', filter = 'Todas';
  @override
  Widget build(BuildContext context) {
    final favs = (D['_favs'] as List).map((e) => '$e').toSet();
    var rows = L('recipes')
        .where((e) =>
            S(M(e)['name']).toLowerCase().contains(q.toLowerCase()) ||
            S(M(e)['code']).toLowerCase().contains(q.toLowerCase()))
        .toList();
    if (filter == 'Favoritas ★') {
      rows = rows.where((e) => favs.contains('${M(e)['id']}')).toList();
    }
    return ListView.builder(
      padding: EdgeInsets.fromLTRB(16, 4, 16, 32),
      itemCount: rows.length + 1,
      itemBuilder: (_, i) {
        if (i == 0) {
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            section('Recetas Maestras',
                '${L('recipes').length} recetas · cantidades para 1 persona · ${L('recipeIngredients').length} renglones de escandallo'),
            chips(['Todas', 'Favoritas ★', 'Fichas GO DELI'], filter, (v) {
              if (v == 'Fichas GO DELI') {
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => FichasPage(refresh: widget.refresh)));
              } else {
                setState(() => filter = v);
              }
            }),
            searchBox('Buscar receta o código…', (v) => setState(() => q = v)),
            Wrap(spacing: 8, children: [
              FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: accent, foregroundColor: onAccent),
                  onPressed: () async {
                    final r = await formDialog(context, 'Nueva receta',
                        ['code', 'name', 'description', 'cost']);
                    if (r != null) {
                      L('recipes').add({
                        ...r,
                        'id': nextId('recipes'),
                        'cost': N(r['cost']),
                        'servings': 1,
                        'priceSalon': 0,
                        'priceBanquete': 0,
                      });
                      widget.refresh();
                    }
                  },
                  icon: Icon(Icons.add),
                  label: Text('Nueva receta')),
              OutlinedButton.icon(
                  onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => FichasPage(refresh: widget.refresh))),
                  icon: Icon(Icons.description_outlined),
                  label: Text('Fichas GO DELI (${L('fichas').length})')),
              OutlinedButton.icon(
                  onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => WebSearchView(
                              refresh: widget.refresh, embedded: false))),
                  icon: Icon(Icons.travel_explore_outlined),
                  label: Text('Buscar en web')),
            ]),
            if (webRecipes.isNotEmpty) ...[
              SizedBox(height: 6),
              section('Recetas web guardadas',
                  '${webRecipes.length} en este teléfono · 1 persona · costo pendiente'),
              for (final r in webRecipes.reversed)
                card(ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                          color: softFill,
                          borderRadius: BorderRadius.circular(14)),
                      child: Icon(Icons.travel_explore_outlined,
                          color: iconSoft)),
                  title: Text(S(r['name']),
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(
                      '${S(r['code'])} · 1 persona · costo pendiente'),
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => WebRecipeDetail(
                              recipe: r, refresh: widget.refresh))),
                )),
            ],
            SizedBox(height: 10),
          ]);
        }
        final m = M(rows[i - 1]);
        return card(ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Row(mainAxisSize: MainAxisSize.min, children: [
            coverThumb('recipe-${m['id']}'),
            IconButton(
                icon: Icon(
                    favs.contains('${m['id']}')
                        ? Icons.star
                        : Icons.star_border,
                    color: favs.contains('${m['id']}') ? ink : iconSoft),
                onPressed: () => toggleFav(m['id'], widget.refresh)),
          ]),
          title: Text(S(m['name']),
              style: TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(
              '${S(m['code'])} · 1 persona · ${S(m['description'])}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis),
          trailing: Text(money(m['cost']),
              style: TextStyle(fontWeight: FontWeight.w800)),
          onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) =>
                      RecipeDetail(recipe: m, refresh: widget.refresh))),
        ));
      },
    );
  }
}

class RecipeDetail extends StatefulWidget {
  final Map<String, dynamic> recipe;
  final VoidCallback refresh;
  RecipeDetail({super.key, required this.recipe, required this.refresh});
  @override
  State<RecipeDetail> createState() => _RecipeDetailState();
}

class _RecipeDetailState extends State<RecipeDetail> {
  void upd() {
    widget.refresh();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.recipe;
    final lines = L('recipeIngredients')
        .where((e) => M(e)['recipeId'] == r['id'])
        .toList();
    final total = lines.fold<double>(0, (a, e) => a + N(M(e)['cost']));
    return Scaffold(
      appBar: AppBar(
          backgroundColor: bg,
          elevation: 0,
          title: Text(S(r['code']))),
      body: page([
        section(S(r['name']), '${S(r['code'])} · 1 persona'),
        if (S(r['description']).isNotEmpty) card(Text(S(r['description']))),
        photoSection(context, 'recipe-${r['id']}', upd),
        section('Escandallo', '${lines.length} renglones · toca cantidad/costo para recalcular'),
        if (lines.isEmpty)
          card(Text(
              'Sin escandallo por ingrediente capturado. Costo directo pendiente de captura.',
              style: TextStyle(color: muted))),
        for (final e in lines)
          card(ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(S(M(e)['name'])),
            subtitle: Text(
                '${N(M(e)['qty'])} ${S(M(e)['unit'])} · merma ${N(M(e)['wastePct'])}% · ${S(M(e)['stage'])}'),
            trailing: Text(money(M(e)['cost'])),
            onTap: () async {
              final m = M(e);
              final res = await formDialog(
                  context, 'Editar renglón', ['name', 'qty', 'unit', 'wastePct', 'cost'], m);
              if (res != null) {
                m.addAll(res);
                m['qty'] = N(res['qty']);
                m['wastePct'] = N(res['wastePct']);
                m['cost'] = N(res['cost']);
                replaceById('recipeIngredients', m);
                r['cost'] = L('recipeIngredients')
                    .where((x) => M(x)['recipeId'] == r['id'])
                    .fold<double>(0, (a, x) => a + N(M(x)['cost']));
                replaceById('recipes', r);
                upd();
              }
            },
          )),
        OutlinedButton.icon(
            onPressed: () async {
              final res = await formDialog(context, 'Agregar ingrediente',
                  ['name', 'qty', 'unit', 'wastePct', 'cost']);
              if (res != null) {
                L('recipeIngredients').add({
                  ...res,
                  'id': nextId('recipeIngredients'),
                  'recipeId': r['id'],
                  'qty': N(res['qty']),
                  'wastePct': N(res['wastePct']),
                  'cost': N(res['cost']),
                });
                upd();
              }
            },
            icon: Icon(Icons.add),
            label: Text('Agregar ingrediente al escandallo')),
        SizedBox(height: 12),
        card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Costo directo recalculado: ${money(total)}',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: [
            badge('Mano de obra: \$0 pendiente'),
            badge('Overhead: \$0 pendiente'),
            badge('Costos fijos: \$0 pendiente'),
            badge('Vida útil: pendiente'),
            badge('PVP salón: ${N(r['priceSalon']) == 0 ? '\$0 pendiente' : money(r['priceSalon'])}'),
            badge('PVP banquete: ${N(r['priceBanquete']) == 0 ? '\$0 pendiente' : money(r['priceBanquete'])}'),
          ]),
        ])),
        Wrap(spacing: 8, children: [
          FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: accent, foregroundColor: onAccent),
              onPressed: () {
                for (final e in lines) {
                  (D['_shopping'] as List).add({
                    'name': S(M(e)['name']),
                    'qty': '${N(M(e)['qty'])} ${S(M(e)['unit'])}',
                    'done': false,
                  });
                }
                upd();
                snack(context, 'Ingredientes agregados a lista de compras en Herramientas');
              },
              icon: Icon(Icons.shopping_cart_outlined),
              label: Text('Usar receta · a compras')),
          OutlinedButton.icon(
              onPressed: () async {
                final res = await formDialog(context, 'Editar receta',
                    ['code', 'name', 'description', 'priceSalon', 'priceBanquete'], r);
                if (res != null) {
                  r.addAll(res);
                  r['priceSalon'] = N(res['priceSalon']);
                  r['priceBanquete'] = N(res['priceBanquete']);
                  replaceById('recipes', r);
                  upd();
                }
              },
              icon: Icon(Icons.edit_outlined),
              label: Text('Editar')),
          OutlinedButton.icon(
              onPressed: () {
                L('recipes').removeWhere((e) => M(e)['id'] == r['id']);
                widget.refresh();
                Navigator.pop(context);
              },
              icon: Icon(Icons.delete_outline),
              label: Text('Eliminar')),
        ]),
      ]),
    );
  }
}

class FichasPage extends StatelessWidget {
  final VoidCallback refresh;
  FichasPage({super.key, required this.refresh});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            backgroundColor: bg,
            elevation: 0,
            title: Text('Fichas técnicas GO DELI')),
        body: page([
          section('Fichas GO DELI',
              '${L('fichas').length} fichas · ${L('fichaComponents').length} componentes · ${L('fichaIngredients').length} ingredientes'),
          for (final f in L('fichas'))
            card(ListTile(
              contentPadding: EdgeInsets.zero,
              leading: coverThumb('ficha-${M(f)['id']}'),
              title: Text(S(M(f)['name']),
                  style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(
                  '${S(M(f)['category'])} · ${S(M(f)['protein'])} · ${S(M(f)['componentsSummary'])}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis),
              trailing: Wrap(spacing: 4, children: [
                badge('L ${money(M(f)['costLight'])}'),
                badge('PVP \$0 pendiente', dark: true),
              ]),
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          FichaDetail(ficha: M(f), refresh: refresh))),
            )),
        ]),
      );
}

class FichaDetail extends StatefulWidget {
  final Map<String, dynamic> ficha;
  final VoidCallback refresh;
  FichaDetail({super.key, required this.ficha, required this.refresh});
  @override
  State<FichaDetail> createState() => _FichaDetailState();
}

class _FichaDetailState extends State<FichaDetail> {
  void upd() {
    widget.refresh();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.ficha;
    final comps =
        L('fichaComponents').where((e) => M(e)['fichaId'] == f['id']).toList();
    final compIds = comps.map((e) => M(e)['id']).toSet();
    final ings = L('fichaIngredients')
        .where((e) => compIds.contains(M(e)['componentId']))
        .toList();
    return Scaffold(
      appBar: AppBar(
          backgroundColor: bg, elevation: 0, title: Text('Ficha técnica')),
      body: page([
        section(S(f['name']),
            '${S(f['category'])} · ${S(f['protein'])} · ${S(f['season'])}'),
        card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Formato: ${S(f['format'])}'),
          Text('Almacenamiento: ${S(f['storage'])}'),
          Text('Temperatura seguridad: ${S(f['safetyTemp'])}'),
          Text('Tiempo producción: ${S(f['prodTime'])}'),
          SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: [
            badge('Light ${money(f['costLight'])}'),
            badge('Balanceado ${money(f['costBal'])}'),
            badge('Alto ${money(f['costAlto'])}'),
            badge('Mano de obra \$0 pendiente'),
            badge('Overhead \$0 pendiente'),
            badge('Costos fijos \$0 pendiente'),
            badge('Vida útil pendiente'),
            badge('PVP \$0 pendiente', dark: true),
          ]),
        ])),
        photoSection(context, 'ficha-${f['id']}', upd),
        section('Componentes', '${comps.length} componentes'),
        for (final c in comps)
          card(ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('${S(M(c)['code'])} · ${S(M(c)['name'])}'),
            subtitle: Text(
                'Light ${N(M(c)['lightG'])}g · Balanceado ${N(M(c)['balG'])}g · Alto ${N(M(c)['altoG'])}g · ${S(M(c)['utensil'])} · tolerancia ${S(M(c)['tolerance'])}'),
            trailing: Text(money(M(c)['costTotal'])),
          )),
        section('Ingredientes', '${ings.length} ingredientes'),
        for (final e in ings)
          card(ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(S(M(e)['name'])),
            subtitle: Text(
                '${S(M(e)['code'])} · ${N(M(e)['qty'])} ${S(M(e)['unit'])} · ${S(M(e)['stage'])}'),
            trailing: Text(money(M(e)['cost'])),
          )),
        OutlinedButton.icon(
            onPressed: () async {
              final r = await formDialog(context, 'Capturar pendientes',
                  ['laborMinutes', 'laborRate', 'overheadPct', 'fixedMonthly', 'shelfLife', 'priceLight', 'priceBal', 'priceAlto'], f);
              if (r != null) {
                f.addAll(r);
                for (final k in ['laborMinutes', 'laborRate', 'overheadPct', 'fixedMonthly', 'priceLight', 'priceBal', 'priceAlto']) {
                  f[k] = N(r[k]);
                }
                replaceById('fichas', f);
                upd();
              }
            },
            icon: Icon(Icons.edit_outlined),
            label: Text('Capturar MO / overhead / fijos / vida útil / PVP')),
      ]),
    );
  }
}

class SubrecipesView extends StatefulWidget {
  final VoidCallback refresh;
  SubrecipesView({super.key, required this.refresh});
  @override
  State<SubrecipesView> createState() => _SubrecipesViewState();
}

class _SubrecipesViewState extends State<SubrecipesView> {
  String q = '';
  @override
  Widget build(BuildContext context) {
    final rows = L('subrecipes')
        .where((e) => S(M(e)['name']).toLowerCase().contains(q.toLowerCase()))
        .toList();
    return ListView.builder(
      padding: EdgeInsets.fromLTRB(16, 4, 16, 32),
      itemCount: rows.length + 1,
      itemBuilder: (_, i) {
        if (i == 0) {
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            section('Subrecetas', '${L('subrecipes').length} subrecetas · rendimiento 1 unidad'),
            searchBox('Buscar subreceta…', (v) => setState(() => q = v)),
            OutlinedButton.icon(
                onPressed: () async {
                  final r = await formDialog(context, 'Nueva subreceta',
                      ['code', 'name', 'unit', 'yieldLabel', 'costPerUnit', 'wastePct', 'notes']);
                  if (r != null) {
                    L('subrecipes').add({
                      ...r,
                      'id': nextId('subrecipes'),
                      'costPerUnit': N(r['costPerUnit']),
                      'wastePct': N(r['wastePct']),
                    });
                    widget.refresh();
                  }
                },
                icon: Icon(Icons.add),
                label: Text('Nueva subreceta')),
            SizedBox(height: 10),
          ]);
        }
        final m = M(rows[i - 1]);
        return card(ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(S(m['name']),
              style: TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(
              '${S(m['code'])} · ${S(m['yieldLabel'])} · merma ${N(m['wastePct'])}% · ${S(m['notes'])}'),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(N(m['costPerUnit']) == 0
                ? '\$0 pendiente'
                : '${money(m['costPerUnit'])}/${S(m['unit'])}'),
            IconButton(
                icon: Icon(Icons.edit_outlined),
                onPressed: () async {
                  final r = await formDialog(context, 'Editar subreceta',
                      ['code', 'name', 'unit', 'yieldLabel', 'costPerUnit', 'wastePct', 'notes'], m);
                  if (r != null) {
                    m.addAll(r);
                    m['costPerUnit'] = N(r['costPerUnit']);
                    m['wastePct'] = N(r['wastePct']);
                    replaceById('subrecipes', m);
                    widget.refresh();
                  }
                }),
            IconButton(
                icon: Icon(Icons.delete_outline),
                onPressed: () {
                  L('subrecipes').removeWhere((e) => M(e)['id'] == m['id']);
                  widget.refresh();
                }),
          ]),
        ));
      },
    );
  }
}

class InventoryView extends StatefulWidget {
  final VoidCallback refresh;
  InventoryView({super.key, required this.refresh});
  @override
  State<InventoryView> createState() => _InventoryViewState();
}

class _InventoryViewState extends State<InventoryView> {
  String q = '';
  @override
  Widget build(BuildContext context) {
    final insumos = L('insumos');
    final valor = insumos.fold<double>(
        0, (a, e) => a + N(M(e)['price']) * N(M(e)['stock']));
    final low = insumos
        .where((e) => N(M(e)['minStock']) > 0 && N(M(e)['stock']) < N(M(e)['minStock']))
        .length;
    final warehouses = <String, int>{};
    for (final e in insumos) {
      final w = S(M(e)['warehouse']).isEmpty ? 'Sin almacén' : S(M(e)['warehouse']);
      warehouses[w] = (warehouses[w] ?? 0) + 1;
    }
    final rows = insumos
        .where((e) => S(M(e)['name']).toLowerCase().contains(q.toLowerCase()))
        .toList();
    return ListView.builder(
      padding: EdgeInsets.fromLTRB(16, 4, 16, 32),
      itemCount: rows.length + 1,
      itemBuilder: (_, i) {
        if (i == 0) {
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            section('Inventarios & Almacén',
                'Valorización ${money(valor)} · $low en stock bajo'),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final e in warehouses.entries) badge('${e.key}: ${e.value}')
            ]),
            SizedBox(height: 12),
            searchBox('Buscar en inventario…', (v) => setState(() => q = v)),
          ]);
        }
        final m = M(rows[i - 1]);
        return card(Row(children: [
          Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(S(m['name']), style: TextStyle(fontWeight: FontWeight.w700)),
            Text('${S(m['warehouse'])} · mín ${N(m['minStock']).round()} ${S(m['unit'])}',
                style: TextStyle(color: muted, fontSize: 12)),
          ])),
          IconButton(
              icon: Icon(Icons.remove_circle_outline),
              onPressed: () {
                m['stock'] = (N(m['stock']) - 1).clamp(0, 1e9);
                replaceById('insumos', m);
                widget.refresh();
              }),
          badge('${N(m['stock']).round()} ${S(m['unit'])}', dark: true),
          IconButton(
              icon: Icon(Icons.add_circle_outline),
              onPressed: () {
                m['stock'] = N(m['stock']) + 1;
                replaceById('insumos', m);
                widget.refresh();
              }),
        ]));
      },
    );
  }
}

class PurchasesView extends StatelessWidget {
  final VoidCallback refresh;
  PurchasesView({super.key, required this.refresh});
  @override
  Widget build(BuildContext context) {
    final suppliers = <String, int>{};
    for (final e in L('insumos')) {
      final s = S(M(e)['supplier']);
      if (s.isNotEmpty) suppliers[s] = (suppliers[s] ?? 0) + 1;
    }
    final sorted = suppliers.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return page([
      section('Compras & Proveedores', '${L('purchaseOrders').length} órdenes de compra'),
      for (final po in L('purchaseOrders'))
        card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
                child: Text('${S(M(po)['code'])} · ${S(M(po)['supplier'])}',
                    style: TextStyle(fontWeight: FontWeight.w800))),
            Text(money(M(po)['amount']),
                style: TextStyle(fontWeight: FontWeight.w800)),
          ]),
          Text(S(M(po)['dateStr']), style: TextStyle(color: muted, fontSize: 12)),
          SizedBox(height: 8),
          Row(children: [
            blackDropdown(
                S(M(po)['status']),
                ['Pendiente', 'En tránsito', 'Recibida', 'Cancelada'], (v) {
              final m = M(po);
              m['status'] = v;
              replaceById('purchaseOrders', m);
              refresh();
            }),
            Spacer(),
            IconButton(
                icon: Icon(Icons.edit_outlined),
                onPressed: () async {
                  final m = M(po);
                  final r = await formDialog(context, 'Editar orden',
                      ['code', 'supplier', 'amount', 'dateStr'], m);
                  if (r != null) {
                    m.addAll(r);
                    m['amount'] = N(r['amount']);
                    replaceById('purchaseOrders', m);
                    refresh();
                  }
                }),
            IconButton(
                icon: Icon(Icons.delete_outline),
                onPressed: () {
                  L('purchaseOrders')
                      .removeWhere((e) => M(e)['id'] == M(po)['id']);
                  refresh();
                }),
          ]),
        ])),
      FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: accent, foregroundColor: onAccent),
          onPressed: () async {
            final r = await formDialog(context, 'Nueva orden de compra',
                ['code', 'supplier', 'amount', 'dateStr']);
            if (r != null) {
              L('purchaseOrders').add({
                ...r,
                'id': nextId('purchaseOrders'),
                'amount': N(r['amount']),
                'status': 'Pendiente',
              });
              refresh();
            }
          },
          icon: Icon(Icons.add),
          label: Text('Nueva orden de compra')),
      section('Precios críticos de proveedor'),
      for (final s in L('supplierPrices'))
        card(ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(S(M(s)['ingredient'])),
          subtitle: Text('${S(M(s)['supplier'])} · ${S(M(s)['note'])}'),
          trailing: badge(
              '${money(M(s)['price'])}/${S(M(s)['unit'])} · ${N(M(s)['variation'])}%',
              dark: true),
        )),
      section('Proveedores del catálogo'),
      for (final e in sorted.take(20))
        card(ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(e.key),
            trailing: badge('${e.value} insumos'))),
    ]);
  }
}

class PlannerView extends StatelessWidget {
  final VoidCallback refresh;
  PlannerView({super.key, required this.refresh});
  @override
  Widget build(BuildContext context) {
    final planner = M(D['_planner'] ?? {});
    final days = ['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo'];
    final recipeNames = L('recipes').map((e) => S(M(e)['name'])).toList();
    return page([
      section('Planificador Producción', 'Estaciones KDS, semana y lotes GO DELI'),
      section('Estaciones KDS'),
      for (final s in L('stations'))
        card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
                child: Text(S(M(s)['name']),
                    style: TextStyle(fontWeight: FontWeight.w800))),
            badge('${N(M(s)['progress']).round()}%', dark: true),
          ]),
          Text(S(M(s)['note']), style: TextStyle(color: muted, fontSize: 12)),
          Slider(
            value: N(M(s)['progress']).clamp(0, 100).toDouble(),
            min: 0,
            max: 100,
            activeColor: accent,
            onChanged: (v) {
              final m = M(s);
              m['progress'] = v.round();
              replaceById('stations', m);
              refresh();
            },
          ),
        ])),
      OutlinedButton.icon(
          onPressed: () async {
            final r = await formDialog(
                context, 'Nueva estación', ['name', 'note', 'progress']);
            if (r != null) {
              L('stations').add(
                  {...r, 'id': nextId('stations'), 'progress': N(r['progress'])});
              refresh();
            }
          },
          icon: Icon(Icons.add),
          label: Text('Nueva estación')),
      section('Planificador semanal'),
      for (final d in days)
        card(Row(children: [
          SizedBox(
              width: 90,
              child: Text(d, style: TextStyle(fontWeight: FontWeight.w800))),
          Expanded(
              child: Text(S(planner[d]).isEmpty ? 'Sin asignar' : S(planner[d]),
                  overflow: TextOverflow.ellipsis)),
          IconButton(
              icon: Icon(Icons.edit_outlined),
              onPressed: () async {
                final r = await formDialog(context, 'Receta del $d', ['receta'],
                    {'receta': S(planner[d])});
                if (r != null) {
                  planner[d] = r['receta'];
                  D['_planner'] = planner;
                  refresh();
                }
              }),
        ])),
      if (recipeNames.isNotEmpty)
        Text('${recipeNames.length} recetas disponibles para planificar.',
            style: TextStyle(color: muted, fontSize: 12)),
      section('Producción GO DELI',
          '${L('fichas').length} fichas listas para lote'),
      FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: accent, foregroundColor: onAccent),
          onPressed: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => FichasPage(refresh: refresh))),
          icon: Icon(Icons.factory_outlined),
          label: Text('Abrir fichas de producción')),
      section('Eventos en producción'),
      for (final e in L('events'))
        card(ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(S(M(e)['name'])),
            subtitle: Text('${S(M(e)['dateStr'])} · ${N(M(e)['pax']).round()} pax · ${S(M(e)['venue'])}'),
            trailing: badge(S(M(e)['status']), dark: true))),
    ]);
  }
}

class EventsView extends StatelessWidget {
  final VoidCallback refresh;
  EventsView({super.key, required this.refresh});
  @override
  Widget build(BuildContext context) => page([
        section('Eventos & Banquetes', '${L('events').length} eventos'),
        for (final e in L('events'))
          card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                  child: Text(S(M(e)['name']),
                      style: TextStyle(fontWeight: FontWeight.w800))),
              Text(money(M(e)['amount']),
                  style: TextStyle(fontWeight: FontWeight.w800)),
            ]),
            Text(
                '${S(M(e)['dateStr'])} · ${N(M(e)['pax']).round()} pax · ${S(M(e)['venue'])} · food cost ${N(M(e)['foodCostPct'])}%',
                style: TextStyle(color: muted, fontSize: 12)),
            SizedBox(height: 8),
            bar(N(M(e)['collectedPct'])),
            Text('Cobrado ${N(M(e)['collectedPct']).round()}%',
                style: TextStyle(fontSize: 11, color: muted)),
            SizedBox(height: 8),
            Row(children: [
              blackDropdown(S(M(e)['status']),
                  ['Cotización', 'Programado', 'En servicio hoy', 'Confirmado', 'Cerrado'],
                  (v) {
                final m = M(e);
                m['status'] = v;
                replaceById('events', m);
                refresh();
              }),
              Spacer(),
              IconButton(
                  icon: Icon(Icons.edit_outlined),
                  onPressed: () async {
                    final m = M(e);
                    final r = await formDialog(context, 'Editar evento',
                        ['name', 'dateStr', 'pax', 'venue', 'amount', 'collectedPct', 'foodCostPct'], m);
                    if (r != null) {
                      m.addAll(r);
                      for (final k in ['pax', 'amount', 'collectedPct', 'foodCostPct']) {
                        m[k] = N(r[k]);
                      }
                      replaceById('events', m);
                      refresh();
                    }
                  }),
              IconButton(
                  icon: Icon(Icons.delete_outline),
                  onPressed: () {
                    L('events').removeWhere((x) => M(x)['id'] == M(e)['id']);
                    refresh();
                  }),
            ]),
          ])),
        FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: accent, foregroundColor: onAccent),
            onPressed: () async {
              final r = await formDialog(context, 'Nuevo evento',
                  ['name', 'dateStr', 'pax', 'venue', 'amount']);
              if (r != null) {
                L('events').add({
                  ...r,
                  'id': nextId('events'),
                  'pax': N(r['pax']),
                  'amount': N(r['amount']),
                  'collectedPct': 0,
                  'foodCostPct': 0,
                  'status': 'Cotización',
                });
                refresh();
              }
            },
            icon: Icon(Icons.add),
            label: Text('Nuevo evento')),
      ]);
}

class ToolsView extends StatefulWidget {
  final VoidCallback refresh;
  ToolsView({super.key, required this.refresh});
  @override
  State<ToolsView> createState() => _ToolsViewState();
}

class _ToolsViewState extends State<ToolsView> {
  String recipe = '';
  double personas = 1;
  @override
  Widget build(BuildContext context) {
    final shopping = D['_shopping'] as List;
    final planner = M(D['_planner'] ?? {});
    final recipes = L('recipes');
    final sel = recipes.where((e) => S(M(e)['name']) == recipe).toList();
    final cost = sel.isEmpty ? 0.0 : N(M(sel.first)['cost']) * personas;
    return page([
      section('Herramientas',
          'Lista de compras, calculadora, planificador y respaldo'),
      section('Lista de compras automática', '${shopping.length} renglones'),
      if (shopping.isEmpty)
        card(Text(
            'Vacía. Usa “Usar receta · a compras” en una receta o agrega manual.',
            style: TextStyle(color: muted))),
      for (var i = 0; i < shopping.length; i++)
        card(CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          activeColor: accent,
          checkColor: onAccent,
          value: M(shopping[i])['done'] == true,
          title: Text(S(M(shopping[i])['name'])),
          subtitle: Text(S(M(shopping[i])['qty'])),
          onChanged: (v) {
            final m = M(shopping[i]);
            m['done'] = v ?? false;
            shopping[i] = m;
            widget.refresh();
            setState(() {});
          },
        )),
      Wrap(spacing: 8, children: [
        OutlinedButton.icon(
            onPressed: () async {
              final r = await formDialog(
                  context, 'Agregar a compras', ['name', 'qty']);
              if (r != null) {
                shopping.add({...r, 'done': false});
                widget.refresh();
                setState(() {});
              }
            },
            icon: Icon(Icons.add),
            label: Text('Agregar manual')),
        OutlinedButton.icon(
            onPressed: () {
              shopping.clear();
              widget.refresh();
              setState(() {});
            },
            icon: Icon(Icons.delete_outline),
            label: Text('Vaciar lista')),
        OutlinedButton.icon(
            onPressed: () => textDialog(
                context,
                'Lista de compras',
                shopping
                    .map((e) => '${M(e)['done'] == true ? '✓' : '□'} ${S(M(e)['name'])} — ${S(M(e)['qty'])}')
                    .join('\n')),
            icon: Icon(Icons.ios_share_outlined),
            label: Text('Exportar texto')),
      ]),
      section('Calculadora de costos por receta'),
      card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        DropdownButtonFormField<String>(
          value: recipe.isEmpty ? null : recipe,
          hint: Text('Elige receta'),
          items: recipes
              .map((e) => DropdownMenuItem(
                  value: S(M(e)['name']), child: Text(S(M(e)['name']))))
              .toList(),
          onChanged: (v) => setState(() => recipe = v ?? ''),
        ),
        SizedBox(height: 12),
        Text('Personas: ${personas.round()}'),
        Slider(
            value: personas,
            min: 1,
            max: 500,
            divisions: 499,
            activeColor: accent,
            onChanged: (v) => setState(() => personas = v)),
        Text('Costo directo escalado: ${money(cost)}',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        Text('Base 1 persona. Mano de obra/overhead/PVP pendientes \$0.',
            style: TextStyle(color: muted, fontSize: 12)),
      ])),
      section('Planificador semanal'),
      for (final d in ['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo'])
        card(ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(d, style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text(S(planner[d]).isEmpty ? 'Sin asignar' : S(planner[d])))),
      section('Respaldo e importación'),
      Wrap(spacing: 8, runSpacing: 8, children: [
        FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: accent, foregroundColor: onAccent),
            onPressed: () => textDialog(context, 'Respaldo Mise en Place (JSON)',
                JsonEncoder.withIndent('  ').convert(D)),
            icon: Icon(Icons.backup_outlined),
            label: Text('Exportar respaldo')),
        OutlinedButton.icon(
            onPressed: () async {
              final c = TextEditingController();
              final ok = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                        title: Text('Importar respaldo JSON'),
                        content: TextField(
                            controller: c,
                            maxLines: 8,
                            decoration:
                                InputDecoration(hintText: 'Pega el JSON')),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: Text('Cancelar')),
                          FilledButton(
                              style: FilledButton.styleFrom(backgroundColor: accent, foregroundColor: onAccent),
                              onPressed: () => Navigator.pop(context, true),
                              child: Text('Restaurar')),
                        ],
                      ));
              if (ok == true) {
                try {
                  D = Map<String, dynamic>.from(
                      jsonDecode(c.text) as Map);
                  ensureDefaults();
                  widget.refresh();
                  setState(() {});
                  if (context.mounted) snack(context, 'Respaldo restaurado');
                } catch (_) {
                  if (context.mounted) snack(context, 'JSON no válido');
                }
              }
            },
            icon: Icon(Icons.restore_outlined),
            label: Text('Importar respaldo')),
        OutlinedButton.icon(
            onPressed: () => importCsv(context, widget.refresh),
            icon: Icon(Icons.upload_file_outlined),
            label: Text('Importar insumos CSV')),
      ]),
    ]);
  }
}

class ReportsView extends StatelessWidget {
  final VoidCallback refresh;
  ReportsView({super.key, required this.refresh});
  String report() {
    final cero = L('insumos').where((e) => N(M(e)['price']) == 0).length;
    final valor = L('insumos')
        .fold<double>(0, (a, e) => a + N(M(e)['price']) * N(M(e)['stock']));
    final b = StringBuffer()
      ..writeln('MISE EN PLACE · REPORTE')
      ..writeln('Recetas: ${L('recipes').length}')
      ..writeln('Subrecetas: ${L('subrecipes').length}')
      ..writeln('Insumos: ${L('insumos').length} ($cero en \$0 pendiente)')
      ..writeln('Fichas GO DELI: ${L('fichas').length}')
      ..writeln('Escandallo: ${L('recipeIngredients').length} renglones')
      ..writeln('Valorización inventario: ${money(valor)}')
      ..writeln('Eventos: ${L('events').length}')
      ..writeln('')
      ..writeln('KPIs:');
    for (final k in L('kpis')) {
      b.writeln('- ${S(M(k)['label'])}: ${S(M(k)['primaryValue'])} ${S(M(k)['secondaryValue'])}');
    }
    b.writeln('\nPendientes sin inventar: mano de obra, overhead, costos fijos, vida útil y PVP en \$0 pendiente.');
    return b.toString();
  }

  @override
  Widget build(BuildContext context) {
    final expensive = [...L('recipes')]
      ..sort((a, b) => N(M(b)['cost']).compareTo(N(M(a)['cost'])));
    return page([
      section('Reportes & Métricas'),
      donutChart(
          'Insumos por precio',
          [
            MapEntry('Con precio',
                L('insumos').where((e) => N(M(e)['price']) > 0).length),
            MapEntry('En \$0 pendiente',
                L('insumos').where((e) => N(M(e)['price']) == 0).length),
          ],
          centerTop: '${L('insumos').length}',
          centerBottom: 'insumos'),
      horizontalBars(
          'Recetas de mayor costo',
          expensive
              .map((e) => MapEntry(S(M(e)['name']), N(M(e)['cost'])))
              .toList(),
          fmt: (v) => money(v),
          take: 6),
      card(SelectableText(report())),
      FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: accent, foregroundColor: onAccent),
          onPressed: () => textDialog(context, 'Reporte exportable', report()),
          icon: Icon(Icons.ios_share_outlined),
          label: Text('Exportar reporte en texto')),
      section('Recetas más caras'),
      for (final r in expensive.take(10))
        card(ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(S(M(r)['name'])),
            subtitle: Text('${S(M(r)['code'])} · 1 persona'),
            trailing: Text(money(M(r)['cost'])))),
      section('Matriz P&L'),
      for (final p in L('plRows'))
        card(ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(S(M(p)['module'])),
            subtitle: Text(S(M(p)['detail'])),
            trailing: Text(S(M(p)['amount'])))),
    ]);
  }
}

class ConfigView extends StatelessWidget {
  final VoidCallback refresh;
  ConfigView({super.key, required this.refresh});
  @override
  Widget build(BuildContext context) {
    final s = M(D['settings'] ?? {});
    return page([
      section('Configuración', 'Sede, chef, importaciones y datos'),
      card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ListTile(
            contentPadding: EdgeInsets.zero,
            leading: autoLogo('assets/logo_circular.png', cardC,
                width: 64, height: 64),
            title: Text('gastro · Recipes cuisine book',
                style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text('${S(s['sede'])} · ${S(s['chef'])} · ${S(s['chef_role'])}')),
        Text('Cuenta regresiva: ${S(s['countdown_label'])} ${S(s['countdown'])}'),
        Text('Último corte: ${S(s['last_cut'])}'),
        Text('Meta teórica food cost: ${S(s['meta_teorica'])}%'),
        Text('Acceso: solo contraseña 1991.'),
      ])),
      FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: accent, foregroundColor: onAccent),
          onPressed: () async {
            final r = await formDialog(context, 'Editar configuración',
                ['sede', 'chef', 'chef_role', 'countdown', 'countdown_label', 'meta_teorica', 'timeframe'], s);
            if (r != null) {
              s.addAll(r);
              D['settings'] = s;
              refresh();
            }
          },
          icon: Icon(Icons.edit_outlined),
          label: Text('Editar sede / chef')),
      section('Importaciones'),
      Wrap(spacing: 8, runSpacing: 8, children: [
        OutlinedButton.icon(
            onPressed: () => importCsv(context, refresh),
            icon: Icon(Icons.upload_file_outlined),
            label: Text('Importar insumos Excel/CSV')),
        OutlinedButton.icon(
            onPressed: () => snack(context,
                'Fichas GO DELI ya cargadas: ${L('fichas').length} fichas, ${L('fichaComponents').length} componentes, ${L('fichaIngredients').length} ingredientes'),
            icon: Icon(Icons.description_outlined),
            label: Text('Fichas GO DELI cargadas')),
        OutlinedButton.icon(
            onPressed: () => snack(context,
                'Insumos Grupo Paola cargados: ${L('insumos').length}'),
            icon: Icon(Icons.inventory_2_outlined),
            label: Text('Insumos Grupo Paola cargados')),
      ]),
      section('Datos locales'),
      card(Text(
          'Cambios guardados en este teléfono con shared_preferences.\n'
          'Recetas ${L('recipes').length} · Subrecetas ${L('subrecipes').length} · Insumos ${L('insumos').length} · '
          'Fichas ${L('fichas').length} · Escandallo ${L('recipeIngredients').length} renglones.')),
      OutlinedButton.icon(
          onPressed: () async {
            final ok = await showDialog<bool>(
                context: context,
                builder: (_) => AlertDialog(
                      title: Text('Restablecer datos'),
                      content: Text(
                          'Se borran los cambios locales y vuelve la data original de la app.'),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: Text('Cancelar')),
                        FilledButton(
                            style: FilledButton.styleFrom(backgroundColor: accent, foregroundColor: onAccent),
                            onPressed: () => Navigator.pop(context, true),
                            child: Text('Restablecer')),
                      ],
                    ));
            if (ok == true) {
              await prefs.remove(stateKey);
              D = Map<String, dynamic>.from(jsonDecode(
                  await rootBundle.loadString('assets/data.json')) as Map);
              ensureDefaults();
              refresh();
              if (context.mounted) snack(context, 'Datos restablecidos');
            }
          },
          icon: Icon(Icons.restart_alt_outlined),
          label: Text('Restablecer datos originales')),
    ]);
  }
}

/// Módulo Diseño: logo circular sin fondo y paleta de colores de la app.
/// Presets (gris mate, claro moderno, oscuro) y personalizado con
/// sliders RGB + hex. Se guarda en el teléfono y aplica a toda la app.
class DesignView extends StatefulWidget {
  final VoidCallback refresh;
  DesignView({super.key, required this.refresh});
  @override
  State<DesignView> createState() => _DesignViewState();
}

class _DesignViewState extends State<DesignView> {
  // clave, etiqueta
  static final fields = [
    ['bg', 'Fondo'],
    ['card', 'Tarjetas'],
    ['border', 'Bordes'],
    ['ink', 'Texto'],
    ['muted', 'Texto secundario'],
    ['accent', 'Botones / acento'],
    ['login', 'Inicio / login'],
    ['icon', 'Iconos'],
    ['soft', 'Rellenos suaves'],
  ];

  Color colorOf(String k) => Color(currentPaletteMap()[k]!);

  void setColor(String k, Color c) {
    final m = currentPaletteMap();
    m[k] = c.toARGB32();
    paletteName = 'Personalizado';
    applyPaletteMap(m);
    savePalette();
    setState(() {});
  }

  void applyPreset(PalettePreset p) {
    paletteName = p.name;
    applyPaletteMap(p.colors);
    savePalette();
    setState(() {});
    snack(context, 'Paleta ${p.name} aplicada');
  }

  Widget rgbSlider(String k, String label, int value,
      ValueChanged<int> onChanged) {
    return Row(children: [
      SizedBox(
          width: 22,
          child: Text(label,
              style: TextStyle(fontWeight: FontWeight.w700, color: muted))),
      Expanded(
        child: Slider(
          value: value.toDouble(),
          min: 0,
          max: 255,
          divisions: 255,
          activeColor: accent,
          inactiveColor: softFill,
          onChanged: (v) => onChanged(v.round()),
        ),
      ),
      SizedBox(
          width: 36,
          child: Text('$value', textAlign: TextAlign.right)),
    ]);
  }

  Widget colorEditor(String k, String label) {
    final c = colorOf(k);
    final r = (c.r * 255).round();
    final g = (c.g * 255).round();
    final b = (c.b * 255).round();
    return card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
              color: c,
              border: Border.all(color: borderC),
              borderRadius: BorderRadius.circular(12)),
        ),
        SizedBox(width: 12),
        Expanded(
            child: Text(label,
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
        SizedBox(
          width: 110,
          child: TextFormField(
            key: ValueKey('$k-${hexOf(c)}'),
            initialValue: hexOf(c),
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
                labelText: 'Hex', isDense: true, hintText: '#RRGGBB'),
            onFieldSubmitted: (t) {
              final parsed = parseHex(t);
              if (parsed != null) {
                setColor(k, parsed);
              } else {
                snack(context, 'Hex no válido. Ejemplo: #C4C4C4');
                setState(() {});
              }
            },
          ),
        ),
      ]),
      SizedBox(height: 6),
      rgbSlider(k, 'R', r, (v) => setColor(k, Color.fromARGB(255, v, g, b))),
      rgbSlider(k, 'G', g, (v) => setColor(k, Color.fromARGB(255, r, v, b))),
      rgbSlider(k, 'B', b, (v) => setColor(k, Color.fromARGB(255, r, g, v))),
    ]));
  }

  @override
  Widget build(BuildContext context) {
    return page([
      section('Diseño', 'Logo y paleta de colores de gastro'),
      // Logo circular sin fondo sobre el gris de inicio.
      Container(
        margin: EdgeInsets.only(bottom: 12),
        padding: EdgeInsets.all(20),
        decoration: BoxDecoration(
            color: matteGray, borderRadius: BorderRadius.circular(22)),
        child: Column(children: [
          autoLogo('assets/logo_circular.png', matteGray,
              width: 260, height: 260),
          SizedBox(height: 10),
          Text(
              isLightBg(matteGray)
                  ? 'Logo sin fondo · negro en automático sobre fondo claro'
                  : 'Logo sin fondo · blanco en automático sobre fondo oscuro',
              style: TextStyle(
                  color: isLightBg(matteGray)
                      ? Color(0xFF333333)
                      : Color(0xFFD6D6D6),
                  fontWeight: FontWeight.w700)),
        ]),
      ),
      card(Row(children: [
        autoLogo('assets/logo_circular.png', cardC, width: 84, height: 84),
        SizedBox(width: 14),
        Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              Text('GASTRO · CHRISTIAN LINARES',
                  style: TextStyle(fontWeight: FontWeight.w800)),
              Text('199 · CREATIVA — logo transparente: negro en automático '
                  'si el fondo es claro, blanco si es oscuro.',
                  style: TextStyle(color: muted, fontSize: 13)),
            ])),
      ])),
      section('Paleta', 'Actual: $paletteName · se guarda en este teléfono'),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final p in palettePresets)
          ChoiceChip(
            label: Text(p.name),
            selected: paletteName == p.name,
            onSelected: (_) => applyPreset(p),
            selectedColor: accent,
            backgroundColor: cardC,
            labelStyle: TextStyle(
                color: paletteName == p.name ? onAccent : ink),
            side: BorderSide(color: borderC),
            checkmarkColor: onAccent,
          ),
        ChoiceChip(
          label: Text('Personalizado'),
          selected: paletteName == 'Personalizado',
          onSelected: (_) => setState(() => paletteName = 'Personalizado'),
          selectedColor: accent,
          backgroundColor: cardC,
          labelStyle: TextStyle(
              color: paletteName == 'Personalizado' ? onAccent : ink),
          side: BorderSide(color: borderC),
          checkmarkColor: onAccent,
        ),
      ]),
      SizedBox(height: 14),
      // Vista previa en vivo
      card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Vista previa',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
        SizedBox(height: 10),
        Container(
          padding: EdgeInsets.all(14),
          decoration: BoxDecoration(
              color: bg,
              border: Border.all(color: borderC),
              borderRadius: BorderRadius.circular(16)),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Icon(Icons.restaurant_menu_outlined, color: iconSoft),
                  SizedBox(width: 8),
                  Text('Recetas Maestras',
                      style: TextStyle(
                          color: ink, fontWeight: FontWeight.w800)),
                ]),
                SizedBox(height: 6),
                Text('Texto secundario de ejemplo',
                    style: TextStyle(color: muted, fontSize: 13)),
                SizedBox(height: 12),
                Row(children: [
                  badge('Etiqueta'),
                  SizedBox(width: 8),
                  badge('Seleccionado', dark: true),
                ]),
                SizedBox(height: 12),
                FilledButton(
                    style: FilledButton.styleFrom(
                        backgroundColor: accent, foregroundColor: onAccent),
                    onPressed: () {},
                    child: Text('Botón principal')),
              ]),
        ),
      ])),
      section('Corregir / modificar colores',
          'Mueve los sliders o escribe el hex; aplica a toda la app al momento'),
      for (final f in fields) colorEditor(f[0], f[1]),
      OutlinedButton.icon(
        onPressed: () => applyPreset(palettePresets[1]),
        icon: Icon(Icons.restart_alt_outlined),
        label: Text('Restablecer paleta claro moderno'),
      ),
      SizedBox(height: 8),
      Text(
          'La paleta se guarda en este teléfono y se aplica al abrir la app, '
          'incluido el inicio. Restablecer datos en Configuración no borra la paleta.',
          style: TextStyle(color: muted, fontSize: 12)),
    ]);
  }
}
