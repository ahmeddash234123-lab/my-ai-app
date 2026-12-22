import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const bg = Color(0xFF0A0F1E);
const glass = Color(0xCC151B30);
const accents = [Color(0xFF7DD3FC), Color(0xFFFF8A1F), Color(0xFFFF4D5A)];
const names = ['❄️ ثلج', '🔥 نار', '🎄 كريسماس'];
final fx = ValueNotifier<int>(2);
final island = ValueNotifier<String?>(null);

void flash(String s) {
  island.value = s;
  Future.delayed(const Duration(milliseconds: 1800), () {
    if (island.value == s) island.value = null;
  });
}

class Cfg {
  static late SharedPreferences p;
  static String get key => p.getString('key') ?? '';
  static String get model => p.getString('model') ?? 'claude-sonnet-5-5';
  static String get persona =>
      p.getString('persona') ?? 'أنت Hyper، مساعدي الشخصي. رد بالعامية المصرية باختصار وبشكل مفيد.';
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Cfg.p = await SharedPreferences.getInstance();
  fx.value = Cfg.p.getInt('fx') ?? 2;
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
        valueListenable: fx,
        builder: (_, m, __) {
          final base = ThemeData(
            useMaterial3: true,
            scaffoldBackgroundColor: bg,
            colorScheme: ColorScheme.dark(primary: accents[m], onPrimary: Colors.black, surface: glass),
          );
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'Hyper',
            theme: base.copyWith(textTheme: GoogleFonts.interTextTheme(base.textTheme)),
            builder: (c, w) => Directionality(textDirection: TextDirection.rtl, child: w!),
            home: const Splash(),
          );
        },
      );
}

class FxPainter extends CustomPainter {
  final Animation<double> a;
  final int m;
  FxPainter(this.a, this.m) : super(repaint: a);
  static final _r = Random(7);
  static final ps = List.generate(
      90,
      (_) => [_r.nextDouble(), _r.nextDouble(), 1.0 + _r.nextInt(3), 1.0 + _r.nextInt(3), 1.5 + _r.nextDouble() * 3]);

  @override
  void paint(Canvas cv, Size s) {
    final t = a.value, w = s.width, h = s.height;
    final fire = m == 1;
    if (fire) {
      for (var i = 0; i < 14; i++) {
        final x = (i + .5) / 14 * w;
        final k = 2 + i % 3;
        final fh = 130 + 55 * sin(2 * pi * (t * k + i * .13));
        final sw = 18 * sin(2 * pi * (t * (k + 1) + i * .31));
        final path = Path()
          ..moveTo(x - 36, h)
          ..quadraticBezierTo(x - 20 + sw, h - fh * .55, x + sw, h - fh)
          ..quadraticBezierTo(x + 20 + sw, h - fh * .55, x + 36, h)
          ..close();
        cv.drawPath(
          path,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [Color(0xE6FF5A00), Color(0xCCFFB300), Color(0x00FFE066)],
            ).createShader(Rect.fromLTWH(x - 36, h - 200, 72, 200)),
        );
      }
    }
    final n = m == 0 ? 90 : 55;
    for (var i = 0; i < n; i++) {
      final p = ps[i];
      final f = (t * p[2] + p[1]) % 1.0;
      final y = fire ? h * (1 - f) : h * f;
      final x = p[0] * w + 18 * sin(2 * pi * (t * p[3] + p[1]));
      cv.drawCircle(
        Offset(x, y),
        fire ? p[4] / 2 : p[4],
        Paint()..color = fire ? const Color(0xCCFFB347) : const Color(0xD9FFFFFF),
      );
    }
    if (m == 2) {
      const cols = [Color(0xFFFF3B47), Color(0xFF3DDC84), Color(0xFFFFD23F), Color(0xFF4DA3FF)];
      double wy(double x) => 8 + 7 * sin(x / w * 2 * pi * 7);
      final wire = Path()..moveTo(0, wy(0));
      for (var x = 0.0; x <= w; x += 4) {
        wire.lineTo(x, wy(x));
      }
      cv.drawPath(wire, Paint()..style = PaintingStyle.stroke..color = const Color(0x66FFFFFF)..strokeWidth = 1.5);
      for (var i = 0; i < 18; i++) {
        final x = (i + .5) / 18 * w;
        final y = wy(x) + 8;
        final tw = .55 + .45 * sin(2 * pi * (t * 6 + i * .17));
        final c = cols[i % 4];
        cv.drawCircle(Offset(x, y), 10,
            Paint()..color = c.withOpacity(.3 * tw)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
        cv.drawCircle(Offset(x, y), 4, Paint()..color = c.withOpacity(.4 + .6 * tw));
      }
    }
  }

  @override
  bool shouldRepaint(FxPainter o) => o.m != m;
}

class Fx extends StatefulWidget {
  const Fx({super.key});
  @override
  State<Fx> createState() => _FxState();
}

class _FxState extends State<Fx> with SingleTickerProviderStateMixin {
  late final c = AnimationController(vsync: this, duration: const Duration(seconds: 20))..repeat();
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: ValueListenableBuilder<int>(
          valueListenable: fx,
          builder: (_, m, __) => CustomPaint(size: Size.infinite, painter: FxPainter(c, m)),
        ),
      );
}

class Island extends StatelessWidget {
  const Island({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String?>(
        valueListenable: island,
        builder: (_, s, __) {
          final open = s != null;
          return Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 450),
                curve: Curves.easeOutBack,
                width: open ? 270 : 96,
                height: open ? 54 : 30,
                alignment: Alignment.center,
                clipBehavior: Clip.hardEdge,
                decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(open ? 27 : 15)),
                child: open
                    ? Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(s!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                        ),
                      ])
                    : null,
              ),
            ),
          );
        },
      );
}

class Splash extends StatefulWidget {
  const Splash({super.key});
  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> with SingleTickerProviderStateMixin {
  late final c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..forward();
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 2700), () {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 700),
          pageBuilder: (_, __, ___) => const Home(),
          transitionsBuilder: (_, a, __, w) => FadeTransition(opacity: a, child: w),
        ),
      );
    });
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final col = Theme.of(context).colorScheme.primary;
    return Scaffold(
      body: Stack(children: [
        const Positioned.fill(child: Fx()),
        Center(
          child: AnimatedBuilder(
            animation: c,
            builder: (_, __) => Opacity(
              opacity: c.value,
              child: Transform.scale(
                scale: 0.6 + 0.4 * Curves.easeOutBack.transform(c.value),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.bolt, size: 76, color: col, shadows: [Shadow(color: col, blurRadius: 40)]),
                  const SizedBox(height: 8),
                  Text('HYPER',
                      style: TextStyle(
                          fontSize: 44,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 10,
                          color: Colors.white,
                          shadows: [Shadow(color: col, blurRadius: 30)])),
                ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int i = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
        body: Stack(children: [
          const Positioned.fill(child: Fx()),
          Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              title: const Text('HYPER', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 4)),
              actions: [
                IconButton(
                  icon: const Icon(Icons.palette_outlined),
                  onPressed: () {
                    fx.value = (fx.value + 1) % 3;
                    Cfg.p.setInt('fx', fx.value);
                    flash(names[fx.value]);
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.tune),
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsPage())),
                ),
              ],
            ),
            body: IndexedStack(index: i, children: const [ChatPage(), ImagePage()]),
            bottomNavigationBar: NavigationBar(
              backgroundColor: const Color(0x99151B30),
              selectedIndex: i,
              onDestinationSelected: (v) => setState(() => i = v),
              destinations: const [
                NavigationDestination(icon: Icon(Icons.chat_bubble_outline), label: 'شات'),
                NavigationDestination(icon: Icon(Icons.image_outlined), label: 'صور'),
              ],
            ),
          ),
          const Positioned.fill(child: IgnorePointer(child: Island())),
        ]),
      );
}

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});
  @override
  State<ChatPage> createState() => _ChatState();
}

class _ChatState extends State<ChatPage> {
  final ctl = TextEditingController();
  final List<Map<String, String>> msgs = [];
  bool busy = false;

  Future<void> send() async {
    final t = ctl.text.trim();
    if (t.isEmpty || busy) return;
    if (Cfg.key.isEmpty) {
      flash('حط مفتاح API من الإعدادات');
      return;
    }
    ctl.clear();
    setState(() {
      msgs.add({'role': 'user', 'content': t});
      busy = true;
    });
    island.value = 'Hyper بيفكر...';
    String a;
    try {
      final r = await http.post(
        Uri.parse('https://api.anthropic.com/v1/messages'),
        headers: {'x-api-key': Cfg.key, 'anthropic-version': '2023-06-01', 'content-type': 'application/json'},
        body: jsonEncode({'model': Cfg.model, 'max_tokens': 1024, 'system': Cfg.persona, 'messages': msgs}),
      );
      final d = jsonDecode(utf8.decode(r.bodyBytes));
      a = r.statusCode == 200 ? d['content'][0]['text'] : 'خطأ: ${d['error']?['message'] ?? r.statusCode}';
    } catch (e) {
      a = 'مشكلة في الاتصال: $e';
    }
    island.value = null;
    setState(() {
      msgs.add({'role': 'assistant', 'content': a});
      busy = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pr = Theme.of(context).colorScheme.primary;
    final items = msgs.reversed.toList();
    return Column(children: [
      Expanded(
        child: msgs.isEmpty
            ? const Center(child: Text('اسأل Hyper أي حاجة', style: TextStyle(color: Colors.white54, fontSize: 18)))
            : ListView.builder(
                reverse: true,
                padding: const EdgeInsets.all(16),
                itemCount: items.length,
                itemBuilder: (_, n) {
                  final m = items[n];
                  final me = m['role'] == 'user';
                  return Align(
                    alignment: me ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 5),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      constraints: const BoxConstraints(maxWidth: 310),
                      decoration: BoxDecoration(color: me ? pr : glass, borderRadius: BorderRadius.circular(18)),
                      child: SelectableText(m['content']!,
                          style: TextStyle(height: 1.5, color: me ? Colors.black : Colors.white)),
                    ),
                  );
                },
              ),
      ),
      SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: ctl,
                minLines: 1,
                maxLines: 4,
                onSubmitted: (_) => send(),
                decoration: InputDecoration(
                  hintText: 'اكتب رسالتك...',
                  filled: true,
                  fillColor: glass,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(onPressed: send, icon: const Icon(Icons.arrow_upward)),
          ]),
        ),
      ),
    ]);
  }
}

class ImagePage extends StatefulWidget {
  const ImagePage({super.key});
  @override
  State<ImagePage> createState() => _ImageState();
}

class _ImageState extends State<ImagePage> {
  final ctl = TextEditingController();
  String? url;

  void gen() {
    final t = ctl.text.trim();
    if (t.isEmpty) return;
    flash('بولّد الصورة 🎨');
    setState(() => url =
        'https://image.pollinations.ai/prompt/${Uri.encodeComponent(t)}?width=1024&height=1024&nologo=true&seed=${DateTime.now().millisecondsSinceEpoch}');
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          TextField(
            controller: ctl,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'وصف الصورة اللي عاوزها...',
              filled: true,
              fillColor: glass,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(onPressed: gen, icon: const Icon(Icons.auto_awesome), label: const Text('ولّد الصورة')),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: url == null
                ? const Center(child: Text('الصورة هتظهر هنا', style: TextStyle(color: Colors.white54)))
                : ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Image.network(
                      url!,
                      key: ValueKey(url),
                      fit: BoxFit.contain,
                      loadingBuilder: (c, w, p) => p == null ? w : const Center(child: CircularProgressIndicator()),
                      errorBuilder: (c, e, s) => const Center(child: Text('الصورة ماتحملتش، جرب تاني')),
                    ),
                  ),
          ),
        ]),
      );
}

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsState();
}

class _SettingsState extends State<SettingsPage> {
  final k = TextEditingController(text: Cfg.key);
  final m = TextEditingController(text: Cfg.model);
  final s = TextEditingController(text: Cfg.persona);

  Widget f(String l, TextEditingController c, {bool hide = false, int lines = 1}) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: TextField(
          controller: c,
          obscureText: hide,
          maxLines: lines,
          decoration: InputDecoration(
            labelText: l,
            filled: true,
            fillColor: glass,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
          ),
        ),
      );

  Future<void> save() async {
    await Cfg.p.setString('key', k.text.trim());
    await Cfg.p.setString('model', m.text.trim());
    await Cfg.p.setString('persona', s.text.trim());
    flash('اتحفظت ✅');
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('الإعدادات')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          f('مفتاح Anthropic API', k, hide: true),
          f('الموديل', m),
          f('شخصية Hyper (تعليمات النظام)', s, lines: 6),
          FilledButton(onPressed: save, child: const Text('حفظ')),
        ]),
      );
}
