import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

// Mise en Place Dashboard (el primero) - clon Flutter Android.
// Datos reales exportados del espacio, cargados desde assets/data.json.
// Login solo con contraseña 1991, visible y tocable en la primera pantalla.
// Sin valores inventados: lo que viene en $0 se muestra como $0 pendiente.

const Color kBg = Color(0xFFF4F2EE); // gris muy claro cálido
const Color kCard = Color(0xFFFFFFFF);
const Color kBorder = Color(0xFFE3DED4);
const Color kText = Color(0xFF1C1A17);
const Color kMuted = Color(0xFF6E675C);
const Color kBlack = Color(0xFF141210);
const Color kAccent = Color(0xFF8A6D3B);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MiseEnPlaceApp());
}

class MiseEnPlaceApp extends StatelessWidget {
  const MiseEnPlaceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mise en Place',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: kBg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: kBlack,
          surface: kCard,
        ),
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(
          backgroundColor: kBg,
          foregroundColor: kText,
          elevation: 0,
          centerTitle: false,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: kCard,
          hintStyle: const TextStyle(color: kMuted),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(999),
            borderSide: const BorderSide(color: kBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(999),
            borderSide: const BorderSide(color: kBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(999),
            borderSide: const BorderSide(color: kBlack, width: 1.4),
          ),
        ),
      ),
      home: const RootPage(),
    );
  }
}

// ---------- helpers de datos ----------
typedef Json = Map<String, dynamic>;

String s(Json m, String k) => (m[k] ?? '').toString().trim();

double n(Json m, String k) {
  final v = m[k];
  if (v is num) return v.toDouble();
  return double.tryParse((v ?? '').toString()) ?? 0;
}

bool b(Json m, String k) => m[k] == true || m[k] == 1 || m[k] == '1';

String money(num v) {
  if (v == 0) return '\$0';
  final neg = v < 0;
  final parts = v.abs().toStringAsFixed(2).split('.');
  final digits = parts[0];
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buf.write(',');
    buf.write(digits[i]);
  }
  final cents = parts[1] == '00' ? '' : '.${parts[1]}';
  return '${neg ? '-' : ''}\$$buf$cents';
}

String numFmt(num v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(2);

class AppData {
  AppData(this.raw);
  final Json raw;

  List<Json> list(String key) {
    final v = raw[key];
    if (v is! List) return const [];
    return v
        .whereType<Map>()
        .map((e) => e.map((k, val) => MapEntry(k.toString(), val)))
        .toList();
  }

  Json get settings {
    final v = raw['settings'];
    if (v is Map) return v.map((k, val) => MapEntry(k.toString(), val));
    return const {};
  }

  List<Json> get kpis => list('kpis');
  List<Json> get recipes => list('recipes');
  List<Json> get subrecipes => list('subrecipes');
  List<Json> get insumos => list('insumos');
  List<Json> get events => list('events');
  List<Json> get purchaseOrders => list('purchaseOrders');
  List<Json> get plRows => list('plRows');
  List<Json> get alerts => list('alerts');
  List<Json> get weeklyCosts => list('weeklyCosts');
  List<Json> get stations => list('stations');
  List<Json> get supplierPrices => list('supplierPrices');

  static Future<AppData> load() async {
    final text = await rootBundle.loadString('assets/data.json');
    final decoded = jsonDecode(text);
    if (decoded is Map && decoded['data'] is Map) {
      return AppData(
          (decoded['data'] as Map).map((k, v) => MapEntry(k.toString(), v)));
    }
    return AppData(
        (decoded as Map).map((k, v) => MapEntry(k.toString(), v)));
  }
}

// ---------- raíz: carga + login ----------
class RootPage extends StatefulWidget {
  const RootPage({super.key});

  @override
  State<RootPage> createState() => _RootPageState();
}

class _RootPageState extends State<RootPage> {
  late final Future<AppData> _future = AppData.load();
  bool _inside = false;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AppData>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator(color: kBlack)),
          );
        }
        if (snap.hasError || !snap.hasData) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'No se pudieron cargar los datos.\n${snap.error ?? ''}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: kMuted),
                ),
              ),
            ),
          );
        }
        final data = snap.data!;
        if (!_inside) {
          return LoginPage(onEnter: () => setState(() => _inside = true));
        }
        return HomePage(
          data: data,
          onLogout: () => setState(() => _inside = false),
        );
      },
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.onEnter});
  final VoidCallback onEnter;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _controller = TextEditingController();
  String? _error;

  void _try() {
    if (_controller.text.trim() == '1991') {
      widget.onEnter();
    } else {
      setState(() => _error = 'Contraseña incorrecta');
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(28),
                      child: Image.asset(
                        'assets/icon.png',
                        width: 112,
                        height: 112,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Mise en Place',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.8,
                      color: kText,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Dashboard culinario',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: kMuted, fontSize: 15),
                  ),
                  const SizedBox(height: 32),
                  TextField(
                    controller: _controller,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _try(),
                    decoration: const InputDecoration(
                      hintText: 'Contraseña',
                      prefixIcon: Icon(Icons.lock_outline, color: kMuted),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Text(_error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.red)),
                  ],
                  const SizedBox(height: 16),
                  // Contraseña visible y tocable, como pidió Cristhian.
                  InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () {
                      _controller.text = '1991';
                      setState(() => _error = null);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 12),
                      decoration: BoxDecoration(
                        color: kCard,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: kBorder),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.touch_app_outlined,
                              size: 18, color: kMuted),
                          SizedBox(width: 8),
                          Text(
                            'Contraseña: 1991  ·  toca para usarla',
                            style: TextStyle(
                                color: kText, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _try,
                    style: FilledButton.styleFrom(
                      backgroundColor: kBlack,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    child: const Text('Entrar',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------- home con menú pill ----------
class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.data, required this.onLogout});
  final AppData data;
  final VoidCallback onLogout;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _index = 0;

  static const _modules = <(String, IconData)>[
    ('Dashboard', Icons.dashboard_outlined),
    ('Recetas Maestras', Icons.menu_book_outlined),
    ('Subrecetas', Icons.layers_outlined),
    ('Insumos', Icons.inventory_2_outlined),
    ('Eventos & Banquetes', Icons.celebration_outlined),
    ('Órdenes de Compra', Icons.shopping_cart_outlined),
    ('P&L', Icons.bar_chart_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final pages = <Widget>[
      DashboardPage(data: data),
      RecipesPage(data: data),
      SubrecipesPage(data: data),
      InsumosPage(data: data),
      EventsPage(data: data),
      PurchaseOrdersPage(data: data),
      PlPage(data: data),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Mise en Place',
                style: TextStyle(
                    fontWeight: FontWeight.w800, letterSpacing: -0.5)),
            Text(
              s(data.settings, 'sede').isEmpty
                  ? 'Dashboard culinario'
                  : s(data.settings, 'sede'),
              style: const TextStyle(fontSize: 12, color: kMuted),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Salir',
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              itemCount: _modules.length,
              itemBuilder: (context, i) {
                final selected = i == _index;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    selected: selected,
                    showCheckmark: true,
                    checkmarkColor: Colors.white,
                    avatar: Icon(
                      _modules[i].$2,
                      size: 18,
                      color: selected ? Colors.white : kText,
                    ),
                    label: Text(_modules[i].$1),
                    labelStyle: TextStyle(
                      color: selected ? Colors.white : kText,
                      fontWeight: FontWeight.w600,
                    ),
                    selectedColor: kBlack,
                    backgroundColor: kCard,
                    side: const BorderSide(color: kBorder),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                    onSelected: (_) => setState(() => _index = i),
                  ),
                );
              },
            ),
          ),
          Expanded(child: pages[_index]),
        ],
      ),
    );
  }
}

// ---------- piezas UI ----------
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.onTap, this.padding});
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    final inner = Container(
      padding: padding ?? const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: kBorder),
        boxShadow: const [
          BoxShadow(
              color: Color(0x0D000000), blurRadius: 14, offset: Offset(0, 4)),
        ],
      ),
      child: child,
    );
    if (onTap == null) return inner;
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: inner,
    );
  }
}

class PillBadge extends StatelessWidget {
  const PillBadge(this.text, {super.key, this.dark = false});
  final String text;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: dark ? kBlack : kBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: dark ? kBlack : kBorder),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: dark ? Colors.white : kMuted,
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
                color: kText,
              ),
            ),
          ),
          if (trailing != null) PillBadge(trailing!),
        ],
      ),
    );
  }
}

class SearchBox extends StatelessWidget {
  const SearchBox({super.key, required this.hint, required this.onChanged});
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(Icons.search, color: kMuted),
      ),
    );
  }
}

void showDetail(BuildContext context, String title, List<(String, String)> rows,
    {String? description}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: kCard,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: kBorder,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(title,
                style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    color: kText)),
            if (description != null && description.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(description,
                  style: const TextStyle(color: kMuted, height: 1.4)),
            ],
            const SizedBox(height: 16),
            for (final row in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                        child: Text(row.$1,
                            style: const TextStyle(color: kMuted))),
                    const SizedBox(width: 16),
                    Flexible(
                      child: Text(
                        row.$2.isEmpty ? '—' : row.$2,
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, color: kText),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

String pendingMoney(num v, [String suffix = '']) =>
    v == 0 ? '\$0 pendiente' : '${money(v)}$suffix';

// ---------- Dashboard ----------
class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key, required this.data});
  final AppData data;

  @override
  Widget build(BuildContext context) {
    final settings = data.settings;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s(settings, 'chef').isEmpty
                    ? 'Mise en Place'
                    : s(settings, 'chef'),
                style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5),
              ),
              const SizedBox(height: 4),
              Text(
                [
                  s(settings, 'chef_role'),
                  s(settings, 'sede'),
                  s(settings, 'timeframe'),
                ].where((e) => e.isNotEmpty).join(' · '),
                style: const TextStyle(color: kMuted),
              ),
              if (s(settings, 'guests_detail').isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(s(settings, 'guests_detail'),
                    style: const TextStyle(height: 1.4)),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (s(settings, 'countdown').isNotEmpty)
                    PillBadge(
                        '${s(settings, 'countdown_label')}: ${s(settings, 'countdown')}',
                        dark: true),
                  if (s(settings, 'last_cut').isNotEmpty)
                    PillBadge('Último corte: ${s(settings, 'last_cut')}'),
                  PillBadge('${data.recipes.length} recetas'),
                  PillBadge('${data.subrecipes.length} subrecetas'),
                  PillBadge('${data.insumos.length} insumos'),
                ],
              ),
            ],
          ),
        ),
        const SectionTitle('Indicadores'),
        LayoutBuilder(
          builder: (context, c) {
            final cols = c.maxWidth >= 900
                ? 3
                : c.maxWidth >= 560
                    ? 2
                    : 1;
            final w = (c.maxWidth - (cols - 1) * 12) / cols;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final kpi in data.kpis)
                  SizedBox(width: w, child: _KpiCard(kpi: kpi)),
              ],
            );
          },
        ),
        const SectionTitle('Food cost semanal'),
        AppCard(child: _WeeklyChart(rows: data.weeklyCosts)),
        if (data.alerts.isNotEmpty) ...[
          const SectionTitle('Alertas'),
          for (final alert in data.alerts) ...[
            AppCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    s(alert, 'severity') == 'success'
                        ? Icons.check_circle_outline
                        : s(alert, 'severity') == 'warning'
                            ? Icons.warning_amber_outlined
                            : Icons.info_outline,
                    color: kAccent,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(s(alert, 'title'),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800)),
                            ),
                            PillBadge(s(alert, 'badge')),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(s(alert, 'detail'),
                            style: const TextStyle(
                                color: kMuted, height: 1.4)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
        ],
        if (data.stations.isNotEmpty) ...[
          const SectionTitle('Estaciones'),
          for (final st in data.stations) ...[
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                          child: Text(s(st, 'name'),
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800))),
                      PillBadge('${numFmt(n(st, 'progress'))}%'),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(s(st, 'note'),
                      style: const TextStyle(color: kMuted)),
                  const SizedBox(height: 10),
                  _Progress(value: n(st, 'progress')),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
        ],
        if (data.supplierPrices.isNotEmpty) ...[
          const SectionTitle('Precios de proveedor'),
          for (final sp in data.supplierPrices) ...[
            AppCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s(sp, 'ingredient'),
                            style:
                                const TextStyle(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 3),
                        Text(
                          [s(sp, 'supplier'), s(sp, 'note')]
                              .where((e) => e.isNotEmpty)
                              .join(' · '),
                          style: const TextStyle(color: kMuted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        pendingMoney(n(sp, 'price'),
                            s(sp, 'unit').isEmpty ? '' : '/${s(sp, 'unit')}'),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      Text(
                        '${n(sp, 'variation') > 0 ? '+' : ''}${numFmt(n(sp, 'variation'))}%',
                        style: const TextStyle(color: kMuted, fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ],
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.value});
  final double value; // 0-100

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: LinearProgressIndicator(
        value: (value / 100).clamp(0, 1),
        minHeight: 8,
        backgroundColor: kBg,
        valueColor: const AlwaysStoppedAnimation(kBlack),
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({required this.kpi});
  final Json kpi;

  @override
  Widget build(BuildContext context) {
    final progress = n(kpi, 'progress');
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s(kpi, 'label'),
              style: const TextStyle(color: kMuted, fontSize: 13)),
          const SizedBox(height: 8),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 6,
            children: [
              Text(
                s(kpi, 'primaryValue'),
                style: const TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.7,
                ),
              ),
              if (s(kpi, 'secondaryValue').isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(s(kpi, 'secondaryValue'),
                      style: const TextStyle(color: kMuted)),
                ),
            ],
          ),
          if (progress > 0) ...[
            const SizedBox(height: 12),
            _Progress(value: progress),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              PillBadge(s(kpi, 'detailLeft')),
              PillBadge(s(kpi, 'detailRight')),
            ],
          ),
        ],
      ),
    );
  }
}

class _WeeklyChart extends StatelessWidget {
  const _WeeklyChart({required this.rows});
  final List<Json> rows;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) {
      return const Text('Sin datos semanales.',
          style: TextStyle(color: kMuted));
    }
    final maxV =
        rows.map((r) => n(r, 'value')).fold<double>(0, (a, v) => v > a ? v : a);
    return SizedBox(
      height: 190,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final r in rows)
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    '${numFmt(n(r, 'value'))}%',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight:
                          b(r, 'isToday') ? FontWeight.w800 : FontWeight.w500,
                      color: b(r, 'isToday') ? kText : kMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: 30,
                    height: maxV == 0 ? 4 : 110 * (n(r, 'value') / maxV),
                    decoration: BoxDecoration(
                      color: b(r, 'isToday')
                          ? kBlack
                          : b(r, 'isEstimate')
                              ? kBorder
                              : const Color(0xFFC9BFA9),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    s(r, 'dayLabel'),
                    style: TextStyle(
                      fontWeight:
                          b(r, 'isToday') ? FontWeight.w800 : FontWeight.w500,
                      color: b(r, 'isToday') ? kText : kMuted,
                    ),
                  ),
                  if (b(r, 'isEstimate'))
                    const Text('est.',
                        style: TextStyle(fontSize: 10, color: kMuted)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ---------- Recetas Maestras ----------
class RecipesPage extends StatefulWidget {
  const RecipesPage({super.key, required this.data});
  final AppData data;

  @override
  State<RecipesPage> createState() => _RecipesPageState();
}

class _RecipesPageState extends State<RecipesPage> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final q = _q.toLowerCase();
    final items = widget.data.recipes
        .where((r) =>
            q.isEmpty ||
            s(r, 'name').toLowerCase().contains(q) ||
            s(r, 'code').toLowerCase().contains(q) ||
            s(r, 'description').toLowerCase().contains(q))
        .toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SearchBox(
                hint: 'Buscar receta o código…',
                onChanged: (v) => setState(() => _q = v.trim()),
              ),
              const SizedBox(height: 10),
              PillBadge('${items.length} recetas maestras', dark: true),
            ],
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? const Center(
                  child: Text('Sin recetas para esa búsqueda.',
                      style: TextStyle(color: kMuted)))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
                  itemCount: items.length,
                  itemBuilder: (context, i) {
                    final r = items[i];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AppCard(
                        onTap: () => showDetail(
                          context,
                          s(r, 'name'),
                          [
                            ('Código', s(r, 'code')),
                            ('Porciones', numFmt(n(r, 'servings'))),
                            ('Costo directo', pendingMoney(n(r, 'cost'))),
                            (
                              'Precio salón',
                              pendingMoney(n(r, 'priceSalon'))
                            ),
                            (
                              'Precio banquete',
                              pendingMoney(n(r, 'priceBanquete'))
                            ),
                            (
                              'Food cost',
                              n(r, 'foodCostPct') == 0
                                  ? 'Pendiente'
                                  : '${numFmt(n(r, 'foodCostPct'))}%'
                            ),
                            (
                              'Margen',
                              n(r, 'margin') == 0
                                  ? 'Pendiente'
                                  : '${numFmt(n(r, 'margin'))}%'
                            ),
                          ],
                          description: s(r, 'description'),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      if (b(r, 'isStar')) ...[
                                        const Icon(Icons.star,
                                            size: 17, color: kAccent),
                                        const SizedBox(width: 5),
                                      ],
                                      Expanded(
                                        child: Text(
                                          s(r, 'name'),
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 16),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    s(r, 'description'),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        color: kMuted, height: 1.35),
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      PillBadge(s(r, 'code'), dark: true),
                                      PillBadge(
                                          '${numFmt(n(r, 'servings'))} porción'),
                                      if (n(r, 'foodCostPct') > 0)
                                        PillBadge(
                                            'FC ${numFmt(n(r, 'foodCostPct'))}%'),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(pendingMoney(n(r, 'cost')),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800)),
                                const Text('costo',
                                    style: TextStyle(
                                        color: kMuted, fontSize: 12)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

// ---------- Subrecetas ----------
class SubrecipesPage extends StatefulWidget {
  const SubrecipesPage({super.key, required this.data});
  final AppData data;

  @override
  State<SubrecipesPage> createState() => _SubrecipesPageState();
}

class _SubrecipesPageState extends State<SubrecipesPage> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final q = _q.toLowerCase();
    final items = widget.data.subrecipes
        .where((r) =>
            q.isEmpty ||
            s(r, 'name').toLowerCase().contains(q) ||
            s(r, 'code').toLowerCase().contains(q))
        .toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SearchBox(
                hint: 'Buscar subreceta o código…',
                onChanged: (v) => setState(() => _q = v.trim()),
              ),
              const SizedBox(height: 10),
              PillBadge('${items.length} subrecetas', dark: true),
            ],
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? const Center(
                  child: Text('Sin subrecetas para esa búsqueda.',
                      style: TextStyle(color: kMuted)))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
                  itemCount: items.length,
                  itemBuilder: (context, i) {
                    final r = items[i];
                    final unit = s(r, 'unit');
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AppCard(
                        onTap: () => showDetail(
                          context,
                          s(r, 'name'),
                          [
                            ('Código', s(r, 'code')),
                            ('Unidad', unit),
                            ('Rendimiento', s(r, 'yieldLabel')),
                            (
                              'Costo por unidad',
                              pendingMoney(n(r, 'costPerUnit'),
                                  unit.isEmpty ? '' : '/$unit')
                            ),
                            (
                              'Merma',
                              n(r, 'wastePct') == 0
                                  ? 'Pendiente'
                                  : '${numFmt(n(r, 'wastePct'))}%'
                            ),
                          ],
                          description: s(r, 'notes'),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(s(r, 'name'),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 16)),
                                  const SizedBox(height: 5),
                                  Text(
                                    [
                                      s(r, 'notes'),
                                      if (s(r, 'yieldLabel').isNotEmpty)
                                        'Rinde ${s(r, 'yieldLabel')}',
                                    ].where((e) => e.isNotEmpty).join(' · '),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: kMuted),
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      PillBadge(s(r, 'code'), dark: true),
                                      if (unit.isNotEmpty) PillBadge(unit),
                                      if (n(r, 'wastePct') > 0)
                                        PillBadge(
                                            'Merma ${numFmt(n(r, 'wastePct'))}%'),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              pendingMoney(n(r, 'costPerUnit'),
                                  unit.isEmpty ? '' : '/$unit'),
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

// ---------- Insumos Grupo Paola ----------
class InsumosPage extends StatefulWidget {
  const InsumosPage({super.key, required this.data});
  final AppData data;

  @override
  State<InsumosPage> createState() => _InsumosPageState();
}

class _InsumosPageState extends State<InsumosPage> {
  String _q = '';
  String _filter = 'Todos';
  static const _filters = ['Todos', '\$0', 'Con precio', 'Stock bajo'];

  bool _matches(Json r) {
    final q = _q.toLowerCase();
    final textOk = q.isEmpty ||
        s(r, 'name').toLowerCase().contains(q) ||
        s(r, 'supplier').toLowerCase().contains(q) ||
        s(r, 'category').toLowerCase().contains(q) ||
        s(r, 'brand').toLowerCase().contains(q);
    if (!textOk) return false;
    switch (_filter) {
      case '\$0':
        return n(r, 'price') == 0;
      case 'Con precio':
        return n(r, 'price') > 0;
      case 'Stock bajo':
        return n(r, 'minStock') > 0 && n(r, 'stock') <= n(r, 'minStock');
      default:
        return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.data.insumos.where(_matches).toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SearchBox(
                hint: 'Buscar insumo, proveedor o categoría…',
                onChanged: (v) => setState(() => _q = v.trim()),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final f in _filters)
                    ChoiceChip(
                      selected: _filter == f,
                      showCheckmark: true,
                      checkmarkColor: Colors.white,
                      label: Text(f),
                      labelStyle: TextStyle(
                        color: _filter == f ? Colors.white : kText,
                        fontWeight: FontWeight.w600,
                      ),
                      selectedColor: kBlack,
                      backgroundColor: kCard,
                      side: const BorderSide(color: kBorder),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                      onSelected: (_) => setState(() => _filter = f),
                    ),
                  PillBadge('${items.length} insumos', dark: true),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? const Center(
                  child: Text('Sin insumos para ese filtro.',
                      style: TextStyle(color: kMuted)))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
                  itemCount: items.length,
                  itemBuilder: (context, i) {
                    final r = items[i];
                    final unit = s(r, 'unit');
                    final low = n(r, 'minStock') > 0 &&
                        n(r, 'stock') <= n(r, 'minStock');
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AppCard(
                        onTap: () => showDetail(context, s(r, 'name'), [
                          ('Categoría', s(r, 'category')),
                          ('Marca', s(r, 'brand')),
                          ('Proveedor', s(r, 'supplier')),
                          ('Unidad', unit),
                          ('Presentación', s(r, 'presentation')),
                          (
                            'Precio',
                            pendingMoney(
                                n(r, 'price'), unit.isEmpty ? '' : '/$unit')
                          ),
                          (
                            'Stock',
                            '${numFmt(n(r, 'stock'))}${unit.isEmpty ? '' : ' $unit'}'
                          ),
                          ('Stock mínimo', numFmt(n(r, 'minStock'))),
                          ('Almacén', s(r, 'warehouse')),
                        ]),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(s(r, 'name'),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 16)),
                                  const SizedBox(height: 4),
                                  Text(
                                    [
                                      s(r, 'category'),
                                      s(r, 'brand'),
                                      s(r, 'supplier'),
                                      s(r, 'warehouse'),
                                    ].where((e) => e.isNotEmpty).join(' · '),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: kMuted),
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      PillBadge(
                                          'Stock ${numFmt(n(r, 'stock'))}${unit.isEmpty ? '' : ' $unit'}'),
                                      if (n(r, 'minStock') > 0)
                                        PillBadge(
                                            'Mín. ${numFmt(n(r, 'minStock'))}'),
                                      if (low)
                                        const PillBadge('Stock bajo',
                                            dark: true),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              pendingMoney(n(r, 'price'),
                                  unit.isEmpty ? '' : '/$unit'),
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

// ---------- Eventos & Banquetes ----------
class EventsPage extends StatelessWidget {
  const EventsPage({super.key, required this.data});
  final AppData data;

  @override
  Widget build(BuildContext context) {
    if (data.events.isEmpty) {
      return const Center(
          child: Text('Sin eventos.', style: TextStyle(color: kMuted)));
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
      itemCount: data.events.length,
      itemBuilder: (context, i) {
        final e = data.events[i];
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: AppCard(
            onTap: () => showDetail(context, s(e, 'name'), [
              ('Fecha', s(e, 'dateStr')),
              ('Lugar', s(e, 'venue')),
              ('Pax', numFmt(n(e, 'pax'))),
              ('Estado', s(e, 'status')),
              ('Monto', pendingMoney(n(e, 'amount'))),
              ('Cobrado', '${numFmt(n(e, 'collectedPct'))}%'),
              (
                'Food cost',
                n(e, 'foodCostPct') == 0
                    ? 'Pendiente'
                    : '${numFmt(n(e, 'foodCostPct'))}%'
              ),
            ]),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(s(e, 'name'),
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 17)),
                    ),
                    PillBadge(s(e, 'status'), dark: true),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  [s(e, 'dateStr'), s(e, 'venue')]
                      .where((x) => x.isNotEmpty)
                      .join(' · '),
                  style: const TextStyle(color: kMuted),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    PillBadge('${numFmt(n(e, 'pax'))} pax'),
                    PillBadge(pendingMoney(n(e, 'amount'))),
                    if (n(e, 'foodCostPct') > 0)
                      PillBadge('FC ${numFmt(n(e, 'foodCostPct'))}%'),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Expanded(
                        child: Text('Cobrado',
                            style: TextStyle(color: kMuted))),
                    Text('${numFmt(n(e, 'collectedPct'))}%',
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                  ],
                ),
                const SizedBox(height: 6),
                _Progress(value: n(e, 'collectedPct')),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ---------- Órdenes de Compra ----------
class PurchaseOrdersPage extends StatelessWidget {
  const PurchaseOrdersPage({super.key, required this.data});
  final AppData data;

  @override
  Widget build(BuildContext context) {
    if (data.purchaseOrders.isEmpty) {
      return const Center(
          child:
              Text('Sin órdenes de compra.', style: TextStyle(color: kMuted)));
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
      itemCount: data.purchaseOrders.length,
      itemBuilder: (context, i) {
        final po = data.purchaseOrders[i];
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: AppCard(
            onTap: () => showDetail(context, s(po, 'code'), [
              ('Proveedor', s(po, 'supplier')),
              ('Fecha', s(po, 'dateStr')),
              ('Estado', s(po, 'status')),
              ('Monto', pendingMoney(n(po, 'amount'))),
            ]),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s(po, 'code'),
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 16)),
                      const SizedBox(height: 4),
                      Text(
                        [s(po, 'supplier'), s(po, 'dateStr')]
                            .where((x) => x.isNotEmpty)
                            .join(' · '),
                        style: const TextStyle(color: kMuted),
                      ),
                      const SizedBox(height: 10),
                      PillBadge(s(po, 'status'), dark: true),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text(pendingMoney(n(po, 'amount')),
                    style: const TextStyle(fontWeight: FontWeight.w800)),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ---------- P&L ----------
class PlPage extends StatelessWidget {
  const PlPage({super.key, required this.data});
  final AppData data;

  @override
  Widget build(BuildContext context) {
    if (data.plRows.isEmpty) {
      return const Center(
          child: Text('Sin renglones P&L.', style: TextStyle(color: kMuted)));
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
      itemCount: data.plRows.length,
      itemBuilder: (context, i) {
        final r = data.plRows[i];
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: AppCard(
            onTap: () => showDetail(context, s(r, 'module'), [
              ('Detalle', s(r, 'detail')),
              ('Volumen', s(r, 'volume')),
              ('Food cost', s(r, 'foodCost')),
              ('Estado', s(r, 'status')),
              ('Monto', s(r, 'amount')),
            ]),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(s(r, 'module'),
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 16)),
                    ),
                    Text(s(r, 'amount'),
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                  ],
                ),
                const SizedBox(height: 5),
                Text(s(r, 'detail'),
                    style: const TextStyle(color: kMuted, height: 1.35)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    PillBadge(s(r, 'volume')),
                    if (s(r, 'foodCost').isNotEmpty)
                      PillBadge('FC ${s(r, 'foodCost')}'),
                    PillBadge(s(r, 'status'), dark: true),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
