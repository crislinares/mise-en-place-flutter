import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

const bg = Color(0xFFF5F5F2);
const borderC = Color(0xFFE4E4E0);
const ink = Color(0xFF171713);
const muted = Color(0xFF6B6B64);
const red = Color(0xFFE63A3A);

Map<String, dynamic> D = {};
late SharedPreferences prefs;
const stateKey = 'mise_state_v11';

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
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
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
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'gastro',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          // Material 3 nativo Android, tipografía del sistema (Roboto).
          useMaterial3: true,
          brightness: Brightness.light,
          scaffoldBackgroundColor: bg,
          colorScheme: ColorScheme.fromSeed(
            seedColor: ink,
            brightness: Brightness.light,
            primary: ink,
            onPrimary: Colors.white,
            surface: Colors.white,
            onSurface: ink,
          ),
          appBarTheme: const AppBarTheme(
            backgroundColor: bg,
            foregroundColor: ink,
            elevation: 0,
            scrolledUnderElevation: 0,
            centerTitle: false,
            systemOverlayStyle: SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness: Brightness.dark,
              statusBarBrightness: Brightness.light,
            ),
          ),
          chipTheme: ChipThemeData(
            backgroundColor: Colors.white,
            selectedColor: ink,
            checkmarkColor: Colors.white,
            side: const BorderSide(color: borderC),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999)),
          ),
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
              backgroundColor: ink,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999)),
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            ),
          ),
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
              foregroundColor: ink,
              side: const BorderSide(color: borderC),
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999)),
              padding:
                  const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            ),
          ),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(foregroundColor: ink),
          ),
          navigationBarTheme: NavigationBarThemeData(
            backgroundColor: Colors.white,
            elevation: 0,
            height: 72,
            indicatorColor: const Color(0xFFE9E9E2),
            labelTextStyle: WidgetStateProperty.resolveWith(
              (states) => TextStyle(
                fontSize: 12,
                fontWeight: states.contains(WidgetState.selected)
                    ? FontWeight.w700
                    : FontWeight.w500,
                color: ink,
              ),
            ),
            iconTheme: WidgetStateProperty.resolveWith(
              (states) => IconThemeData(
                color: ink,
                size: states.contains(WidgetState.selected) ? 26 : 24,
              ),
            ),
          ),
          drawerTheme: const DrawerThemeData(
            backgroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.horizontal(right: Radius.circular(24)),
            ),
          ),
          listTileTheme: const ListTileThemeData(
            iconColor: ink,
            textColor: ink,
          ),
          snackBarTheme: SnackBarThemeData(
            backgroundColor: ink,
            contentTextStyle: const TextStyle(color: Colors.white),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14)),
          ),
          progressIndicatorTheme:
              const ProgressIndicatorThemeData(color: ink),
          dividerTheme: const DividerThemeData(color: borderC, thickness: 1),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: borderC)),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: borderC)),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: ink, width: 1.5)),
          ),
        ),
        home: const Splash(),
      );
}

/// Splash nativo gastro: logo, nombre y carga breve antes del login.
class Splash extends StatefulWidget {
  const Splash({super.key});
  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> {
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1100), () {
      if (!mounted) return;
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => const Login()));
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Image.asset('assets/icon.png',
                    width: 300, height: 300, fit: BoxFit.contain),
                const SizedBox(height: 8),
                const Text('gastro',
                    style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5)),
                const SizedBox(height: 4),
                const Text('Recipes cuisine book',
                    style: TextStyle(color: muted, fontSize: 14)),
                const SizedBox(height: 32),
                const SizedBox(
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
  const Login({super.key});
  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  final c = TextEditingController();
  String err = '';
  void enter() {
    if (c.text.trim() == '1991') {
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => const Home()));
    } else {
      setState(() => err = 'Contraseña incorrecta. Toca 1991 para entrar.');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    child: Image.asset('assets/icon.png',
                        width: 260, height: 260, fit: BoxFit.contain)),
                const SizedBox(height: 20),
                const Text('¡Hola, bienvenido de nuevo!',
                    textAlign: TextAlign.center,
                    style:
                        TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                const Text('Ingresa tu contraseña para continuar.',
                    style: TextStyle(color: muted)),
                const SizedBox(height: 22),
                TextField(
                  controller: c,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  onSubmitted: (_) => enter(),
                  decoration: const InputDecoration(
                      labelText: 'Contraseña',
                      prefixIcon: Icon(Icons.lock_outline)),
                ),
                if (err.isNotEmpty)
                  Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(err,
                          style: const TextStyle(color: red, fontSize: 13))),
                const SizedBox(height: 14),
                SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                        style: FilledButton.styleFrom(
                            backgroundColor: ink,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(999))),
                        onPressed: enter,
                        child: const Text('Entrar'))),
                const SizedBox(height: 12),
                OutlinedButton(
                    style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999))),
                    onPressed: () {
                      c.text = '1991';
                      enter();
                    },
                    child: const Text('1991')),
                const SizedBox(height: 28),
                const Text('gastro · Recipes cuisine book',
                    style: TextStyle(color: muted, fontSize: 12)),
              ]),
            ),
          ),
        ),
      );
}

Widget card(Widget child, {EdgeInsets? p}) => Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: p ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: borderC),
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [
            BoxShadow(
                color: Color(0x0A000000), blurRadius: 10, offset: Offset(0, 3))
          ]),
      child: child,
    );

Widget badge(String t, {bool dark = false}) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
          color: dark ? ink : const Color(0xFFF0F0EB),
          borderRadius: BorderRadius.circular(999)),
      child: Text(t,
          style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: dark ? Colors.white : ink)),
    );

Widget section(String t, [String? sub]) => Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(t,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
        if (sub != null)
          Text(sub, style: const TextStyle(color: muted, fontSize: 13)),
      ]),
    );

Widget chips(List<String> opts, String sel, ValueChanged<String> on) =>
    SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
          children: opts
              .map((o) => Padding(
                    padding: const EdgeInsets.only(right: 8, bottom: 10),
                    child: ChoiceChip(
                      label: Text(o),
                      selected: sel == o,
                      onSelected: (_) => on(o),
                      selectedColor: ink,
                      backgroundColor: Colors.white,
                      labelStyle: TextStyle(
                          color: sel == o ? Colors.white : ink, fontSize: 13),
                      side: const BorderSide(color: borderC),
                      showCheckmark: true,
                      checkmarkColor: Colors.white,
                    ),
                  ))
              .toList()),
    );

Widget searchBox(String hint, ValueChanged<String> on) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
          onChanged: on,
          decoration:
              InputDecoration(hintText: hint, prefixIcon: const Icon(Icons.search))),
    );

Widget bar(double pct) => ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: LinearProgressIndicator(
          value: (pct / 100).clamp(0, 1).toDouble(),
          minHeight: 8,
          backgroundColor: const Color(0xFFF0F0EB),
          color: ink),
    );

Widget blackDropdown(String value, List<String> opts, ValueChanged<String> on) =>
    Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration:
          BoxDecoration(color: ink, borderRadius: BorderRadius.circular(999)),
      child: DropdownButton<String>(
        value: opts.contains(value) ? value : opts.first,
        dropdownColor: ink,
        underline: const SizedBox(),
        iconEnabledColor: Colors.white,
        style: const TextStyle(color: Colors.white, fontSize: 13),
        items: opts
            .map((o) => DropdownMenuItem(
                value: o,
                child: Text(o, style: const TextStyle(color: Colors.white))))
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
              padding: const EdgeInsets.only(bottom: 10),
              child: TextField(
                  controller: ctrls[f],
                  decoration: InputDecoration(labelText: f)))
      ])),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar')),
        FilledButton(
            style: FilledButton.styleFrom(backgroundColor: ink),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Guardar')),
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
                    child: const Text('Copiar')),
                FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: ink),
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cerrar')),
              ],
            ));

const views = [
  'Dashboard Ejecutivo',
  'Nova · Dashboard',
  'Nova · Insumos',
  'Recetas Maestras',
  'Subrecetas',
  'Catálogo de Insumos',
  'Inventarios & Almacén',
  'Compras & Proveedores',
  'Planificador Producción',
  'Eventos & Banquetes',
  'Herramientas',
  'Reportes & Métricas',
  'Configuración',
];
const viewIcons = [
  Icons.dashboard_outlined,
  Icons.auto_graph,
  Icons.inventory_2_outlined,
  Icons.menu_book_outlined,
  Icons.blender_outlined,
  Icons.list_alt_outlined,
  Icons.warehouse_outlined,
  Icons.shopping_cart_outlined,
  Icons.calendar_month_outlined,
  Icons.celebration_outlined,
  Icons.build_outlined,
  Icons.bar_chart_outlined,
  Icons.settings_outlined,
];

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int idx = 0;
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  // Destinos principales de la barra inferior nativa; el resto va en el drawer.
  static const _mainViews = [0, 3, 5, 9];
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
      4 => SubrecipesView(refresh: refresh),
      5 => CatalogView(refresh: refresh),
      6 => InventoryView(refresh: refresh),
      7 => PurchasesView(refresh: refresh),
      8 => PlannerView(refresh: refresh),
      9 => EventsView(refresh: refresh),
      10 => ToolsView(refresh: refresh),
      11 => ReportsView(refresh: refresh),
      _ => ConfigView(refresh: refresh),
    };
    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(views[idx],
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
          Text('${S(settings['sede'])} · ${S(settings['chef'])}',
              style: const TextStyle(fontSize: 11, color: muted)),
        ]),
        actions: [
          IconButton(
              tooltip: 'Salir',
              onPressed: () => Navigator.pushReplacement(
                  context, MaterialPageRoute(builder: (_) => const Login())),
              icon: const Icon(Icons.logout_outlined)),
        ],
      ),
      drawer: Drawer(
        backgroundColor: Colors.white,
        child: ListView(padding: EdgeInsets.zero, children: [
          DrawerHeader(
              decoration: const BoxDecoration(color: bg),
              child: Row(children: [
                ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.asset('assets/icon.png',
                        width: 72, height: 72, fit: BoxFit.contain)),
                const SizedBox(width: 12),
                const Expanded(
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
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
              leading: Icon(viewIcons[i],
                  color: idx == i ? Colors.white : ink),
              title: Text(views[i],
                  style: TextStyle(color: idx == i ? Colors.white : ink)),
              tileColor: idx == i ? ink : null,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999)),
              onTap: () {
                setState(() => idx = i);
                Navigator.pop(context);
              },
            ),
        ]),
      ),
      body: body,
      bottomNavigationBar: NavigationBar(
        selectedIndex:
            _mainViews.contains(idx) ? _mainViews.indexOf(idx) : 4,
        onDestinationSelected: (i) {
          if (i == 4) {
            _scaffoldKey.currentState?.openDrawer();
          } else {
            setState(() => idx = _mainViews[i]);
          }
        },
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard),
              label: 'Inicio'),
          NavigationDestination(
              icon: Icon(Icons.menu_book_outlined),
              selectedIcon: Icon(Icons.menu_book),
              label: 'Recetas'),
          NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined),
              selectedIcon: Icon(Icons.inventory_2),
              label: 'Insumos'),
          NavigationDestination(
              icon: Icon(Icons.celebration_outlined),
              selectedIcon: Icon(Icons.celebration),
              label: 'Eventos'),
          NavigationDestination(
              icon: Icon(Icons.more_horiz_outlined),
              selectedIcon: Icon(Icons.more_horiz),
              label: 'Más'),
        ],
      ),
    );
  }
}

Widget page(List<Widget> children) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 32), children: children);

class DashboardView extends StatelessWidget {
  final VoidCallback refresh;
  final ValueChanged<int> go;
  const DashboardView({super.key, required this.refresh, required this.go});
  @override
  Widget build(BuildContext context) {
    final kpis = L('kpis');
    final weekly = L('weeklyCosts');
    final maxV = weekly.fold<double>(1, (a, e) => N(M(e)['value']) > a ? N(M(e)['value']) : a);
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
                        style: const TextStyle(color: muted, fontSize: 12)),
                    const SizedBox(height: 6),
                    Text('${S(M(k)['primaryValue'])} ${S(M(k)['secondaryValue'])}',
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    bar(N(M(k)['progress'])),
                    const SizedBox(height: 6),
                    Text(S(M(k)['detailLeft']),
                        style: const TextStyle(fontSize: 11, color: muted)),
                    Text(S(M(k)['detailRight']),
                        style: const TextStyle(fontSize: 11, color: muted)),
                    const Text('Toca para editar',
                        style: TextStyle(fontSize: 10, color: muted)),
                  ])),
            ),
          ),
      ]),
      section('Curva de food cost semanal', 'Toca un día para editar su valor'),
      card(Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final w in weekly)
            Expanded(
              child: InkWell(
                onTap: () async {
                  final m = M(w);
                  final r = await formDialog(
                      context, 'Editar food cost', ['dayLabel', 'value'], m);
                  if (r != null) {
                    m['dayLabel'] = r['dayLabel'];
                    m['value'] = N(r['value']);
                    replaceById('weeklyCosts', m);
                    refresh();
                  }
                },
                child: Column(children: [
                  Text('${N(M(w)['value'])}%',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Container(
                      height: 90 * N(M(w)['value']) / maxV,
                      margin: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(
                          color: N(M(w)['isToday']) == 1 ? red : ink,
                          borderRadius: BorderRadius.circular(999))),
                  const SizedBox(height: 6),
                  Text(S(M(w)['dayLabel']),
                      style: const TextStyle(fontSize: 11, color: muted)),
                ]),
              ),
            ),
        ],
      )),
      section('Matriz P&L operativa'),
      for (final p in L('plRows'))
        card(Row(children: [
          Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(S(M(p)['module']),
                style: const TextStyle(fontWeight: FontWeight.w800)),
            Text(S(M(p)['detail']),
                style: const TextStyle(color: muted, fontSize: 12)),
            const SizedBox(height: 6),
            Wrap(spacing: 6, children: [
              badge(S(M(p)['volume'])),
              badge(S(M(p)['foodCost'])),
              badge(S(M(p)['status']), dark: true),
            ]),
          ])),
          Text(S(M(p)['amount']),
              style: const TextStyle(fontWeight: FontWeight.w800)),
        ])),
      section('Alertas ejecutivas'),
      for (final a in L('alerts'))
        card(ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.warning_amber_outlined, color: red),
          title: Text(S(M(a)['title']),
              style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text(S(M(a)['detail'])),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            badge(S(M(a)['badge']), dark: true),
            IconButton(
                icon: const Icon(Icons.close),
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
          icon: const Icon(Icons.add),
          label: const Text('Agregar alerta')),
      section('Estaciones KDS'),
      for (final s in L('stations'))
        card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
                child: Text(S(M(s)['name']),
                    style: const TextStyle(fontWeight: FontWeight.w800))),
            badge('${N(M(s)['progress']).round()}%', dark: true),
          ]),
          Text(S(M(s)['note']), style: const TextStyle(color: muted, fontSize: 12)),
          const SizedBox(height: 8),
          bar(N(M(s)['progress'])),
        ])),
      section('Fichas técnicas GO DELI',
          '${L('fichas').length} fichas · ${L('fichaComponents').length} componentes · ${L('fichaIngredients').length} ingredientes'),
      FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: ink),
          onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => FichasPage(refresh: refresh))),
          icon: const Icon(Icons.description_outlined),
          label: const Text('Ver las 20 fichas GO DELI')),
      const SizedBox(height: 10),
      Wrap(spacing: 8, children: [
        for (final (label, i) in [
          ('Recetas', 3), ('Insumos', 5), ('Eventos', 9), ('Herramientas', 10)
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
  const NovaDashboard({super.key, required this.refresh});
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
          Text(l, style: const TextStyle(color: muted, fontSize: 12)),
          Text(v, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        ])));
    Widget chart(String title, List<MapEntry<String, num>> rows) => card(
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          for (final r in rows.take(6)) ...[
            Row(children: [
              Expanded(child: Text(r.key, overflow: TextOverflow.ellipsis)),
              badge('${r.value}'),
            ]),
            const SizedBox(height: 4),
            bar(rows.isEmpty ? 0 : r.value / rows.first.value * 100),
            const SizedBox(height: 8),
          ],
        ]));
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
        card(const Text('Sin favoritas todavía.', style: TextStyle(color: muted))),
      for (final r in L('recipes').where((e) => favs.contains('${M(e)['id']}')))
        card(ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.star, color: ink),
            title: Text(S(M(r)['name'])),
            subtitle: Text('${S(M(r)['code'])} · 1 persona'),
            trailing: Text(money(M(r)['cost'])))),
      section('Pedido automático',
          'Insumos bajo stock mínimo: ${insumos.where((e) => N(M(e)['minStock']) > 0 && N(M(e)['stock']) < N(M(e)['minStock'])).length}'),
      FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: ink),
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
          icon: const Icon(Icons.shopping_cart_outlined),
          label: const Text('Generar pedido automático')),
    ]);
  }
}

const insumoFields = [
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
          activeColor: ink,
          checkColor: Colors.white,
          onChanged: (v) => onSelect(v ?? false)),
    Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(S(m['name']), style: const TextStyle(fontWeight: FontWeight.w700)),
      Text(
          '${S(m['brand'])} · ${S(m['category'])} · ${S(m['supplier'])} · ${S(m['warehouse'])}',
          style: const TextStyle(color: muted, fontSize: 12)),
      const SizedBox(height: 6),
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
          style: FilledButton.styleFrom(backgroundColor: ink),
          onPressed: () => editInsumo(ctx, m, refresh),
          child: const Text('Modificar'))
    else ...[
      IconButton(
          icon: const Icon(Icons.edit_outlined),
          onPressed: () => editInsumo(ctx, m, refresh)),
      IconButton(
          icon: const Icon(Icons.delete_outline),
          onPressed: () {
            L('insumos').removeWhere((x) => M(x)['id'] == m['id']);
            refresh();
          }),
    ],
  ]));
}

class NovaInsumos extends StatefulWidget {
  final VoidCallback refresh;
  const NovaInsumos({super.key, required this.refresh});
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
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
        itemCount: rows.length + 1,
        itemBuilder: (_, i) {
          if (i == 0) {
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              section('Nova · Insumos',
                  '${L('insumos').length} insumos · importación, buscador y Modificar'),
              Wrap(spacing: 8, children: [
                FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: ink),
                    onPressed: () => importCsv(context, widget.refresh),
                    icon: const Icon(Icons.upload_file_outlined),
                    label: const Text('Importar Excel/CSV')),
                OutlinedButton.icon(
                    onPressed: () => editInsumo(context, null, widget.refresh),
                    icon: const Icon(Icons.add),
                    label: const Text('Nuevo insumo')),
              ]),
              const SizedBox(height: 12),
              searchBox('Buscar insumo o proveedor…',
                  (v) => setState(() => q = v)),
              Text('${rows.length} resultados',
                  style: const TextStyle(color: muted, fontSize: 12)),
              const SizedBox(height: 8),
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
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
                color: ink, borderRadius: BorderRadius.circular(999)),
            child: Row(children: [
              Text('${sel.length} seleccionados',
                  style: const TextStyle(color: Colors.white)),
              const Spacer(),
              TextButton(
                  onPressed: () {
                    L('insumos')
                        .removeWhere((e) => sel.contains('${M(e)['id']}'));
                    sel.clear();
                    widget.refresh();
                  },
                  child: const Text('Eliminar',
                      style: TextStyle(color: Colors.white))),
              TextButton(
                  onPressed: () => setState(sel.clear),
                  child: const Text('Limpiar',
                      style: TextStyle(color: Colors.white))),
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
            title: const Text('Importar insumos Excel/CSV'),
            content: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text(
                  'Pega renglones: Nombre,Unidad,Costo,Proveedor. Se agregan solo los que no existen, sin duplicar ni borrar.',
                  style: TextStyle(fontSize: 12, color: muted)),
              const SizedBox(height: 10),
              TextField(
                  controller: c,
                  maxLines: 8,
                  decoration: const InputDecoration(
                      hintText: 'Aguacate hass,kg,85,Proveedor')),
            ]),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Cancelar')),
              FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: ink),
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Importar')),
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
  const CatalogView({super.key, required this.refresh});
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
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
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
                icon: const Icon(Icons.add),
                label: const Text('Nuevo insumo')),
            const SizedBox(height: 10),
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

Widget photoSection(BuildContext ctx, String key, VoidCallback refresh) {
  final photos = M(D['_photos'] ?? {});
  final count = N(photos[key]).round();
  void add(String src) {
    photos[key] = count + 1;
    D['_photos'] = photos;
    refresh();
    snack(ctx, 'Foto registrada desde $src. Primera foto = portada.');
  }

  return card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Text('Fotos del platillo',
        style: TextStyle(fontWeight: FontWeight.w800)),
    Text(count == 0 ? 'Sin fotos todavía.' : '$count foto(s) · la primera es portada',
        style: const TextStyle(color: muted, fontSize: 12)),
    const SizedBox(height: 10),
    Wrap(spacing: 8, children: [
      FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: ink),
          onPressed: () => add('galería'),
          icon: const Icon(Icons.photo_library_outlined),
          label: const Text('Subir imagen desde galería')),
      OutlinedButton.icon(
          onPressed: () => add('cámara'),
          icon: const Icon(Icons.camera_alt_outlined),
          label: const Text('Tomar foto')),
      if (count > 0)
        OutlinedButton.icon(
            onPressed: () {
              photos[key] = count - 1;
              D['_photos'] = photos;
              refresh();
            },
            icon: const Icon(Icons.delete_outline),
            label: const Text('Eliminar foto')),
    ]),
  ]));
}

class RecipesView extends StatefulWidget {
  final VoidCallback refresh;
  const RecipesView({super.key, required this.refresh});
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
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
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
                  style: FilledButton.styleFrom(backgroundColor: ink),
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
                  icon: const Icon(Icons.add),
                  label: const Text('Nueva receta')),
              OutlinedButton.icon(
                  onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => FichasPage(refresh: widget.refresh))),
                  icon: const Icon(Icons.description_outlined),
                  label: Text('Fichas GO DELI (${L('fichas').length})')),
            ]),
            const SizedBox(height: 10),
          ]);
        }
        final m = M(rows[i - 1]);
        return card(ListTile(
          contentPadding: EdgeInsets.zero,
          leading: IconButton(
              icon: Icon(
                  favs.contains('${m['id']}') ? Icons.star : Icons.star_border),
              onPressed: () => toggleFav(m['id'], widget.refresh)),
          title: Text(S(m['name']),
              style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(
              '${S(m['code'])} · 1 persona · ${S(m['description'])}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis),
          trailing: Text(money(m['cost']),
              style: const TextStyle(fontWeight: FontWeight.w800)),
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
  const RecipeDetail({super.key, required this.recipe, required this.refresh});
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
          card(const Text(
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
            icon: const Icon(Icons.add),
            label: const Text('Agregar ingrediente al escandallo')),
        const SizedBox(height: 12),
        card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Costo directo recalculado: ${money(total)}',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 8),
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
              style: FilledButton.styleFrom(backgroundColor: ink),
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
              icon: const Icon(Icons.shopping_cart_outlined),
              label: const Text('Usar receta · a compras')),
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
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Editar')),
          OutlinedButton.icon(
              onPressed: () {
                L('recipes').removeWhere((e) => M(e)['id'] == r['id']);
                widget.refresh();
                Navigator.pop(context);
              },
              icon: const Icon(Icons.delete_outline),
              label: const Text('Eliminar')),
        ]),
      ]),
    );
  }
}

class FichasPage extends StatelessWidget {
  final VoidCallback refresh;
  const FichasPage({super.key, required this.refresh});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            backgroundColor: bg,
            elevation: 0,
            title: const Text('Fichas técnicas GO DELI')),
        body: page([
          section('Fichas GO DELI',
              '${L('fichas').length} fichas · ${L('fichaComponents').length} componentes · ${L('fichaIngredients').length} ingredientes'),
          for (final f in L('fichas'))
            card(ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(S(M(f)['name']),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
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
  const FichaDetail({super.key, required this.ficha, required this.refresh});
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
          backgroundColor: bg, elevation: 0, title: const Text('Ficha técnica')),
      body: page([
        section(S(f['name']),
            '${S(f['category'])} · ${S(f['protein'])} · ${S(f['season'])}'),
        card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Formato: ${S(f['format'])}'),
          Text('Almacenamiento: ${S(f['storage'])}'),
          Text('Temperatura seguridad: ${S(f['safetyTemp'])}'),
          Text('Tiempo producción: ${S(f['prodTime'])}'),
          const SizedBox(height: 8),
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
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Capturar MO / overhead / fijos / vida útil / PVP')),
      ]),
    );
  }
}

class SubrecipesView extends StatefulWidget {
  final VoidCallback refresh;
  const SubrecipesView({super.key, required this.refresh});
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
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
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
                icon: const Icon(Icons.add),
                label: const Text('Nueva subreceta')),
            const SizedBox(height: 10),
          ]);
        }
        final m = M(rows[i - 1]);
        return card(ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(S(m['name']),
              style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(
              '${S(m['code'])} · ${S(m['yieldLabel'])} · merma ${N(m['wastePct'])}% · ${S(m['notes'])}'),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(N(m['costPerUnit']) == 0
                ? '\$0 pendiente'
                : '${money(m['costPerUnit'])}/${S(m['unit'])}'),
            IconButton(
                icon: const Icon(Icons.edit_outlined),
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
                icon: const Icon(Icons.delete_outline),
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
  const InventoryView({super.key, required this.refresh});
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
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      itemCount: rows.length + 1,
      itemBuilder: (_, i) {
        if (i == 0) {
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            section('Inventarios & Almacén',
                'Valorización ${money(valor)} · $low en stock bajo'),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final e in warehouses.entries) badge('${e.key}: ${e.value}')
            ]),
            const SizedBox(height: 12),
            searchBox('Buscar en inventario…', (v) => setState(() => q = v)),
          ]);
        }
        final m = M(rows[i - 1]);
        return card(Row(children: [
          Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(S(m['name']), style: const TextStyle(fontWeight: FontWeight.w700)),
            Text('${S(m['warehouse'])} · mín ${N(m['minStock']).round()} ${S(m['unit'])}',
                style: const TextStyle(color: muted, fontSize: 12)),
          ])),
          IconButton(
              icon: const Icon(Icons.remove_circle_outline),
              onPressed: () {
                m['stock'] = (N(m['stock']) - 1).clamp(0, 1e9);
                replaceById('insumos', m);
                widget.refresh();
              }),
          badge('${N(m['stock']).round()} ${S(m['unit'])}', dark: true),
          IconButton(
              icon: const Icon(Icons.add_circle_outline),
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
  const PurchasesView({super.key, required this.refresh});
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
                    style: const TextStyle(fontWeight: FontWeight.w800))),
            Text(money(M(po)['amount']),
                style: const TextStyle(fontWeight: FontWeight.w800)),
          ]),
          Text(S(M(po)['dateStr']), style: const TextStyle(color: muted, fontSize: 12)),
          const SizedBox(height: 8),
          Row(children: [
            blackDropdown(
                S(M(po)['status']),
                ['Pendiente', 'En tránsito', 'Recibida', 'Cancelada'], (v) {
              final m = M(po);
              m['status'] = v;
              replaceById('purchaseOrders', m);
              refresh();
            }),
            const Spacer(),
            IconButton(
                icon: const Icon(Icons.edit_outlined),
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
                icon: const Icon(Icons.delete_outline),
                onPressed: () {
                  L('purchaseOrders')
                      .removeWhere((e) => M(e)['id'] == M(po)['id']);
                  refresh();
                }),
          ]),
        ])),
      FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: ink),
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
          icon: const Icon(Icons.add),
          label: const Text('Nueva orden de compra')),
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
  const PlannerView({super.key, required this.refresh});
  @override
  Widget build(BuildContext context) {
    final planner = M(D['_planner'] ?? {});
    const days = ['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo'];
    final recipeNames = L('recipes').map((e) => S(M(e)['name'])).toList();
    return page([
      section('Planificador Producción', 'Estaciones KDS, semana y lotes GO DELI'),
      section('Estaciones KDS'),
      for (final s in L('stations'))
        card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
                child: Text(S(M(s)['name']),
                    style: const TextStyle(fontWeight: FontWeight.w800))),
            badge('${N(M(s)['progress']).round()}%', dark: true),
          ]),
          Text(S(M(s)['note']), style: const TextStyle(color: muted, fontSize: 12)),
          Slider(
            value: N(M(s)['progress']).clamp(0, 100).toDouble(),
            min: 0,
            max: 100,
            activeColor: ink,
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
          icon: const Icon(Icons.add),
          label: const Text('Nueva estación')),
      section('Planificador semanal'),
      for (final d in days)
        card(Row(children: [
          SizedBox(
              width: 90,
              child: Text(d, style: const TextStyle(fontWeight: FontWeight.w800))),
          Expanded(
              child: Text(S(planner[d]).isEmpty ? 'Sin asignar' : S(planner[d]),
                  overflow: TextOverflow.ellipsis)),
          IconButton(
              icon: const Icon(Icons.edit_outlined),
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
            style: const TextStyle(color: muted, fontSize: 12)),
      section('Producción GO DELI',
          '${L('fichas').length} fichas listas para lote'),
      FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: ink),
          onPressed: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => FichasPage(refresh: refresh))),
          icon: const Icon(Icons.factory_outlined),
          label: const Text('Abrir fichas de producción')),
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
  const EventsView({super.key, required this.refresh});
  @override
  Widget build(BuildContext context) => page([
        section('Eventos & Banquetes', '${L('events').length} eventos'),
        for (final e in L('events'))
          card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                  child: Text(S(M(e)['name']),
                      style: const TextStyle(fontWeight: FontWeight.w800))),
              Text(money(M(e)['amount']),
                  style: const TextStyle(fontWeight: FontWeight.w800)),
            ]),
            Text(
                '${S(M(e)['dateStr'])} · ${N(M(e)['pax']).round()} pax · ${S(M(e)['venue'])} · food cost ${N(M(e)['foodCostPct'])}%',
                style: const TextStyle(color: muted, fontSize: 12)),
            const SizedBox(height: 8),
            bar(N(M(e)['collectedPct'])),
            Text('Cobrado ${N(M(e)['collectedPct']).round()}%',
                style: const TextStyle(fontSize: 11, color: muted)),
            const SizedBox(height: 8),
            Row(children: [
              blackDropdown(S(M(e)['status']),
                  ['Cotización', 'Programado', 'En servicio hoy', 'Confirmado', 'Cerrado'],
                  (v) {
                final m = M(e);
                m['status'] = v;
                replaceById('events', m);
                refresh();
              }),
              const Spacer(),
              IconButton(
                  icon: const Icon(Icons.edit_outlined),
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
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () {
                    L('events').removeWhere((x) => M(x)['id'] == M(e)['id']);
                    refresh();
                  }),
            ]),
          ])),
        FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: ink),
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
            icon: const Icon(Icons.add),
            label: const Text('Nuevo evento')),
      ]);
}

class ToolsView extends StatefulWidget {
  final VoidCallback refresh;
  const ToolsView({super.key, required this.refresh});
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
        card(const Text(
            'Vacía. Usa “Usar receta · a compras” en una receta o agrega manual.',
            style: TextStyle(color: muted))),
      for (var i = 0; i < shopping.length; i++)
        card(CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          activeColor: ink,
          checkColor: Colors.white,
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
            icon: const Icon(Icons.add),
            label: const Text('Agregar manual')),
        OutlinedButton.icon(
            onPressed: () {
              shopping.clear();
              widget.refresh();
              setState(() {});
            },
            icon: const Icon(Icons.delete_outline),
            label: const Text('Vaciar lista')),
        OutlinedButton.icon(
            onPressed: () => textDialog(
                context,
                'Lista de compras',
                shopping
                    .map((e) => '${M(e)['done'] == true ? '✓' : '□'} ${S(M(e)['name'])} — ${S(M(e)['qty'])}')
                    .join('\n')),
            icon: const Icon(Icons.ios_share_outlined),
            label: const Text('Exportar texto')),
      ]),
      section('Calculadora de costos por receta'),
      card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        DropdownButtonFormField<String>(
          value: recipe.isEmpty ? null : recipe,
          hint: const Text('Elige receta'),
          items: recipes
              .map((e) => DropdownMenuItem(
                  value: S(M(e)['name']), child: Text(S(M(e)['name']))))
              .toList(),
          onChanged: (v) => setState(() => recipe = v ?? ''),
        ),
        const SizedBox(height: 12),
        Text('Personas: ${personas.round()}'),
        Slider(
            value: personas,
            min: 1,
            max: 500,
            divisions: 499,
            activeColor: ink,
            onChanged: (v) => setState(() => personas = v)),
        Text('Costo directo escalado: ${money(cost)}',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        const Text('Base 1 persona. Mano de obra/overhead/PVP pendientes \$0.',
            style: TextStyle(color: muted, fontSize: 12)),
      ])),
      section('Planificador semanal'),
      for (final d in ['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo'])
        card(ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(d, style: const TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text(S(planner[d]).isEmpty ? 'Sin asignar' : S(planner[d])))),
      section('Respaldo e importación'),
      Wrap(spacing: 8, runSpacing: 8, children: [
        FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: ink),
            onPressed: () => textDialog(context, 'Respaldo Mise en Place (JSON)',
                const JsonEncoder.withIndent('  ').convert(D)),
            icon: const Icon(Icons.backup_outlined),
            label: const Text('Exportar respaldo')),
        OutlinedButton.icon(
            onPressed: () async {
              final c = TextEditingController();
              final ok = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                        title: const Text('Importar respaldo JSON'),
                        content: TextField(
                            controller: c,
                            maxLines: 8,
                            decoration:
                                const InputDecoration(hintText: 'Pega el JSON')),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: const Text('Cancelar')),
                          FilledButton(
                              style: FilledButton.styleFrom(backgroundColor: ink),
                              onPressed: () => Navigator.pop(context, true),
                              child: const Text('Restaurar')),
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
            icon: const Icon(Icons.restore_outlined),
            label: const Text('Importar respaldo')),
        OutlinedButton.icon(
            onPressed: () => importCsv(context, widget.refresh),
            icon: const Icon(Icons.upload_file_outlined),
            label: const Text('Importar insumos CSV')),
      ]),
    ]);
  }
}

class ReportsView extends StatelessWidget {
  final VoidCallback refresh;
  const ReportsView({super.key, required this.refresh});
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
    b.writeln('\nFood cost semanal:');
    for (final w in L('weeklyCosts')) {
      b.writeln('- ${S(M(w)['dayLabel'])}: ${N(M(w)['value'])}%');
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
      card(SelectableText(report())),
      FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: ink),
          onPressed: () => textDialog(context, 'Reporte exportable', report()),
          icon: const Icon(Icons.ios_share_outlined),
          label: const Text('Exportar reporte en texto')),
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
  const ConfigView({super.key, required this.refresh});
  @override
  Widget build(BuildContext context) {
    final s = M(D['settings'] ?? {});
    return page([
      section('Configuración', 'Sede, chef, importaciones y datos'),
      card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ListTile(
            contentPadding: EdgeInsets.zero,
            leading: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset('assets/icon.png',
                    width: 64, height: 64, fit: BoxFit.contain)),
            title: const Text('gastro · Recipes cuisine book',
                style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text('${S(s['sede'])} · ${S(s['chef'])} · ${S(s['chef_role'])}')),
        Text('Cuenta regresiva: ${S(s['countdown_label'])} ${S(s['countdown'])}'),
        Text('Último corte: ${S(s['last_cut'])}'),
        Text('Meta teórica food cost: ${S(s['meta_teorica'])}%'),
        const Text('Acceso: solo contraseña 1991.'),
      ])),
      FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: ink),
          onPressed: () async {
            final r = await formDialog(context, 'Editar configuración',
                ['sede', 'chef', 'chef_role', 'countdown', 'countdown_label', 'meta_teorica', 'timeframe'], s);
            if (r != null) {
              s.addAll(r);
              D['settings'] = s;
              refresh();
            }
          },
          icon: const Icon(Icons.edit_outlined),
          label: const Text('Editar sede / chef')),
      section('Importaciones'),
      Wrap(spacing: 8, runSpacing: 8, children: [
        OutlinedButton.icon(
            onPressed: () => importCsv(context, refresh),
            icon: const Icon(Icons.upload_file_outlined),
            label: const Text('Importar insumos Excel/CSV')),
        OutlinedButton.icon(
            onPressed: () => snack(context,
                'Fichas GO DELI ya cargadas: ${L('fichas').length} fichas, ${L('fichaComponents').length} componentes, ${L('fichaIngredients').length} ingredientes'),
            icon: const Icon(Icons.description_outlined),
            label: const Text('Fichas GO DELI cargadas')),
        OutlinedButton.icon(
            onPressed: () => snack(context,
                'Insumos Grupo Paola cargados: ${L('insumos').length}'),
            icon: const Icon(Icons.inventory_2_outlined),
            label: const Text('Insumos Grupo Paola cargados')),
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
                      title: const Text('Restablecer datos'),
                      content: const Text(
                          'Se borran los cambios locales y vuelve la data original de la app.'),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text('Cancelar')),
                        FilledButton(
                            style: FilledButton.styleFrom(backgroundColor: ink),
                            onPressed: () => Navigator.pop(context, true),
                            child: const Text('Restablecer')),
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
          icon: const Icon(Icons.restart_alt_outlined),
          label: const Text('Restablecer datos originales')),
    ]);
  }
}
