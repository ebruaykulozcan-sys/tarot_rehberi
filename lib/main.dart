import 'package:flutter/material.dart'; // Re-scan trigger
import 'dart:convert';
import 'dart:math';
import 'package:flutter/services.dart';
import 'package:in_app_purchase/in_app_purchase.dart'; // Gerçek Ödeme Sistemi
import 'package:url_launcher/url_launcher.dart'; // Whatsapp Yönlendirmesi
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';

void main() async {
  debugPrint("Uygulama baslatiliyor...");
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const TarotApp());
}

class TarotApp extends StatelessWidget {
  const TarotApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Arkana Tarot',
      debugShowCheckedModeBanner: false,
      builder: (context, child) {
        ErrorWidget.builder = (FlutterErrorDetails details) {
          return Scaffold(
            backgroundColor: const Color(0xFF0F0A18),
            body: Center(
              child: Container(
                padding: const EdgeInsets.all(20),
                margin: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withAlpha(200),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: SingleChildScrollView(
                  child: Text(
                    "SİSTEM HATASI:\n\n${details.exception}",
                    style: const TextStyle(color: Colors.white, fontSize: 13, fontFamily: 'monospace'),
                  ),
                ),
              ),
            ),
          );
        };
        return child ?? const SizedBox();
      },
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0F0A18),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFCFB53B),
          secondary: Color(0xFFE6C782),
          surface: Color(0xFF1E1428),
        ),
        textTheme: const TextTheme(
          headlineMedium: TextStyle(
            color: Color(0xFFE6C782),
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
            shadows: [Shadow(color: Colors.black54, offset: Offset(0, 2), blurRadius: 4)],
          ),
          bodyLarge: TextStyle(color: Colors.white, fontSize: 16),
          bodyMedium: TextStyle(color: Colors.white70),
        ),
      ),
      home: const SplashDecider(),
    );
  }
}


// SPLASH DECIDER  Kullanıcı kaydı var mı kontrol et

class SplashDecider extends StatefulWidget {
  const SplashDecider({super.key});
  @override
  State<SplashDecider> createState() => _SplashDeciderState();
}

class _SplashDeciderState extends State<SplashDecider> {
  @override
  void initState() {
    super.initState();
    _decide();
  }

  Future<void> _decide() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString('user_name');
    if (!mounted) return;
    if (name == null || name.isEmpty) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const OnboardingPage()),
      );
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomePage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFF0F0A18),
      body: Center(child: CircularProgressIndicator(color: Color(0xFFE6C782))),
    );
  }
}


// ONBOARDING PAGE  Ad & Doğum Tarihi al

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});
  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final TextEditingController _nameController = TextEditingController();
  DateTime? _birthDate;
  String? _errorMsg;

  String _getZodiac(DateTime date) {
    final m = date.month;
    final d = date.day;
    if ((m == 3 && d >= 21) || (m == 4 && d <= 19)) return 'Koç ♈';
    if ((m == 4 && d >= 20) || (m == 5 && d <= 20)) return 'Boğa ♉';
    if ((m == 5 && d >= 21) || (m == 6 && d <= 20)) return 'İkizler ♊';
    if ((m == 6 && d >= 21) || (m == 7 && d <= 22)) return 'Yengeç ♋';
    if ((m == 7 && d >= 23) || (m == 8 && d <= 22)) return 'Aslan ♌';
    if ((m == 8 && d >= 23) || (m == 9 && d <= 22)) return 'Başak ♍';
    if ((m == 9 && d >= 23) || (m == 10 && d <= 22)) return 'Terazi ♎';
    if ((m == 10 && d >= 23) || (m == 11 && d <= 21)) return 'Akrep ♏';
    if ((m == 11 && d >= 22) || (m == 12 && d <= 21)) return 'Yay ♐';
    if ((m == 12 && d >= 22) || (m == 1 && d <= 19)) return 'Oğlak ♑';
    if ((m == 1 && d >= 20) || (m == 2 && d <= 18)) return 'Kova ♒';
    return 'Balık ♓';
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(1995, 6, 15),
      firstDate: DateTime(1920),
      lastDate: DateTime.now(),
      helpText: 'Doğum Tarihin',
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: Color(0xFFE6C782),
            onPrimary: Colors.black,
            surface: Color(0xFF1E1428),
            onSurface: Colors.white,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _birthDate = picked);
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _errorMsg = 'Lütfen adını yazar mısın?');
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_name', name);
    // Stabil kullanıcı ID oluştur (isim + doğum tarihi kombinasyonu)
    String birthStr = _birthDate != null ? _birthDate!.toIso8601String() : '';
    String stableId = 'u_${name.toLowerCase().replaceAll(' ', '_')}_${birthStr.replaceAll(RegExp(r'[^0-9]'), '').substring(0, birthStr.length > 8 ? 8 : birthStr.replaceAll(RegExp(r'[^0-9]'), '').length)}';
    await prefs.setString('user_stable_id', stableId);
    if (_birthDate != null) {
      await prefs.setString('user_birth', _birthDate!.toIso8601String());
      await prefs.setString('user_zodiac', _getZodiac(_birthDate!));
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const HomePage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0A18),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1A1221), Color(0xFF0D0911)],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 30),
                // Logo
                const Icon(Icons.auto_awesome_mosaic_rounded, color: Color(0xFFE6C782), size: 70),
                const SizedBox(height: 15),
                const Text(
                  'ARKANA',
                  style: TextStyle(color: Color(0xFFE6C782), fontSize: 30, fontWeight: FontWeight.w300, letterSpacing: 8),
                ),
                const Text(
                  'TAROT',
                  style: TextStyle(color: Colors.white54, fontSize: 13, letterSpacing: 4),
                ),
                const SizedBox(height: 40),
                // Karşılama metni
                const Text(
                  'Seni tanımak istiyorum...',
                  style: TextStyle(color: Color(0xFFE6C782), fontSize: 20, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Kartlar seninle daha derin konuşsun diye birkaç şey merak ediyorum.',
                  style: TextStyle(color: Colors.white38, fontSize: 13, height: 1.5),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 35),
                // Adını
                TextField(
                  controller: _nameController,
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                  textCapitalization: TextCapitalization.words,
                  onChanged: (_) => setState(() => _errorMsg = null),
                  decoration: InputDecoration(
                    labelText: 'Adın',
                    labelStyle: const TextStyle(color: Colors.white38),
                    hintText: 'örn. Elif',
                    hintStyle: const TextStyle(color: Colors.white12),
                    prefixIcon: const Icon(Icons.person_outline, color: Color(0xFFE6C782)),
                    filled: true,
                    fillColor: Colors.white.withAlpha(8),
                    errorText: _errorMsg,
                    errorStyle: const TextStyle(color: Color(0xFFFF7043)),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15),
                      borderSide: const BorderSide(color: Color(0xFFE6C782), width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                // Doğum tarihi seçici
                GestureDetector(
                  onTap: _pickDate,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 18),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(8),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: _birthDate != null ? const Color(0xFFE6C782).withAlpha(120) : Colors.transparent,
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.cake_outlined, color: Color(0xFFE6C782)),
                        const SizedBox(width: 15),
                        Expanded(
                          child: Text(
                            _birthDate == null
                                ? 'Doğum Tarihi (opsiyonel)'
                                : '${_birthDate!.day}.${_birthDate!.month}.${_birthDate!.year}',
                            style: TextStyle(
                              color: _birthDate == null ? Colors.white38 : Colors.white,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        if (_birthDate != null)
                          Text(
                            _getZodiac(_birthDate!),
                            style: const TextStyle(color: Color(0xFFE6C782), fontWeight: FontWeight.bold),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 45),
                // Devam butonu
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE6C782),
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      elevation: 8,
                    ),
                    child: const Text(
                      'Kaderime Adım At ✨  ✨',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                TextButton(
                  onPressed: () async {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setString('user_name', 'Gezgin');
                    if (!context.mounted) return;
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(builder: (_) => const HomePage()),
                    );
                  },
                  child: const Text('Şimdi değil, geç', style: TextStyle(color: Colors.white24, fontSize: 12)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}


// ARKANA LOGO

class ArkanaLogo extends StatelessWidget {
  const ArkanaLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 40),
        GestureDetector(
          onLongPress: () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminLoginPage()));
          },
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [const Color(0xFFCFB53B).withAlpha(40), Colors.transparent],
                ),
              ),
            ),
            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFCFB53B).withAlpha(60), width: 1),
              ),
            ),
            const Icon(Icons.auto_awesome_mosaic_rounded, color: Color(0xFFE6C782), size: 60),
            Positioned(
              top: 15,
              right: 15,
              child: Icon(Icons.star, color: const Color(0xFFCFB53B).withAlpha(150), size: 15),
            ),
            Positioned(
              bottom: 20,
              left: 10,
              child: Icon(Icons.auto_awesome, color: const Color(0xFFCFB53B).withAlpha(100), size: 12),
            ),
          ],
        ),
        ),
        const SizedBox(height: 20),
        Text(
          'ARKANA',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            letterSpacing: 8,
            fontWeight: FontWeight.w300,
            fontSize: 32,
            color: const Color(0xFFE6C782),
          ),
        ),
        Text(
          'TAROT',
          style: const TextStyle(color: Colors.white70, fontSize: 14, letterSpacing: 4, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 15),
        Container(height: 1, width: 50, color: const Color(0xFFCFB53B).withAlpha(50)),
        const SizedBox(height: 10),
        const Text(
          'Kadim Bilgelik, Dijital Rehber',
          style: TextStyle(color: Colors.white24, fontSize: 10, fontStyle: FontStyle.italic, letterSpacing: 1),
        ),
      ],
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<dynamic> _cards = [];
  List<dynamic> get cards => _cards;
  bool _isLoading = true;
  String _userName = '';
  String _userZodiac = '';

  @override
  void initState() {
    super.initState();
    _loadCards();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _userName = prefs.getString('user_name') ?? '';
        _userZodiac = prefs.getString('user_zodiac') ?? '';
      });
    }
  }

  Future<void> _loadCards() async {
    try {
      await Future.delayed(const Duration(milliseconds: 50));
      final String response = await rootBundle.loadString('assets/data/cards.json');
      final data = json.decode(response);
      if (mounted) {
        setState(() {
          _cards = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showProfileEdit() {
    final nameCtrl = TextEditingController(text: _userName);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E1428),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom + 30, top: 30, left: 25, right: 25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Profilini Düzenle', style: TextStyle(color: Color(0xFFE6C782), fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            TextField(
              controller: nameCtrl,
              style: const TextStyle(color: Colors.white),
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: 'Adın',
                labelStyle: const TextStyle(color: Colors.white38),
                prefixIcon: const Icon(Icons.person_outline, color: Color(0xFFE6C782)),
                filled: true,
                fillColor: Colors.white.withAlpha(8),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE6C782)),
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setString('user_name', nameCtrl.text.trim());
                  if (!ctx.mounted) return;
                  Navigator.pop(ctx);
                  _loadProfile();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE6C782),
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text('Kaydet', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1A1221), Color(0xFF0D0911)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Profil ikonu
              Padding(
                padding: const EdgeInsets.only(top: 12, right: 16),
                child: Align(
                  alignment: Alignment.topRight,
                  child: GestureDetector(
                    onTap: _showProfileEdit,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE6C782).withAlpha(20),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFE6C782).withAlpha(60)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.person, color: Color(0xFFE6C782), size: 16),
                          const SizedBox(width: 6),
                          Text(
                            _userName.isEmpty ? 'Profil' : _userName,
                            style: const TextStyle(color: Color(0xFFE6C782), fontSize: 13),
                          ),
                          if (_userZodiac.isNotEmpty) ...[
                            const SizedBox(width: 5),
                            Text(_userZodiac.split(' ').last, style: const TextStyle(fontSize: 13)),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              GestureDetector(
                onLongPress: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminLoginPage())),
                child: const ArkanaLogo(),
              ),
              const Spacer(),
              if (_isLoading)
                const Center(child: CircularProgressIndicator(color: Color(0xFFE6C782)))
              else
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 30),
                  child: Column(
                    children: [
                      _HubButton(
                        title: 'TAROT AÇILIMI',
                        subtitle: 'Kartların Gizemli Dünyası',
                        icon: Icons.style_rounded,
                        color: const Color(0xFFE6C782),
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (c) => TarotMenuPage(cards: _cards))),
                      ),
                      const SizedBox(height: 25),
                      _HubButton(
                        title: 'ASTROLOJİ',
                        subtitle: 'Yıldızların Günlük Mesajı',
                        icon: Icons.wb_twilight_rounded,
                        color: const Color(0xFF9575CD),
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (c) => const AstrologyPage())),
                      ),
                    ],
                  ),
                ),
              const Spacer(),
              const Text('© 2026 Mystical Labs', style: TextStyle(color: Colors.white10, fontSize: 12)),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }
}


class _HubButton extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _HubButton({required this.title, required this.subtitle, required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(25),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(25),
          border: Border.all(color: color.withAlpha(80), width: 1.5),
          gradient: LinearGradient(
            colors: [color.withAlpha(20), Colors.transparent],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 40),
            const SizedBox(width: 25),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                Text(subtitle, style: const TextStyle(color: Colors.white54, fontSize: 13)),
              ],
            ),
            const Spacer(),
            Icon(Icons.arrow_forward_ios, color: color.withAlpha(100), size: 16),
          ],
        ),
      ),
    );
  }
}

class TarotMenuPage extends StatelessWidget {
  final List<dynamic> cards;
  const TarotMenuPage({super.key, required this.cards});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tarot Dünyası'), backgroundColor: Colors.transparent, elevation: 0),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
        child: Column(
          children: [
            const SizedBox(height: 20),
            _MenuButton(
              title: 'Günlük Kart Çek',
              subtitle: 'Günün enerjisini keşfet',
              icon: Icons.brightness_3,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (c) => ReadingPage(cards: cards, type: ReadingType.single))),
            ),
            const SizedBox(height: 20),
            _MenuButton(
              title: 'Evet / Hayır',
              subtitle: 'Net Sorulara Net Cevaplar',
              icon: Icons.thumbs_up_down_rounded,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (c) => ReadingPage(cards: cards, type: ReadingType.yesNo))),
            ),
            const SizedBox(height: 20),
            _MenuButton(
              title: 'Üç Kart Açılımı',
              subtitle: 'Geçmiş, Şimdi ve Gelecek',
              icon: Icons.filter_3,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (c) => ReadingPage(cards: cards, type: ReadingType.three))),
            ),
            const SizedBox(height: 20),
            _MenuButton(
              title: 'Katina Açılımı',
              subtitle: '10 Kartlık Derin ve Detaylı Analiz',
              icon: Icons.auto_awesome,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (c) => ReadingPage(cards: cards, type: ReadingType.katina))),
            ),
            const SizedBox(height: 20),
            _MenuButton(
              title: 'Aşk Uyumu',
              subtitle: 'İlişkinizin Geleceğini Keşfedin',
              icon: Icons.favorite_rounded,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (c) => ReadingPage(cards: cards, type: ReadingType.love))),
            ),
            const SizedBox(height: 20),
            _MenuButton(
              title: 'Ne Zaman?',
              subtitle: 'Zamanlamanı Kartlara Sor',
              icon: Icons.watch_later_outlined,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (c) => ReadingPage(cards: cards, type: ReadingType.timing))),
            ),
            const SizedBox(height: 20),
            _MenuButton(
              title: 'Kart Rehberi',
              subtitle: 'Tüm kartların anlamları',
              icon: Icons.menu_book_rounded,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (c) => LibraryPage(cards: cards))),
            ),
            const SizedBox(height: 20),
            // GEÇMİŞ butonu - altın kenarlıklı özel stil
            GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (c) => ReadingHistoryPage(cards: cards))),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  gradient: LinearGradient(
                    colors: [const Color(0xFFCFB53B).withAlpha(20), const Color(0xFFE6C782).withAlpha(10)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(color: const Color(0xFFE6C782).withAlpha(100), width: 1.5),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.history_rounded, color: Color(0xFFE6C782), size: 30),
                    const SizedBox(width: 20),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Geçmiş Açılımlarım', style: TextStyle(color: Color(0xFFE6C782), fontSize: 16, fontWeight: FontWeight.bold)),
                          Text('Önceki okumalarını gör', style: TextStyle(color: Colors.white38, fontSize: 12)),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios, color: Color(0xFFE6C782), size: 14),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}

enum ReadingType { single, three, love, yesNo, timing, katina }

class ReadingPage extends StatefulWidget {
  final List<dynamic> cards;
  final ReadingType type;

  const ReadingPage({super.key, required this.cards, required this.type});

  @override
  State<ReadingPage> createState() => _ReadingPageState();
}

class _ReadingPageState extends State<ReadingPage> {
  int _currentStep = 0; // 0: Question, 1: Selection, 2: Result
  final TextEditingController _questionController = TextEditingController();
  bool _noQuestion = false;
  bool _onlyUpright = false;
  String? _errorMessage;
  String _generatedInterpretation = ""; 
  bool _isInterpreting = false; 
  bool _showAIInterpretation = false; // AI yorumunu gizli tutmak için
  String _userName = ''; // Kişisel hitap için
  bool _historySaved = false; // Geçmişe sadece bir kez kaydet

  List<String> get _currentSuggestions {
    if (widget.type == ReadingType.yesNo) {
      return [
        "Eski sevgilim dönecek mi?",
        "Bu işe girmeli miyim?",
        "Bugün şanslı mıyım?",
        "Bu kursa başlamalı mıyım?",
        "Gelecek ay taşınacak mıyım?"
      ];
    }
    if (widget.type == ReadingType.love) {
      return [
        "İlişkimiz evliliğe gider mi?",
        "Beni gerçekten seviyor mu?",
        "Eski sevgilimle barışacak mıyız?",
        "İlişkimizdeki engeller neler?",
        "Gelecekte bizi neler bekliyor?"
      ];
    }
    if (widget.type == ReadingType.katina) {
      return [
        "Hayatımın bu döneminde beni neler bekliyor?",
        "İlişkimin gizli kalan yönleri neler?",
        "Kariyerimde nasıl bir yol izlemeliyim?",
        "Önümdeki fırsatlar ve engeller neler?"
      ];
    }
    if (widget.type == ReadingType.timing) {
      return [
        "Ne zaman hayatıma biri girecek?",
        "Ne zaman yeni bir işim olacak?",
        "Ne zaman para kazanmaya başlayacağım?",
        "Ne zaman evleneceğim?",
        "Ne zaman yeni bir ev bulacağım?",
        "Ne zaman bebek sahibi olacağım?",
        "Ne zaman bu sıkıntılar geçecek?"
      ];
    }
    return [
      "Aşk hayatımda beni neler bekliyor?",
      "Kariyerimde yeni bir adım atmalı mıyım?",
      "Bugün neye odaklanmalıyım?",
      "Maddi durumumla ilgili gelecek ne gösteriyor?"
    ];
  }
  final List<int> _deckIndices = []; // Karıştırılmış deste sıralaması
  final List<int> _selectedCardIndices = [];
  final List<bool> _isFlipped = [];
  final List<bool> _isReversed = []; // Kartın ters olup olmadığı
  final int _totalCardsInDeck = 78;
  final ScrollController _cardsScrollController = ScrollController();

  @override
  void dispose() {
    _questionController.dispose();
    _cardsScrollController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    // 78 kartlık desteyi oluştur ve enerjiyi doğru yansıtmak için karıştır
    _deckIndices.addAll(List.generate(_totalCardsInDeck, (index) => index));
    _deckIndices.shuffle(Random());
    // Kullanıcı adını yükle
    SharedPreferences.getInstance().then((prefs) {
      if (mounted) setState(() => _userName = prefs.getString('user_name') ?? '');
    });
  }

  // Açılımı Firestore geçmişine kaydet
  Future<void> _saveReadingToHistory() async {
    if (_historySaved) return;
    _historySaved = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      String userId = prefs.getString('user_stable_id') ?? prefs.getString('user_id') ?? 'anon';
      String userName = prefs.getString('user_name') ?? 'Gezgin';

      String readingTypeName = 'Günlük Kart';
      switch (widget.type) {
        case ReadingType.three: readingTypeName = 'Üç Kart Açılımı'; break;
        case ReadingType.love: readingTypeName = 'Aşk Uyumu'; break;
        case ReadingType.yesNo: readingTypeName = 'Evet / Hayır'; break;
        case ReadingType.timing: readingTypeName = 'Ne Zaman?'; break;
        case ReadingType.katina: readingTypeName = 'Katina (10 Kart)'; break;
        default: readingTypeName = 'Günlük Kart'; break;
      }

      List<Map<String, dynamic>> cardData = [];
      for (int i = 0; i < _selectedCardIndices.length; i++) {
        int cardId = _selectedCardIndices[i];
        final card = widget.cards.firstWhere((c) => c['id'] == cardId);
        String meaning = _isReversed[i] ? card['meaning_reversed'] : card['meaning_upright'];
        cardData.add({
          'id': cardId,
          'name_tr': card['name_tr'],
          'name': card['name'],
          'image': card['image'],
          'isReversed': _isReversed[i],
          'meaning': meaning,
        });
      }

      await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('reading_history')
          .add({
        'userId': userId,
        'userName': userName,
        'readingType': readingTypeName,
        'question': _noQuestion ? '' : _questionController.text,
        'cards': cardData,
        'interpretation': _generatedInterpretation,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Geçmiş kaydedilemedi: $e');
    }
  }

  void _confirmQuestion() {
    if (_noQuestion) {
      setState(() {
        _errorMessage = null;
        _currentStep = 1;
      });
      return;
    }

    String question = _questionController.text.trim();
    
    // Temel doğrulama
    if (question.length < 10) {
      setState(() => _errorMessage = "Evren biraz daha detay duymak istiyor. En az 10 karakter yazar mısın?");
      return;
    }

    if (question.split(' ').length < 2) {
      setState(() => _errorMessage = "Lütfen sorunu biraz daha açıklar mısın? Tek kelime pek yeterli değil.");
      return;
    }

    // Anlamsız karakter dizisi kontrolü (örn: asdfghjkl)
    RegExp nonsensePattern = RegExp(r'([^aeıioöuü\s]{5,})', caseSensitive: false);
    if (nonsensePattern.hasMatch(question)) {
      setState(() => _errorMessage = "Girdiğin harfler biraz karışık görünüyor, sanki parmakların kaymış? :)");
      return;
    }

    // Soruyu "Güzelleştir" (Baş harfi büyük, sonuna soru işareti vb.)
    question = question[0].toUpperCase() + question.substring(1);
    if (!question.endsWith('?')) question += '?';
    _questionController.text = question;

    setState(() {
      _errorMessage = null;
      _currentStep = 1;
    });
  }

  void _selectCard(int indexInDeck) {
    int maxCards = (widget.type == ReadingType.katina) ? 10 : ((widget.type == ReadingType.single || widget.type == ReadingType.yesNo || widget.type == ReadingType.timing) ? 1 : 3);
    int cardId = _deckIndices[indexInDeck];
    
    if (_selectedCardIndices.length < maxCards && !_selectedCardIndices.contains(cardId)) {
      HapticFeedback.mediumImpact();
      setState(() {
        _selectedCardIndices.add(cardId);
        _isFlipped.add(false);
        bool reversed = _onlyUpright ? false : (Random().nextInt(10) < 3);
        _isReversed.add(reversed);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_currentStep == 0 ? 'Sorunu Sor' : (_currentStep == 1 ? 'Kartlarını Seç' : 'Yorum')),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 500),
        child: _buildCurrentStep(),
      ),
    );
  }

  Widget _buildCurrentStep() {
    if (_currentStep == 0) return _buildQuestionStep();
    if (_currentStep == 1) return _buildSelectionStep();
    return _buildResultStep();
  }

  // ADIM 1: SORU SORMA EKRANI
  Widget _buildQuestionStep() {
    return SingleChildScrollView(
      key: const ValueKey('step_question'),
      padding: const EdgeInsets.all(30),
      child: Column(
        children: [
          _buildStepIndicator(0),
          const SizedBox(height: 30),
          _buildInfoCard("Merak ettiğiniz konuyu buraya yazarak Tarot'a danışabilirsiniz"),
          const SizedBox(height: 20),
          TextField(
            controller: _questionController,
            enabled: !_noQuestion,
            maxLines: 2,
            style: const TextStyle(color: Colors.white),
            onChanged: (v) => setState(() => _errorMessage = null),
            decoration: InputDecoration(
              hintText: 'Sorunuzu buraya yazın...',
              hintStyle: const TextStyle(color: Colors.white24),
              filled: true,
              fillColor: Colors.white.withAlpha(10),
              errorText: _errorMessage,
              errorStyle: const TextStyle(color: Color(0xFFFF7043)),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: const BorderSide(color: Color(0xFFE6C782)),
              ),
            ),
          ),
          const SizedBox(height: 15),
          if (!_noQuestion) ...[
            const Text("Hızlı Öneriler:", style: TextStyle(color: Colors.white38, fontSize: 12)),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _currentSuggestions.map((s) => Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: ActionChip(
                    label: Text(s, style: const TextStyle(fontSize: 12)),
                    backgroundColor: Colors.white.withAlpha(5),
                    labelStyle: const TextStyle(color: Color(0xFFE6C782)),
                    onPressed: () => setState(() => _questionController.text = s),
                  ),
                )).toList(),
              ),
            ),
          ],
          const SizedBox(height: 20),
          _buildToggles(),
          const SizedBox(height: 40),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: (_questionController.text.isNotEmpty || _noQuestion) ? _confirmQuestion : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE6C782),
                disabledBackgroundColor: Colors.white10,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              ),
              child: const Text('Soruyu Onayla', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            ),
          ),
        ],
      ),
    );
  }

  // ADIM 2: KART SEÇME EKRANI
  Widget _buildSelectionStep() {
    int maxCards = (widget.type == ReadingType.katina) ? 10 : ((widget.type == ReadingType.single || widget.type == ReadingType.yesNo || widget.type == ReadingType.timing) ? 1 : 3);
    return SingleChildScrollView(
      key: const ValueKey('step_selection'),
      child: Column(
        children: [
          _buildStepIndicator(1),
          const SizedBox(height: 20),
          Text(
            '${_selectedCardIndices.length} / $maxCards Kartlarınızı seçiniz.',
            style: const TextStyle(fontSize: 20, color: Color(0xFFE6C782), fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 40),
          // Seçilen Kart Yuvaları
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: List.generate(maxCards, (index) {
              bool isSelected = index < _selectedCardIndices.length;
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 10),
                width: 80,
                height: 120,
                decoration: BoxDecoration(
                  border: Border.all(color: isSelected ? const Color(0xFFE6C782) : Colors.white12, width: 2),
                  borderRadius: BorderRadius.circular(12),
                  color: isSelected ? const Color(0xFFE6C782).withAlpha(30) : Colors.black26,
                ),
                child: isSelected 
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.asset('assets/images/card_back.png', fit: BoxFit.cover,
                        errorBuilder: (c,e,s) => const Center(child: Icon(Icons.auto_awesome, color: Color(0xFFE6C782)))),
                    )
                  : const Center(child: Icon(Icons.add, color: Colors.white10)),
              );
            }),
          ),
          const SizedBox(height: 30),
          // Kaydırma İpucu
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.swipe_left_rounded, color: Colors.white38, size: 18),
              SizedBox(width: 10),
              Text(
                'Tüm desteyi görmek için kaydırın',
                style: TextStyle(color: Colors.white54, fontSize: 13, fontStyle: FontStyle.italic, letterSpacing: 0.5),
              ),
              SizedBox(width: 10),
              Icon(Icons.swipe_right_rounded, color: Colors.white38, size: 18),
            ],
          ),
          const SizedBox(height: 15),
          // 78 Kartlık Yan Yana Deste (Kaydırma Çubuklu)
          SizedBox(
            height: 250,
            child: RawScrollbar(
              controller: _cardsScrollController,
              thumbVisibility: true,
              thumbColor: const Color(0xFFE6C782).withAlpha(150),
              radius: const Radius.circular(10),
              thickness: 6,
              padding: const EdgeInsets.only(bottom: 2),
              child: ListView.builder(
                controller: _cardsScrollController,
                scrollDirection: Axis.horizontal,
                itemCount: _totalCardsInDeck,
                padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 10),
                itemBuilder: (context, index) {
                int cardId = _deckIndices[index];
                bool isSelected = _selectedCardIndices.contains(cardId);
                
                return GestureDetector(
                  onTap: isSelected ? null : () => _selectCard(index),
                  child: Align(
                    widthFactor: 0.35, 
                    alignment: Alignment.centerLeft,
                    child: Transform.translate(
                      offset: Offset(0, isSelected ? -40 : 0),
                      child: Transform.rotate(
                        angle: isSelected ? 0 : (index - (_totalCardsInDeck / 2)) * 0.002, // Hafif yelpaze efekti
                        child: Container(
                          width: 110,
                          height: 180,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: isSelected ? Colors.transparent : const Color(0xFFE6C782).withAlpha(150), width: 1.2),
                            boxShadow: isSelected ? [] : [
                              BoxShadow(color: Colors.black.withAlpha(180), blurRadius: 12, offset: const Offset(4, 4))
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(11),
                            child: Image.asset(
                              'assets/images/card_back.png', 
                              fit: BoxFit.cover,
                              errorBuilder: (c,e,s) => Container(
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [Color(0xFF2D1F3D), Color(0xFF130E1A)],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                ),
                                child: const Icon(Icons.star_border, color: Color(0xFFE6C782), size: 30),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            ),
          ),
          const SizedBox(height: 25),
          if (_selectedCardIndices.length < maxCards && widget.type == ReadingType.katina)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: ElevatedButton.icon(
                icon: const Icon(Icons.auto_fix_high),
                label: const Text('Kartları Uzman Maya Çeksin'),
                onPressed: () {
                  HapticFeedback.mediumImpact();
                  while(_selectedCardIndices.length < maxCards) {
                     int randomIndex = Random().nextInt(_totalCardsInDeck);
                     int cardId = _deckIndices[randomIndex];
                     if (!_selectedCardIndices.contains(cardId)) {
                        _selectedCardIndices.add(cardId);
                        _isFlipped.add(false);
                        _isReversed.add(_onlyUpright ? false : (Random().nextInt(10) < 3));
                     }
                  }
                  setState((){});
                },
                style: ElevatedButton.styleFrom(
                   backgroundColor: const Color(0xFF1E1428),
                   foregroundColor: const Color(0xFFE6C782),
                   side: const BorderSide(color: Color(0xFFE6C782), width: 1.5),
                   minimumSize: const Size(double.infinity, 50),
                   shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                ),
              ),
            ),
          const SizedBox(height: 15),
          if (_selectedCardIndices.length == maxCards)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: ElevatedButton(
                onPressed: () => setState(() => _currentStep = 2),
                style: ElevatedButton.styleFrom(
                   backgroundColor: const Color(0xFFE6C782),
                   foregroundColor: Colors.black,
                   minimumSize: const Size(double.infinity, 55),
                   shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                ),
                child: const Text('Açılımı Gör', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              ),
            ),
          const SizedBox(height: 60),
        ],
      ),
    );
  }
  // ADIM 3: SONUÇ VE YORUM EKRANI
  Widget _buildResultStep() {
    if (widget.type == ReadingType.katina) {
      return _buildKatinaResultStep();
    }
    return SingleChildScrollView(
      key: const ValueKey('step_result'),
      padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 20),
      child: Column(
        children: [
          _buildStepIndicator(2),
          const SizedBox(height: 30),
          // Seçilen Kartlar
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 15,
              runSpacing: 15,
              children: List.generate(_selectedCardIndices.length, (index) {
                int cardId = _selectedCardIndices[index];
                final card = widget.cards.firstWhere((c) => c['id'] == cardId);
                bool isReversed = _isReversed[index];
                
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Column(
                    children: [
                      GestureDetector(
                        onTap: () => setState(() {
                            _isFlipped[index] = true;
                        }),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 600),
                          transform: Matrix4.identity()
                            ..setEntry(3, 2, 0.001)
                            ..rotateY(_isFlipped[index] ? 0 : pi),
                          transformAlignment: Alignment.center,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(15),
                            child: Container(
                              width: 130,
                              height: 200,
                              decoration: BoxDecoration(
                                border: Border.all(color: const Color(0xFFE6C782).withAlpha(100), width: 1.5),
                                color: const Color(0xFF1E1428),
                                boxShadow: [
                                  BoxShadow(color: const Color(0xFFE6C782).withAlpha(30), blurRadius: 10, spreadRadius: 1)
                                ],
                              ),
                              child: _isFlipped[index] 
                                ? Transform.rotate(
                                    angle: isReversed ? pi : 0,
                                    child: Image.asset(card['image'], fit: BoxFit.cover, errorBuilder: (c,e,s) => const Center(child: Icon(Icons.star, color: Color(0xFFE6C782)))),
                                  )
                                : Image.asset('assets/images/card_back.png', fit: BoxFit.cover),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (_isFlipped[index])
                        Text(
                          "${card['name_tr']}${isReversed ? ' (Ters)' : ''}",
                          style: const TextStyle(color: Color(0xFFE6C782), fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                    ],
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 35),
          if (_isFlipped.every((f) => f)) ...[
             const SizedBox(height: 20),
             _buildInterpretationsList(),
             const SizedBox(height: 40),
             _buildAIInterpretationSection(),
             const SizedBox(height: 50),
          ] else
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Text("Yorumu okumak için kartların üzerine dokunup açın.", style: TextStyle(color: Colors.white54, fontStyle: FontStyle.italic)),
            ),
          const SizedBox(height: 30),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white.withAlpha(5),
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            ),
            child: const Text('Yeni Açılım Yap'),
          ),
          const SizedBox(height: 100),
        ],
      ),
    );
  }

  static const List<String> _katinaPositions = [
    'Genel Enerji',
    'Senin Duyguların',
    'Karşı Tarafın Duyguları',
    'Geçmiş',
    'Şu An',
    'Yakın Gelecek',
    'Sorun / Engel',
    'Dış Etkiler',
    'Tavsiye',
    'Sonuç',
  ];

  Widget _buildKatinaCard(int posIndex) {
    if (posIndex >= _selectedCardIndices.length) { return const SizedBox(); }
    int cardId = _selectedCardIndices[posIndex];
    final card = widget.cards.firstWhere((c) => c['id'] == cardId);
    bool isReversed = _isReversed[posIndex];
    bool flipped = _isFlipped[posIndex];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Pozisyon etiketi
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: const Color(0xFFCFB53B).withAlpha(25),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            _katinaPositions[posIndex],
            style: const TextStyle(color: Color(0xFFCFB53B), fontSize: 9, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 5),
        // Kart görseli
        GestureDetector(
          onTap: () => setState(() {
            for (int i = 0; i < _isFlipped.length; i++) { _isFlipped[i] = true; }
          }),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 600),
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateY(flipped ? 0 : pi),
            transformAlignment: Alignment.center,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: 70,
                height: 108,
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFFE6C782).withAlpha(100), width: 1),
                  color: const Color(0xFF1E1428),
                ),
                child: flipped
                  ? Transform.rotate(
                      angle: isReversed ? pi : 0,
                      child: Image.asset(card['image'], fit: BoxFit.cover, errorBuilder: (c,e,s) => const Center(child: Icon(Icons.star, color: Color(0xFFE6C782), size: 18))),
                    )
                  : Image.asset('assets/images/card_back.png', fit: BoxFit.cover),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        if (flipped)
          SizedBox(
            width: 80,
            child: Text(
              "${card['name_tr']}${isReversed ? '\n(Ters)' : ''}",
              style: const TextStyle(color: Color(0xFFE6C782), fontWeight: FontWeight.bold, fontSize: 9),
              textAlign: TextAlign.center,
            ),
          ),
      ],
    );
  }

  Widget _buildKatinaResultStep() {
    return SingleChildScrollView(
      key: const ValueKey('step_katina_result'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 20),
      child: Column(
        children: [
          _buildStepIndicator(2),
          const SizedBox(height: 15),
          const Text('KATİNA AÇILIMI', style: TextStyle(color: Color(0xFFCFB53B), fontWeight: FontWeight.bold, fontSize: 18, letterSpacing: 2)),
          const SizedBox(height: 20),
          // Piramit / Elmas dizilim
          // Satır 1: 1 kart
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [_buildKatinaCard(0)]),
          const SizedBox(height: 8),
          // Satır 2: 2 kart
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [_buildKatinaCard(1), const SizedBox(width: 15), _buildKatinaCard(2)]),
          const SizedBox(height: 8),
          // Satır 3: 3 kart
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [_buildKatinaCard(3), const SizedBox(width: 10), _buildKatinaCard(4), const SizedBox(width: 10), _buildKatinaCard(5)]),
          const SizedBox(height: 8),
          // Satır 4: 2 kart
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [_buildKatinaCard(6), const SizedBox(width: 15), _buildKatinaCard(7)]),
          const SizedBox(height: 8),
          // Satır 5: 1 kart
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [_buildKatinaCard(8)]),
          const SizedBox(height: 8),
          // Satır 6: 1 kart (Sonuç)
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [_buildKatinaCard(9)]),
          const SizedBox(height: 30),

          if (_isFlipped.every((f) => f)) ...[
             const SizedBox(height: 10),
             _buildAIInterpretationSection(),
             const SizedBox(height: 50),
          ] else
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Text("Kartları açmak için herhangi birine dokun.", style: TextStyle(color: Colors.white54, fontStyle: FontStyle.italic)),
            ),
          const SizedBox(height: 30),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white.withAlpha(5),
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            ),
            child: const Text('Yeni Açılım Yap'),
          ),
          const SizedBox(height: 100),
        ],
      ),
    );
  }

  Widget _buildInterpretationsList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List.generate(_selectedCardIndices.length, (index) {
        int cardId = _selectedCardIndices[index];
        final card = widget.cards.firstWhere((c) => c['id'] == cardId);
        bool isRev = _isReversed[index];
        String meaning = isRev ? card['meaning_reversed'] : card['meaning_upright'];

        return Container(
          margin: const EdgeInsets.only(bottom: 25),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(5),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 35, height: 35,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFFE6C782).withAlpha(40)),
                    child: Center(child: Text("${index + 1}", style: const TextStyle(color: Color(0xFFE6C782), fontWeight: FontWeight.bold))),
                  ),
                  const SizedBox(width: 15),
                  Text(card['name_tr'], style: const TextStyle(color: Color(0xFFE6C782), fontSize: 18, fontWeight: FontWeight.bold)),
                  if (isRev) const Text(" (Ters)", style: TextStyle(color: Colors.white38, fontSize: 13)),
                ],
              ),
              const SizedBox(height: 15),
              Text(meaning, style: const TextStyle(color: Colors.white, height: 1.6, fontSize: 15)),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildAIInterpretationSection() {
    return Column(
      children: [
        if (!_showAIInterpretation)
          GestureDetector(
            onTap: () {
               setState(() {
                 _showAIInterpretation = true;
                 _generateFinalReading();
               });
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(25),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: const LinearGradient(
                  colors: [Color(0xFF2D1E40), Color(0xFF1E1428)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                border: Border.all(color: const Color(0xFFCFB53B).withAlpha(50)),
                boxShadow: [BoxShadow(color: const Color(0xFFCFB53B).withAlpha(20), blurRadius: 20, spreadRadius: 2)]
              ),
              child: Column(
                children: [
                  const Icon(Icons.auto_awesome, color: Color(0xFFCFB53B), size: 40),
                  const SizedBox(height: 15),
                  const Text(
                    "BÜTÜNSEL ANALİZ", 
                    style: TextStyle(color: Color(0xFFCFB53B), fontWeight: FontWeight.bold, letterSpacing: 2, fontSize: 16)
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    "Kartların birbirleriyle olan etkileşimini ve senin sorunla olan derin bağını analiz etmek için dokun.",
                    style: TextStyle(color: Colors.white54, fontSize: 12, height: 1.5),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFCFB53B).withAlpha(30),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text("Analizi Başlat", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          ),
        
        if (_showAIInterpretation)
          Container(
            padding: const EdgeInsets.all(25),
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(5),
              borderRadius: BorderRadius.circular(25),
              border: Border.all(color: const Color(0xFFCFB53B).withAlpha(30)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.auto_awesome, color: Color(0xFFCFB53B), size: 20),
                    SizedBox(width: 12),
                    Text("DERİN YORUM", style: TextStyle(color: Color(0xFFCFB53B), fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                  ],
                ),
                const SizedBox(height: 20),
                if (_isInterpreting)
                  const Center(child: CircularProgressIndicator(color: Color(0xFFCFB53B)))
                else
                  Text(
                    _generatedInterpretation,
                    style: const TextStyle(color: Colors.white, fontSize: 16, height: 1.8),
                  ),
                const SizedBox(height: 30),
                _ConsultExpertSection(
                  question: _questionController.text,
                  selectedCards: _selectedCardIndices.map((id) => widget.cards.firstWhere((c) => c['id'] == id)).toList()
                ),
              ],
            ),
          ),
      ],
    );
  }

  void _generateFinalReading() {
    setState(() => _isInterpreting = true);
    
    Future.delayed(const Duration(seconds: 2), () {
      if (!mounted) return;
      
      final rand = Random();

      if (widget.type == ReadingType.katina) {
        _generateKatinaReading(rand);
        return;
      }

      final intros = [
        "Kartların enerjisini sorunda topladığımda,",
        "Bu açılım senin için çok şey fısıldıyor.",
        "Evren bugün sana rehberlik etmek için burada.",
        "Seçtiğin kartlar arasındaki o görünmez bağ şunu söylüyor:",
        "Ruhunun derinliklerinden gelen bu soru için kartlar şöyle diyor;"
      ];
      
      String reading = "${intros[rand.nextInt(intros.length)]}\n\n";

      if (!_noQuestion) {
        String nameStr = _userName.isNotEmpty ? "$_userName, " : "";
        reading += "$nameStr\"${_questionController.text}\" merakın evrende bir karşılık buldu. İşte kartların senin için ördüğü o gizemli yol:\n\n";
      }

      // Tip Spesifik Yorumlar
      if (widget.type == ReadingType.timing) {
         final timings = ["Çok yakın, bir ay içinde.", "Yaz aylarında enerjiler seninle.", "Biraz daha sabır, meyveler olgunlaşıyor.", "Beklediğin gün, beklemediğin bir anda gelecek."];
         reading += "⏳ **Zamanlama Analizi:** ${timings[rand.nextInt(timings.length)]}\n\n";
      } else if (widget.type == ReadingType.yesNo) {
         final answers = ["Evet, kartlar seni destekliyor.", "Şimdilik hayır, daha vakti var.", "Belki, fakat senin çaban belirleyici olacak.", "Kararsız bir enerji var, iç sesini dinle."];
         reading += "🎯 **Net Cevap:** ${answers[rand.nextInt(answers.length)]}\n\n";
      }

      reading += "🔮 **Genel Sentez:**\n";
      reading += _getSynthesizedText();

      setState(() {
        _generatedInterpretation = reading;
        _isInterpreting = false;
      });
      // Açılımı geçmişe kaydet
      _saveReadingToHistory();
    });
  }

  void _generateKatinaReading(Random rand) {
    String reading = "";
    String nameStr = _userName.isNotEmpty ? _userName : "Gezgin";

    if (!_noQuestion) {
      reading += "$nameStr, \"${_questionController.text}\" sorunun etrafında 10 kartın enerjisini topladım. İşte Katina Açılımının sana fısıldadıkları:\n\n";
    } else {
      reading += "$nameStr, senin için açılan bu 10 kartlık Katina Açılımı çok derin mesajlar taşıyor. İşte kartların sana söyledikleri:\n\n";
    }

    String qLower = _questionController.text.toLowerCase();
    bool isLove = widget.type == ReadingType.love || qLower.contains("aşk") || qLower.contains("sev") || qLower.contains("ilişki") || qLower.contains("evlen");
    bool isCareer = qLower.contains("para") || qLower.contains("iş") || qLower.contains("kariyer") || qLower.contains("maddi");

    for (int i = 0; i < _selectedCardIndices.length && i < 10; i++) {
      int cardId = _selectedCardIndices[i];
      final card = widget.cards.firstWhere((c) => c['id'] == cardId);
      String cardName = card['name_tr'];
      bool isRev = _isReversed[i];
      String meaning = isRev ? (card['meaning_reversed'] ?? '') : (card['meaning_upright'] ?? '');
      String posLabel = _katinaPositions[i];
      String suit = _getCardSuit(cardName);

      reading += "✨ **$posLabel — $cardName${isRev ? ' (Ters)' : ''}**\n";
      reading += _getKatinaPositionText(i, suit, isRev, isLove, isCareer, meaning, rand);
      reading += "\n\n";
    }

    // Final sentez
    reading += "🔮 **Genel Değerlendirme:**\n";
    if (isLove) {
      reading += "Bu 10 kartlık açılım, ilişkinin ve duygusal dünyanın derinliklerine indiğinde, geçmişten gelen kalıpların farkına varman ve geleceğe daha bilinçli adımlar atman gerektiğini gösteriyor. Kalbinin sesini dinlediğin sürece doğru yolda olacaksın.";
    } else if (isCareer) {
      reading += "Kariyer ve maddi dünyandaki bu 10 kartlık derin analiz, stratejik düşünmenin ve sabırlı olmanın seni hedefe ulaştıracağını ortaya koyuyor. Engellerin farkında ol ama cesaretini kaybetme.";
    } else {
      reading += "Bu kapsamlı Katina Açılımı, hayatının birçok boyutuna ışık tutuyor. Geçmişten gelen dersler, şu anki enerjin ve gelecekte seni bekleyen fırsatlar bir bütün olarak değerlendirildiğinde, doğru zamanda doğru adımları atacak güce sahip olduğun açıkça görülüyor.";
    }

    setState(() {
      _generatedInterpretation = reading;
      _isInterpreting = false;
    });
    _saveReadingToHistory();
  }

  String _getKatinaPositionText(int pos, String suit, bool isRev, bool isLove, bool isCareer, String meaning, Random rand) {
    // Her pozisyon için bağlamsala uygun yorum
    final Map<int, Map<String, List<String>>> texts = {
      0: { // Genel Enerji
        'love': ["Şu anki genel enerji, duygusal bir yoğunluğa işaret ediyor. $meaning Bu dönemde kalbinin rehberliğine güvenmelisin.", "İlişkinin genel atmosferi oldukça dikkat çekici. $meaning Evren sana duygusal bir mesaj gönderiyor."],
        'career': ["Genel enerji, iş hayatında hareketli bir dönemin habercisi. $meaning Fırsatlara açık ol.", "Kariyerindeki genel atmosfer şunu söylüyor: $meaning Stratejik düşünme zamanı."],
        'general': ["Hayatının genel enerjisi şu an çok anlamlı bir noktada. $meaning Bu enerjiyi doğru yönlendir.", "Genel durumun hakkında kartlar şunu fısıldıyor: $meaning Dengeyi koru."],
      },
      1: { // Senin Duyguların
        'love': ["Senin iç dünyan ve hissettiklerin çok net: $meaning Duygularını bastırma, onları kabul et.", "Kalbinin derinliklerinde taşıdığın o his gerçek. $meaning Kendine karşı dürüst ol."],
        'career': ["İş hayatına dair hissettiklerin önemli: $meaning Bu duygular seni doğru kararlara yönlendirebilir.", "Kariyerinle ilgili iç sesin sana bir şeyler söylüyor: $meaning Sezgilerini dinle."],
        'general': ["İç dünyan ve duyguların şu an yoğun bir dönemden geçiyor. $meaning Kendine zaman ayır.", "Hissettiklerin çok değerli: $meaning Duygusal zekânı kullan."],
      },
      2: { // Karşı Tarafın Duyguları
        'love': ["Karşı tarafın sana dair hisleri ilginç bir tablo çiziyor: $meaning Bu bilgi sana yol gösterici olabilir.", "Sevdiğin kişinin iç dünyasında şunlar yaşanıyor: $meaning Empati kurmayı unutma."],
        'career': ["İş ortamındaki diğer kişilerin sana bakışı: $meaning Çevrenden gelen enerjinin farkında ol.", "Meslektaşlarının veya patronunun tutumu: $meaning Bu dinamiği anlamak avantajına olacak."],
        'general': ["Çevrende seni etkileyen kişilerin enerjisi: $meaning Bu farkındalık sana güç verecek.", "Diğer insanların sana yansıttığı enerji önemli: $meaning Sınırlarını koru."],
      },
      3: { // Geçmiş
        'love': ["Geçmişte yaşanan duygusal deneyimler bugünü etkiliyor: $meaning Eski yaraları iyileştirme zamanı.", "Önceki ilişkilerden gelen kalıplar hâlâ seni etkiliyor: $meaning Geçmişi bırak, şimdiye odaklan."],
        'career': ["Kariyer geçmişindeki deneyimler bugünkü pozisyonunu şekillendirdi: $meaning Bu derslerden faydalanmalısın.", "Geçmişteki kararların seni buraya getirdi: $meaning Öğrendiğin her şey değerli."],
        'general': ["Geçmişten gelen enerji ve deneyimler hâlâ etkisini sürdürüyor: $meaning Bu mirası bilinçli kullan.", "Arkanda bıraktığın şeyler seni daha güçlü kıldı: $meaning Yapılmış olanı kabul et ve ileri bak."],
      },
      4: { // Şu An
        'love': ["Şu anki duygusal durumun oldukça belirleyici: $meaning Bu an, geleceği şekillendirecek kırılma noktası.", "İlişkinde tam da şu anda yaşanan enerji: $meaning Bugünkü seçimlerin yarını yazıyor."],
        'career': ["Kariyerinde şu an bulunduğun nokta kritik: $meaning Bu fırsatı değerlendir.", "İş hayatında bugünkü enerjin: $meaning Doğru adımı atma zamanı."],
        'general': ["Şu anki enerjin ve konumun çok önemli: $meaning Bu ana odaklan, gücünü buradan al.", "Tam da bu an, senin için dönüştürücü bir güç taşıyor: $meaning Farkında ol."],
      },
      5: { // Yakın Gelecek
        'love': ["Yakın gelecekte duygusal hayatında hareketli günler seni bekliyor: $meaning Hazırlıklı ol.", "Aşk hayatında çok yakında bir değişim kapıda: $meaning Kalbini açık tut."],
        'career': ["Yakın gelecekte kariyerinde önemli gelişmeler olacak: $meaning Bu fırsatları kaçırma.", "İş dünyasında çok yakında bir dönüm noktası: $meaning Hazır ol."],
        'general': ["Yakın gelecekte hayatında önemli değişiklikler olabilir: $meaning Esnek ol ve akışa güven.", "Önündeki günler ilginç sürprizler barındırıyor: $meaning Açık fikirli ol."],
      },
      6: { // Sorun / Engel
        'love': ["İlişkindeki temel engel şu anda şu: $meaning Bu engeli aşmak için önce onu kabul etmelisin.", "Duygusal hayatındaki en büyük sorun: $meaning Bunun üstesinden gelmek mümkün, ama farkındalık şart."],
        'career': ["Kariyerindeki en büyük engel: $meaning Bu sorunu çözmeden ilerlemen zorlaşabilir.", "İş hayatında seni tıkayan şey: $meaning Cesaretle yüzleş ve çözüm bul."],
        'general': ["Önündeki en büyük engel şu anda: $meaning Bu engeli fırsata dönüştürebilirsin.", "Seni zorlayan asıl mesele: $meaning Çözüm senin elinde, farkına var."],
      },
      7: { // Dış Etkiler
        'love': ["Aile, arkadaşlar veya çevrendeki üçüncü kişilerin ilişkine etkisi: $meaning Bu dış baskılardan bağımsız kararlar vermeye çalış.", "Çevrenden gelen baskı ve etkiler duygusal dünyanda iz bırakıyor: $meaning Kendi sınırlarını belirle."],
        'career': ["İş çevresi, meslektaşlar veya piyasa koşulları seni etkiliyor: $meaning Bu dış faktörleri kontrol edemezsin ama tepkilerini kontrol edebilirsin.", "Dışarıdan gelen kariyer baskıları: $meaning Odağını kaybetme."],
        'general': ["Çevrenden gelen etkiler hayatını şekillendiriyor: $meaning Kimlerin enerjisini aldığına dikkat et.", "Dış dünyadan gelen baskılar ve etkiler: $meaning Kendi yolunu çizme cesaretini göster."],
      },
      8: { // Tavsiye
        'love': ["Kartların sana duygusal tavsiyesi: $meaning Bu öğüdü ciddiye al, kalbin sana teşekkür edecek.", "İlişkin için en önemli rehberlik: $meaning Bu bilgeliği uygularsan çok şey değişecek."],
        'career': ["Kariyer için kartların tavsiyesi: $meaning Bu stratejiyi uygula ve sonuçları gör.", "İş hayatın için en önemli öğüt: $meaning Bu yönergeyi takip et."],
        'general': ["Kartların sana en önemli tavsiyesi: $meaning Bu rehberliği günlük hayatına uygula.", "Evrenin sana mesajı: $meaning Bu bilgeliği içselleştir."],
      },
      9: { // Sonuç
        'love': ["Sonuç olarak, duygusal yolculuğun şu noktaya evriliyor: $meaning Sevgi ve sabırla her şey mümkün.", "Aşk hikâyenin vardığı nokta: $meaning Bu sonuca güvenebilirsin, ama kendi çabanı da koy."],
        'career': ["Kariyer yolculuğunun ulaşacağı sonuç: $meaning Bu hedefe doğru kararlılıkla ilerle.", "İş hayatının varacağı nokta: $meaning Sabır ve strateji seni oraya götürecek."],
        'general': ["Her şeyin sonunda varacağı nokta: $meaning Güven ve inançla yoluna devam et.", "Bu yolculuğun nihai sonucu: $meaning Kendi gücüne inan."],
      },
    };

    String category = isLove ? 'love' : (isCareer ? 'career' : 'general');
    List<String> options = texts[pos]?[category] ?? [meaning];
    return options[rand.nextInt(options.length)];
  }

  String _getSynthesizedText() {
    final rand = Random();
    final connectors = [
      "Bu enerji fısıldıyor ki;",
      "Gördüğüm şu ki;",
      "Kartın özündeki mesaj şudur:",
      "Bu sembolün senin hayatındaki yankısı:",
      "Sanki evren burada şunu demek istiyor:",
      "Hissedilen o yoğunluk gösteriyor ki;"
    ];
    
    int cardId = _selectedCardIndices.first;
    final card = widget.cards.firstWhere((c) => c['id'] == cardId);
    String name = card['name_tr'];
    String suit = _getCardSuit(name);
    bool isRev = _isReversed.first;

    String result = "${connectors[rand.nextInt(connectors.length)]} ";
    
    String qLower = _questionController.text.toLowerCase();
    bool isLove = widget.type == ReadingType.love || qLower.contains("aşk") || qLower.contains("sev") || qLower.contains("ilişki") || qLower.contains("evlen");
    bool isCareer = qLower.contains("para") || qLower.contains("iş") || qLower.contains("kariyer") || qLower.contains("maddi") || qLower.contains("zengin");

    if (isLove) {
       if (suit == "Kupa") { result += "Duygusal bağların ve sezgilerin güçleniyor, kalbini sevgiye tamamen açmalısın."; }
       else if (suit == "Asa") { result += "Partnerliklerde veya yeni başlangıçlarda tutku ve heyecan enerjisi hakim."; }
       else if (suit == "Tılsım") { result += "Söz konusu aşk olduğunda, kartlar sana güvenin, sadakatin ve sağlam temellerin önemini işaret ediyor. Ayakları yere basan, somut ve kalıcı bir sevgi enerjisi var."; }
       else if (suit == "Hava") { result += "İlişkinde iletişimsizlikleri aşmalı, yanlış anlamalara karşı zihinsel netlikle ilerlemelisin."; }
       else { result += isRev ? "Geçmişin yüklerinden kurtulmadan kalbinde yeni güzelliklere yer açman zor görünüyor." : "Aşk hayatında kadersel ve oldukça köklü bir dönüm noktasına ilerliyorsun."; }
    } else if (isCareer) {
       if (suit == "Kupa") { result += "İş hayatında sadece mantıkla değil, insan ilişkilerinde kurduğun empatik bağlarla başarıyı yakalayacaksın."; }
       else if (suit == "Asa") { result += "Kariyerinde yaratıcılığını konuşturma zamanı. Yeni projelere cesaretle atıl."; }
       else if (suit == "Tılsım") { result += "Maddi dünyanda ektiğin tohumlar meyve vermeye çok yakın. Çabalarının finansal karşılığını fazlasıyla alacaksın."; }
       else if (suit == "Hava") { result += "Zihinsel stratejilerin ve keskin, mantıklı kararların sana iş dünyasında büyük avantaj sağlayacak."; }
       else { result += isRev ? "Finansal kararlarında aceleci olma, elindekini korumak şimdilik büyümeden daha önemli." : "Kariyerinde veya maddi arenada çok büyük, güçlü bir sıçrama noktasına geldin."; }
    } else {
       // Genel Yorum
       if (suit == "Kupa") { result += "Duygusal derinliğinin ve sezgilerinin rehberliğine güvenmen gereken bir dönemdesin."; }
       else if (suit == "Asa") { result += "İçindeki o yaratıcı ateş ve tutku seni yeni maceralara, başlangıçlara sürüklüyor."; }
       else if (suit == "Tılsım") { result += "Hayatında somut, maddi ve güven verici gelişmelerin temeli atılıyor. Emek vermekten vazgeçme."; }
       else if (suit == "Hava") { result += "Zihinsel stratejilerin, iletişim becerilerinin ve fikirlerinin sana kazandıracağı bir evredesin."; }
       else { result += isRev ? "Stratejik bir geri çekilme, şu an yapacağın büyük bir hamleden daha kıymetli olabilir." : "Başarı ve büyük dönüşüm için gerekli olan o kıvılcım tam da şu an senin içinde."; }
    }

    result += " Hayatındaki o dengeyi kurduğunda tüm kapılar sana açılacak.";
    return result;
  }

  String _getCardSuit(String name) {
    if (name.contains("Kupa")) return "Kupa";
    if (name.contains("Asa")) return "Asa";
    if (name.contains("Tılsım")) return "Tılsım";
    if (name.contains("Kılıç")) return "Hava";
    return "Major";
  }

  Widget _buildStepIndicator(int step) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(3, (index) => Container(
        margin: const EdgeInsets.symmetric(horizontal: 5),
        width: 10, height: 10,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: index <= step ? const Color(0xFFE6C782) : Colors.white12,
        ),
      )),
    );
  }

  Widget _buildInfoCard(String text) {
     return Container(
       padding: const EdgeInsets.all(15),
       decoration: BoxDecoration(color: const Color(0xFFE6C782).withAlpha(15), borderRadius: BorderRadius.circular(12)),
       child: Row(
         children: [
           const Icon(Icons.info_outline, color: Color(0xFFE6C782), size: 20),
           const SizedBox(width: 12),
           Expanded(child: Text(text, style: const TextStyle(color: Colors.white54, fontSize: 13))),
         ],
       ),
     );
  }

  Widget _buildToggles() {
    return Column(
      children: [
        SwitchListTile(
          value: _noQuestion,
          onChanged: (v) => setState(() => _noQuestion = v),
          title: const Text("Sorunsuz Kart Çekmek İstiyorum", style: TextStyle(fontSize: 14)),
          activeColor: const Color(0xFFE6C782),
          dense: true,
        ),
        SwitchListTile(
          value: _onlyUpright,
          onChanged: (v) => setState(() => _onlyUpright = v),
          title: const Text("Sadece Düz Kartlar Gelsin", style: TextStyle(fontSize: 14)),
          activeColor: const Color(0xFFE6C782),
          dense: true,
        ),
      ],
    );
  }
}
class _ConsultExpertSection extends StatelessWidget {
  final String question;
  final List<dynamic> selectedCards;

  const _ConsultExpertSection({required this.question, required this.selectedCards});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 30),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFCFB53B).withAlpha(15),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFCFB53B).withAlpha(40)),
      ),
      child: Column(
        children: [
          const Text(
            "Aklına takılan başka sorular mı var?",
            style: TextStyle(color: Color(0xFFCFB53B), fontWeight: FontWeight.bold, fontSize: 13),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          const Text(
            "AI'ın bu genel yorumu sana rehberlik etmek için bir başlangıçtır. Ancak gerçek bir uzman, senin özel enerjinle bu kartları çok daha derin ve kişisel bir şekilde yorumlayabilir.",
            style: TextStyle(color: Colors.white60, fontSize: 12, height: 1.5),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (c) => _PaywallPage(question: question, selectedCards: selectedCards)));
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFCFB53B),
              foregroundColor: Colors.black,
              minimumSize: const Size(double.infinity, 45),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.chat_bubble_outline, size: 18),
                SizedBox(width: 10),
                Text("Uzman Maya'ya Sor", style: TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PaywallPage extends StatefulWidget {
  final String question;
  final List<dynamic> selectedCards;
  const _PaywallPage({required this.question, required this.selectedCards});

  @override
  State<_PaywallPage> createState() => _PaywallPageState();
}

class _PaywallPageState extends State<_PaywallPage> {
  final InAppPurchase _iap = InAppPurchase.instance;
  // ignore: unused_field
  bool _isAvailable = false;
  // ignore: unused_field
  List<ProductDetails> _products = [];
  bool _loading = true;
  StreamSubscription<List<PurchaseDetails>>? _subscription;
  // Erken kuş indirimi için:
  Timer? _countdownTimer;
  Duration _remainingTime = const Duration(hours: 24);

  @override
  void initState() {
    super.initState();
    _initIAP();
    _startCountdown();
  }

  void _startCountdown() async {
     final prefs = await SharedPreferences.getInstance();
     String? installDateStr = prefs.getString('install_date');
     DateTime installDate;
     if (installDateStr == null) {
        installDate = DateTime.now();
        await prefs.setString('install_date', installDate.toIso8601String());
     } else {
        installDate = DateTime.parse(installDateStr);
     }

     DateTime discountEnd = installDate.add(const Duration(days: 15));
     _updateRemaining(discountEnd);

     _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        _updateRemaining(discountEnd);
     });
  }

  void _updateRemaining(DateTime end) {
      final now = DateTime.now();
      if (now.isAfter(end)) {
         if (mounted) setState(() => _remainingTime = Duration.zero);
         _countdownTimer?.cancel();
      } else {
         if (mounted) setState(() => _remainingTime = end.difference(now));
      }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _countdownTimer?.cancel();
    super.dispose();
  }

  Future<void> _initIAP() async {
    final bool available = await _iap.isAvailable();
    if (mounted) setState(() => _isAvailable = available);

    if (available) {
      const Set<String> ids = {'com.mysticmaya.1month_v2', 'com.mysticmaya.3months_v2'};
      final ProductDetailsResponse response = await _iap.queryProductDetails(ids);
      if (mounted) {
        setState(() {
          _products = response.productDetails;
          _loading = false;
        });
      }
    } else {
       if (mounted) setState(() => _loading = false);
    }

    final Stream<List<PurchaseDetails>> purchaseUpdated = _iap.purchaseStream;
    _subscription = purchaseUpdated.listen((purchaseDetailsList) {
      _handlePurchaseUpdates(purchaseDetailsList);
    }, onDone: () => _subscription?.cancel(), onError: (error) => debugPrint("IAP Error: $error"));
  }

  void _handlePurchaseUpdates(List<PurchaseDetails> purchases) {
    for (var p in purchases) {
      if (p.status == PurchaseStatus.purchased || p.status == PurchaseStatus.restored) {
        if (p.pendingCompletePurchase) _iap.completePurchase(p);
        _onPurchaseSuccess();
      }
    }
  }

  void _onPurchaseSuccess() {
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (c) => ExpertChatPage(
      initialQuestion: widget.question,
      initialCards: widget.selectedCards.map((c) => {
        'name': c['name_tr'],
        'isReversed': false, // Basitleştirme için
      }).toList(),
    )));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0A18),
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildHeader(),
            Padding(
              padding: const EdgeInsets.all(25),
              child: Column(
                children: [
                  _buildIntro(),
                  const SizedBox(height: 30),
                  _buildBenefitItem(Icons.verified_user, "Birebir Uzman Yorumu", "AI değil, gerçek bir tarot uzmanının (Mistik Maya) özel yorumu."),
                  _buildBenefitItem(Icons.history_edu, "Detaylı Analiz", "Hayatındaki kilit noktaları açıklayan derinlemesine tespitler."),
                  _buildBenefitItem(Icons.chat_bubble, "Ek Soru Sorma Hakkı", "Seçtiğin açılım üzerine aklına takılan ek soruları yöneltebilirsin."),
                  const SizedBox(height: 35),
                  if (_loading) const CircularProgressIndicator()
                  else ...[
                    _buildPlanCard("1 AYLIK LİMİTSİZ", _remainingTime > Duration.zero ? "₺188 / ay" : "₺250 / ay", "15 Günlük Erken Kuş İndirimi!", isBest: true, isDiscounted: _remainingTime > Duration.zero),
                    if (_remainingTime > Duration.zero) _buildCountdownTimer(),
                    const SizedBox(height: 15),
                    _buildPlanCard("3 AYLIK LİMİTSİZ", "₺500 / 3 ay", "Kısa süreliğine avantajlı fiyat."),
                  ],
                  const SizedBox(height: 40),
                  _buildReviewsSection(),
                  const SizedBox(height: 40),
                  _buildFooterLinks(),
                  const SizedBox(height: 50),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Stack(
      children: [
        Container(
          height: 250,
          width: double.infinity,
          decoration: const BoxDecoration(
            image: DecorationImage(image: AssetImage('assets/images/paywall_bg.jpg'), fit: BoxFit.cover, colorFilter: ColorFilter.mode(Colors.black54, BlendMode.darken)),
          ),
        ),
        Positioned(
          top: 50, left: 15,
          child: IconButton(icon: const Icon(Icons.close, color: Colors.white), onPressed: () => Navigator.pop(context)),
        ),
        Positioned(
          bottom: 30, left: 25, right: 25,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: const Color(0xFFCFB53B), borderRadius: BorderRadius.circular(5)),
                child: const Text("SINIRSIZ ERİŞİM", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 10)),
              ),
              const SizedBox(height: 10),
              const Text("Kaderinin Kapılarını Arala", style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCountdownTimer() {
     String twoDigits(int n) => n.toString().padLeft(2, "0");
     final days = _remainingTime.inDays;
     final hours = twoDigits(_remainingTime.inHours.remainder(24));
     final min = twoDigits(_remainingTime.inMinutes.remainder(60));
     final sec = twoDigits(_remainingTime.inSeconds.remainder(60));

     return Container(
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 15),
        decoration: BoxDecoration(color: Colors.white.withAlpha(5), borderRadius: BorderRadius.circular(10)),
        child: Row(
           mainAxisSize: MainAxisSize.min,
           children: [
              const Icon(Icons.timer_outlined, color: Color(0xFFCFB53B), size: 14),
              const SizedBox(width: 8),
              Text("İndirim için kalan: $days gün $hours:$min:$sec", style: const TextStyle(color: Colors.white54, fontSize: 12)),
           ],
        ),
     );
  }

  Widget _buildIntro() {
     return const Column(
       children: [
         Text(
           "Mistik Maya ile Birebir Rehberlik", 
           textAlign: TextAlign.center,
           style: TextStyle(color: Color(0xFFCFB53B), fontSize: 18, fontWeight: FontWeight.bold)
         ),
         SizedBox(height: 10),
         Text(
           "Kaderinin dönüm noktalarını keşfetmek ve sorularına en doğru yanıtları almak için Uzman görüşüne başvur.",
           textAlign: TextAlign.center,
           style: TextStyle(color: Colors.white38, fontSize: 13, height: 1.5),
         ),
       ],
     );
  }

  Widget _buildBenefitItem(IconData icon, String title, String desc) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFFCFB53B), size: 24),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 3),
                Text(desc, style: const TextStyle(color: Colors.white38, fontSize: 12, height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }
  Widget _buildPlanCard(String title, String price, String subtitle, {bool isBest = false, bool isDiscounted = false}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1428),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isBest ? const Color(0xFFCFB53B) : Colors.white10, width: isBest ? 2 : 1),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isBest) ...[
                   Container(
                     padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                     decoration: BoxDecoration(color: const Color(0xFFCFB53B).withAlpha(40), borderRadius: BorderRadius.circular(5)),
                     child: const Text("EN ÇOK TERCİH EDİLEN", style: TextStyle(color: Color(0xFFCFB53B), fontWeight: FontWeight.bold, fontSize: 10)),
                   ),
                   const SizedBox(height: 10),
                ],
                Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 5),
                Text(subtitle, style: isDiscounted ? const TextStyle(color: Color(0xFF01875f), fontSize: 13, fontWeight: FontWeight.bold) : const TextStyle(color: Colors.white38, fontSize: 12)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (isDiscounted) ...[
                 const Text("₺250", style: TextStyle(color: Colors.white24, fontSize: 14, decoration: TextDecoration.lineThrough)),
                 const SizedBox(height: 2),
              ],
              Text(price, style: const TextStyle(color: Color(0xFFCFB53B), fontWeight: FontWeight.bold, fontSize: 20)),
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: () => _onPurchaseSuccess(), // Simüle satın alım
                style: ElevatedButton.styleFrom(
                  backgroundColor: isBest ? const Color(0xFFCFB53B) : const Color(0xFF0F0A18),
                  foregroundColor: isBest ? Colors.black : const Color(0xFFCFB53B),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  elevation: 0,
                ),
                child: const Text("Seç", style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReviewsSection() {
     return Column(
       crossAxisAlignment: CrossAxisAlignment.start,
       children: [
          const Text("Kullanıcı Yorumları", style: TextStyle(color: Colors.white70, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),
          _reviewItem("Elif D.", "Mistik Maya'nın yorumu gerçekten çok etkileyiciydi. Kartların bu kadar nokta atışı yapacağını düşünmemiştim.", 5),
          _reviewItem("Caner K.", "İlişkimizdeki sorunları tek tek bildi, herkese tavsiye ederim.", 5),
          _reviewItem("Melisa T.", "Olaylara bakış açımı değiştirdi, çok teşekkürler.", 4),
       ],
     );
  }

  Widget _buildFooterLinks() {
     return Center(
       child: Column(
         children: [
           const Text("Aboneliği dilediğiniz zaman Google Play market ayarlarınızdan iptal edebilirsiniz.", style: TextStyle(color: Colors.white12, fontSize: 10), textAlign: TextAlign.center),
           const SizedBox(height: 20),
           Row(
             mainAxisAlignment: MainAxisAlignment.center,
             children: [
               _footerBtn("Gizlilik Politikası"),
               const Text("  |  ", style: TextStyle(color: Colors.white12)),
               _footerBtn("Kullanım Şartları"),
               const Text("  |  ", style: TextStyle(color: Colors.white12)),
               _footerBtn("Satın Alımları Geri Yükle"),
             ],
           ),
         ],
       ),
     );
  }

  Widget _footerBtn(String text) {
     return GestureDetector(
       onTap: () {},
       child: Text(text, style: const TextStyle(color: Colors.white38, fontSize: 11, decoration: TextDecoration.underline)),
     );
  }

  Widget _reviewItem(String user, String review, int stars) {
     return Padding(
       padding: const EdgeInsets.only(bottom: 20),
       child: Column(
         crossAxisAlignment: CrossAxisAlignment.start,
         children: [
           Row(children: List.generate(stars, (index) => const Icon(Icons.star, color: Color(0xFFCFB53B), size: 14))),
           const SizedBox(height: 8),
           Text(review, style: const TextStyle(color: Colors.white60, fontSize: 13, height: 1.5)),
           const SizedBox(height: 5),
           Text(user, style: const TextStyle(color: Colors.white24, fontSize: 11, fontWeight: FontWeight.bold)),
         ],
       ),
     );
  }
}

// ignore: unused_element
class _SimulatedGooglePlaySheet extends StatelessWidget {
  final String price;
  final VoidCallback onPurchaseSuccess;
  const _SimulatedGooglePlaySheet({required this.price, required this.onPurchaseSuccess});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(25, 10, 25, 30),
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Image.network('https://upload.wikimedia.org/wikipedia/commons/d/d7/Google_Play_Store_logo_2022.svg', width: 24, height: 24, errorBuilder: (c,e,s) => const Icon(Icons.shop, color: Colors.green)),
              const SizedBox(width: 12),
              const Text('Google Play', style: TextStyle(color: Colors.black54, fontWeight: FontWeight.bold, fontSize: 16)),
              const Spacer(),
              const Icon(Icons.close, color: Colors.black54),
            ],
          ),
          const Divider(height: 30),
          Row(
            children: [
              Container(
                width: 45, height: 45,
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), color: const Color(0xFF0F0A18)),
                child: const Icon(Icons.auto_awesome, color: Color(0xFFCFB53B)),
              ),
              const SizedBox(width: 15),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Premium Abonelik', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                    Text('Tarot Rehberi: Kaderini Gör', style: TextStyle(color: Colors.black54, fontSize: 12)),
                  ],
                ),
              ),
              Text(price, style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 25),
          const Text(
            'İstediğiniz zaman Ayarlar > Google Hesabınızdan iptal edebilirsiniz. Plan, iptal edilmediği sürece devam eder.',
            style: TextStyle(color: Colors.black45, fontSize: 11),
          ),
          const SizedBox(height: 25),
          ElevatedButton(
            onPressed: onPurchaseSuccess,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF01875f),
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
            ),
            child: const Text('Abone Ol', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}

class ExpertChatPage extends StatefulWidget {
  final String? initialQuestion;
  final List<Map<String, dynamic>>? initialCards;

  const ExpertChatPage({super.key, this.initialQuestion, this.initialCards});
  
  @override
  State<ExpertChatPage> createState() => _ExpertChatPageState();
}

class _ExpertChatPageState extends State<ExpertChatPage> {
  final TextEditingController _msgController = TextEditingController();
  final List<Map<String, dynamic>> _messages = [];
  String? _queryId;

  @override
  void initState() {
    super.initState();
    _initializeChat();
  }

  Future<void> _initializeChat() async {
    final prefs = await SharedPreferences.getInstance();
    String? userId = prefs.getString('user_id');
    if (userId == null) {
      userId = "user_${DateTime.now().millisecondsSinceEpoch}";
      await prefs.setString('user_id', userId);
    }

    // 1. ADIM: Karşılama mesajlarını ANINDA listeye ekleyelim ki kullanıcı beklemesin
    if (widget.initialQuestion != null || (widget.initialCards != null && widget.initialCards!.isNotEmpty)) {
      String autoMsg = "🔮 **Yeni Açılım Detayları:**\n\n";
      if (widget.initialQuestion != null) {
        autoMsg += "**Soru:** ${widget.initialQuestion}\n\n";
      }
      if (widget.initialCards != null) {
        autoMsg += "**Seçilen Kartlar:**\n";
        for (var card in widget.initialCards!) {
          String status = card['isReversed'] ? "(Ters)" : "(Düz)";
          autoMsg += "• ${card['name']} $status\n";
        }
      }
      
      _messages.add({
        'sender': 'Sistem (Açılım)',
        'message': autoMsg,
        'isMe': true,
        'timestamp': DateTime.now(),
      });
    }

    _messages.add({
      'sender': 'Mistik Maya',
      'message': 'Hoş geldin canım, sorunu ve seçtiğin kartları aldım. 🔮 En kısa sürede senin için detaylıca yorumlayıp burada paylaşacağım.\n\nBu sırada bana sürecinle ilgili biraz daha detay vermek ister misin? Neler yaşıyorsun, seni en çok ne düşündürüyor anlatabilirsin. Böylece kartlarını yorumlarken tüm noktaları birbirine çok daha güçlü bağlayabiliriz. Seni dinlemeye hazırım...',
      'isMe': false,
      'timestamp': DateTime.now(),
    });

    if (mounted) setState(() {});

    // 2. ADIM: Firebase kayıt işlemlerini arka planda (async) yapalım
    if (widget.initialQuestion != null || (widget.initialCards != null && widget.initialCards!.isNotEmpty)) {
      _saveInitialToFirebase(userId);
    }
  }

  Future<void> _saveInitialToFirebase(String userId) async {
    try {
      String autoMsg = "🔮 **Yeni Açılım Detayları:**\n\n";
      if (widget.initialQuestion != null) {
        autoMsg += "**Soru:** ${widget.initialQuestion}\n\n";
      }
      if (widget.initialCards != null) {
        autoMsg += "**Seçilen Kartlar:**\n";
        for (var card in widget.initialCards!) {
          String status = card['isReversed'] ? "(Ters)" : "(Düz)";
          autoMsg += "• ${card['name']} $status\n";
        }
      }

      final docRef = await FirebaseFirestore.instance.collection('expert_queries').add({
        'userId': userId,
        'question': widget.initialQuestion,
        'cards': widget.initialCards,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'lastMessage': autoMsg,
      });
      _queryId = docRef.id;

      await docRef.collection('messages').add({
        'sender': 'Sistem (Açılım)',
        'message': autoMsg,
        'isMe': true,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint("Firebase başlatma hatası: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0A18),
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Mistik Maya ile Canlı Sohbet', style: TextStyle(fontSize: 16)),
            Text('Yanıt süresi: En geç 24 saat içinde', style: TextStyle(fontSize: 10, color: Colors.green)),
          ],
        ),
        backgroundColor: const Color(0xFF1E1428),
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            width: double.infinity,
            color: Colors.white.withAlpha(5),
            child: const Text(
              'ℹ️ Sorunu ilettiğinde uzmanımız sesli veya yazılı olarak dönecektir.',
              style: TextStyle(color: Colors.white38, fontSize: 11),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(15),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final m = _messages[index];
                return _buildChatBubble(m['sender'], m['message'], m['isMe']);
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(15, 10, 15, 30),
            decoration: const BoxDecoration(
              color: Color(0xFF1E1428),
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Row(
              children: [
                const Icon(Icons.mic, color: Color(0xFFCFB53B)),
                const SizedBox(width: 15),
                Expanded(
                  child: TextField(
                    controller: _msgController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Net ve tek bir soru yaz...',
                      hintStyle: const TextStyle(color: Colors.white24),
                      filled: true,
                      fillColor: Colors.black26,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(25), borderSide: BorderSide.none),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send, color: Color(0xFFCFB53B)),
                  onPressed: () async {
                    if (_msgController.text.isNotEmpty) {
                      final String userMsg = _msgController.text;
                      
                      setState(() {
                        _messages.add({'sender': 'Kullanıcı', 'message': userMsg, 'isMe': true});
                        _msgController.clear();
                      });

                      if (_queryId != null) {
                        await FirebaseFirestore.instance.collection('expert_queries').doc(_queryId).collection('messages').add({
                          'sender': 'Kullanıcı',
                          'message': userMsg,
                          'isMe': true,
                          'timestamp': FieldValue.serverTimestamp(),
                        });
                        await FirebaseFirestore.instance.collection('expert_queries').doc(_queryId).update({
                          'lastMessage': userMsg,
                        });
                      }

                      final String phoneNumber = "905388712607";
                      String fullMessage = "🔮 *Yeni Tarot Başvurusu*\n\n";
                      if (widget.initialQuestion != null) {
                        fullMessage += "💭 *Soru:* ${widget.initialQuestion}\n\n";
                      }
                      if (widget.initialCards != null && widget.initialCards!.isNotEmpty) {
                        fullMessage += "🃏 *Kartlar:*\n";
                        for (var card in widget.initialCards!) {
                          String status = card['isReversed'] ? "(Ters)" : "(Düz)";
                          fullMessage += "- ${card['name']} $status\n";
                        }
                        fullMessage += "\n";
                      }
                      fullMessage += "👤 *Kullanıcı Mesajı:* $userMsg";

                      final Uri whatsappUrl = Uri.parse("whatsapp://send?phone=$phoneNumber&text=${Uri.encodeComponent(fullMessage)}");
                      try {
                        if (await canLaunchUrl(whatsappUrl)) { await launchUrl(whatsappUrl); }
                        else {
                          final Uri webUrl = Uri.parse("https://wa.me/$phoneNumber?text=${Uri.encodeComponent(fullMessage)}");
                          if (await canLaunchUrl(webUrl)) { await launchUrl(webUrl); }
                        }
                      } catch (e) { debugPrint("Whatsapp açılamadı: $e"); }
                    }
                  }
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatBubble(String sender, String message, bool isMe) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: isMe ? const Color(0xFF4A148C) : Colors.white12,
          borderRadius: BorderRadius.circular(15),
          border: isMe ? null : Border.all(color: const Color(0xFFCFB53B).withAlpha(20)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(sender, style: TextStyle(fontWeight: FontWeight.bold, color: isMe ? Colors.white70 : const Color(0xFFCFB53B), fontSize: 10)),
            const SizedBox(height: 5),
            Text(message, style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.4)),
          ],
        ),
      ),
    );
  }
}
class RotationYTransition extends AnimatedWidget {
  final Widget child;
  const RotationYTransition({super.key, required Animation<double> turns, required this.child}) : super(listenable: turns);
  @override
  Widget build(BuildContext context) {
    final turns = listenable as Animation<double>;
    final rotationValue = turns.value * pi;
    return Transform(
      transform: Matrix4.identity()
        ..setEntry(3, 2, 0.002)
        ..rotateY(rotationValue),
      alignment: Alignment.center,
      child: rotationValue > pi / 2 ? Transform(
        transform: Matrix4.identity()..rotateY(pi),
        alignment: Alignment.center,
        child: child,
      ) : child,
    );
  }
}

class AstrologyPage extends StatelessWidget {
  const AstrologyPage({super.key});

  final List<Map<String, String>> signs = const [
    {'name': 'Koç', 'date': '21 Mart - 19 Nisan', 'icon': '♈'},
    {'name': 'Boğa', 'date': '20 Nisan - 20 Mayıs', 'icon': '♉'},
    {'name': 'İkizler', 'date': '21 Mayıs - 20 Haziran', 'icon': '♊'},
    {'name': 'Yengeç', 'date': '21 Haziran - 22 Temmuz', 'icon': '♋'},
    {'name': 'Aslan', 'date': '23 Temmuz - 22 Ağustos', 'icon': '♌'},
    {'name': 'Başak', 'date': '23 Ağustos - 22 Eylül', 'icon': '♍'},
    {'name': 'Terazi', 'date': '23 Eylül - 22 Ekim', 'icon': '♎'},
    {'name': 'Akrep', 'date': '23 Ekim - 21 Kasım', 'icon': '♏'},
    {'name': 'Yay', 'date': '22 Kasım - 21 Aralık', 'icon': '♐'},
    {'name': 'Oğlak', 'date': '22 Aralık - 19 Ocak', 'icon': '♑'},
    {'name': 'Kova', 'date': '20 Ocak - 18 Şubat', 'icon': '♒'},
    {'name': 'Balık', 'date': '19 Şubat - 20 Mart', 'icon': '♓'},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Astroloji Rehberi'), backgroundColor: Colors.transparent, elevation: 0),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // GÜNLÜK BURÇ YORUMLARI BÖLÜMÜ
            const Text(
              "✨ GÜNLÜK BURÇ YORUMLARI", 
              style: TextStyle(color: Color(0xFF9575CD), fontWeight: FontWeight.bold, letterSpacing: 1.5, fontSize: 13)
            ),
            const SizedBox(height: 15),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                childAspectRatio: 0.85,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: signs.length,
              itemBuilder: (context, index) {
                final sign = signs[index];
                return GestureDetector(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (c) => HoroscopeDetailPage(sign: sign))),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(5),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: const Color(0xFF9575CD).withAlpha(30)),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(sign['icon']!, style: const TextStyle(fontSize: 30)),
                        const SizedBox(height: 8),
                        Text(sign['name']!, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white)),
                        Text(sign['date']!.split(' - ')[0], style: const TextStyle(fontSize: 9, color: Colors.white24)),
                      ],
                    ),
                  ),
                );
              },
            ),
            
            const SizedBox(height: 40),
            
            // BURÇ UYUMU BÖLÜMÜ
            const Text(
              "🧬 BURÇ UYUMU", 
              style: TextStyle(color: Color(0xFF9575CD), fontWeight: FontWeight.bold, letterSpacing: 1.5, fontSize: 13)
            ),
            const SizedBox(height: 15),
            GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (c) => SignCompatibilityPage(signs: signs))),
              child: Container(
                padding: const EdgeInsets.all(25),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2D1E40), Color(0xFF1E1428)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFF9575CD).withAlpha(50)),
                  boxShadow: [
                    BoxShadow(color: const Color(0xFF9575CD).withAlpha(20), blurRadius: 15, spreadRadius: 2)
                  ]
                ),
                child: Row(
                  children: [
                    const Icon(Icons.favorite, color: Colors.pinkAccent, size: 40),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text("Burç Uyumunu Kontrol Et", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                          SizedBox(height: 5),
                          Text("Aşk, sadakat ve tutku analizi için tıkla...", style: TextStyle(fontSize: 12, color: Colors.white54)),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios, color: Colors.white24, size: 16),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 50),
          ],
        ),
      ),
    );
  }
}

class HoroscopeDetailPage extends StatefulWidget {
  final Map<String, String> sign;
  const HoroscopeDetailPage({super.key, required this.sign});

  @override
  State<HoroscopeDetailPage> createState() => _HoroscopeDetailPageState();
}

class _HoroscopeDetailPageState extends State<HoroscopeDetailPage> {
  String _horoscope = "";
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _generateDailyHoroscope();
  }

  void _generateDailyHoroscope() {
    Future.delayed(const Duration(seconds: 1), () {
      final now = DateTime.now();
      final seed = now.year * 10000 + now.month * 100 + now.day + widget.sign['name'].hashCode;
      final rand = Random(seed);

      final intro = [
        "Bugün yıldızlar senin için oldukça ilginç bir konumda.",
        "Gökyüzündeki Jüpiter enerjisi ruhunu canlandırıyor.",
        "Ay'ın bugünkü evresi içsel dünyandaki dengeleri değiştiriyor.",
        "Yıldız haritan bugün sana önemli bir mesaj fısıldıyor.",
        "Venüs etkisiyle duygusal derinliğinin arttığı bir gündesin."
      ];

      final careers = [
        "İş hayatında beklediğin o önemli haber nihayet kapını çalabilir.",
        "Kariyerinde yeni bir sayfa açmak için uygun adımlar atabilirsin.",
        "Maddi konularda harcamalarına biraz dikkat etmen gereken bir evre.",
        "Yaratıcı projelerin için evren sana harika fırsatlar sunuyor.",
        "Bugün iletişim becerilerin sayesinde krizleri fırsata çevirebilirsin."
      ];

      final loves = [
        "Aşk hayatında tutku ve heyecanın dorukta olduğu anlar yaşayacaksın.",
        "Eski bir dostun veya sevgilin sana beklenmedik bir selam gönderebilir.",
        "Partnerinle olan bağlarını güçlendirmek için harika bir vakit.",
        "Yalnız olanlar için yeni bir kıvılcım ufukta görünüyor.",
        "Duygusal meselelerde kararsız kaldığın konularda netlik kazanacaksın."
      ];

      final advice = [
        "Bugün kendine zaman ayırmayı ve iç sesini dinlemeyi unutma.",
        "Mavi tonları bugün sana uğur getirebilir.",
        "Yeni bir eğitime başlamak veya kitap okumak ruhuna iyi gelecek.",
        "Doğa ile iç içe olmak bugün enerjini tazeleyebilir.",
        "Sabırlı ol, evren senin için en iyisini hazırlıyor."
      ];

      String result = "${intro[rand.nextInt(intro.length)]}\n\n";
      result += "💼 **Kariyer ve Para:** ${careers[rand.nextInt(careers.length)]}\n\n";
      result += "❤️ **Aşk ve İlişkiler:** ${loves[rand.nextInt(loves.length)]}\n\n";
      result += "✨ **Günün Tavsiyesi:** ${advice[rand.nextInt(advice.length)]}";

      if (mounted) {
        setState(() {
          _horoscope = result;
          _isLoading = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("${widget.sign['name']} Burcu"), backgroundColor: Colors.transparent),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(25),
        child: Column(
          children: [
            Center(
              child: Text(widget.sign['icon']!, style: const TextStyle(fontSize: 80)),
            ),
            const SizedBox(height: 10),
            Text(widget.sign['date']!, style: const TextStyle(color: Colors.white38)),
            const Divider(height: 50, color: Colors.white10),
            if (_isLoading)
              const Center(child: CircularProgressIndicator(color: Color(0xFF9575CD)))
            else
              Container(
                padding: const EdgeInsets.all(25),
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(5),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFF9575CD).withAlpha(30)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: const [
                        Icon(Icons.star_border, color: Color(0xFF9575CD), size: 20),
                        SizedBox(width: 10),
                        Text("GÜNLÜK YORUM", style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.5, color: Color(0xFF9575CD))),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text(
                      _horoscope,
                      style: const TextStyle(fontSize: 16, height: 1.7, color: Colors.white),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 40),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF9575CD).withAlpha(30),
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              ),
              child: const Text("Diğer Burçlara Bak"),
            ),
          ],
        ),
      ),
    );
  }
}

class SignCompatibilityPage extends StatefulWidget {
  final List<Map<String, String>> signs;
  const SignCompatibilityPage({super.key, required this.signs});

  @override
  State<SignCompatibilityPage> createState() => _SignCompatibilityPageState();
}

class _SignCompatibilityPageState extends State<SignCompatibilityPage> {
  String? mySign;
  String? theirSign;
  String? myAsc;
  String? theirAsc;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Burç Uyumu'), backgroundColor: Colors.transparent),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(25),
        child: Column(
          children: [
            _buildSelectionGroup("Senin Burcun", (val) => setState(() => mySign = val), mySign),
            const SizedBox(height: 15),
            _buildSelectionGroup("Onun Burcu", (val) => setState(() => theirSign = val), theirSign),
            const Divider(height: 50, color: Colors.white10),
            _buildSelectionGroup("Senin Yükselenin (Opsiyonel)", (val) => setState(() => myAsc = val), myAsc),
            const SizedBox(height: 15),
            _buildSelectionGroup("Onun Yükselenin (Opsiyonel)", (val) => setState(() => theirAsc = val), theirAsc),
            const SizedBox(height: 40),
            ElevatedButton(
              onPressed: (mySign != null && theirSign != null) 
                  ? () => Navigator.push(context, MaterialPageRoute(builder: (c) => SignCompatibilityResultPage(
                      mySign: mySign!, theirSign: theirSign!, myAsc: myAsc, theirAsc: theirAsc)))
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF9575CD),
                minimumSize: const Size(double.infinity, 55),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              ),
              child: const Text('UYUMALARI GÖR', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectionGroup(String title, Function(String) onSelected, String? selectedVal) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(color: Colors.white70, fontSize: 14)),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 15),
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(5),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selectedVal != null ? const Color(0xFF9575CD) : Colors.white12),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: selectedVal,
              hint: const Text('Seçiniz...', style: TextStyle(color: Colors.white24, fontSize: 14)),
              dropdownColor: const Color(0xFF1E1428),
              items: widget.signs.map((s) => DropdownMenuItem(
                value: s['name'],
                child: Text("${s['icon']} ${s['name']}"),
              )).toList(),
              onChanged: (v) => v != null ? onSelected(v) : null,
            ),
          ),
        ),
      ],
    );
  }
}

class SignCompatibilityResultPage extends StatelessWidget {
  final String mySign;
  final String theirSign;
  final String? myAsc;
  final String? theirAsc;

  const SignCompatibilityResultPage({
    super.key, 
    required this.mySign, 
    required this.theirSign, 
    this.myAsc, 
    this.theirAsc
  });

  @override
  Widget build(BuildContext context) {
    String e1 = _getElement(mySign);
    String e2 = _getElement(theirSign);
    int score = _calculateBaseScore(e1, e2);
    String interpretation = _getInterpretation(mySign, theirSign, e1, e2, myAsc, theirAsc, score);

    return Scaffold(
      appBar: AppBar(title: const Text('Analiz Sonucu'), backgroundColor: Colors.transparent),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(25),
        child: Column(
          children: [
            const Icon(Icons.favorite, color: Colors.pinkAccent, size: 60),
            const SizedBox(height: 20),
            Text('$mySign & $theirSign', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Text('Uyum Skoru: %$score', style: const TextStyle(color: Color(0xFF9575CD), fontSize: 20, fontWeight: FontWeight.bold)),
            const Divider(height: 50, color: Colors.white10),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white.withAlpha(5),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFF9575CD).withAlpha(40)),
              ),
              child: Text(interpretation, style: const TextStyle(fontSize: 15, height: 1.7)),
            ),
            const SizedBox(height: 40),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF9575CD).withAlpha(30),
                minimumSize: const Size(double.infinity, 50),
              ),
              child: const Text('Geri Dön'),
            ),
          ],
        ),
      ),
    );
  }

  String _getElement(String sign) {
    if (["Koç", "Aslan", "Yay"].contains(sign)) return "Ateş";
    if (["Boğa", "Başak", "Oğlak"].contains(sign)) return "Toprak";
    if (["İkizler", "Terazi", "Kova"].contains(sign)) return "Hava";
    return "Su";
  }

  int _calculateBaseScore(String e1, String e2) {
    if (e1 == e2) return 88;
    if ((e1 == "Ateş" && e2 == "Hava") || (e1 == "Hava" && e2 == "Ateş")) return 94;
    if ((e1 == "Toprak" && e2 == "Su") || (e1 == "Su" && e2 == "Toprak")) return 92;
    return 65;
  }

  String _getInterpretation(String s1, String s2, String e1, String e2, String? a1, String? a2, int score) {
    String text = "🌿 **Astrolojik Aşk Analizi: $s1 & $s2**\n\n";
    
    // Temel Element Yorumu
    if (e1 == e2) {
      text += "Bu birliktelik, ruhların aynı dilden konuştuğu nadir eşleşmelerden biri. Her ikinizin de **$e1** elementine sahip olması, hayata bakış açınızın, arzularınızın ve korkularınızın birbirine ayna tuttuğu anlamına geliyor. ";
      text += "Birbirinizi anlamak için kelimelere ihtiyacınız yok; sadece bir bakış bile derin duyguları aktarmak için yeterli olabilir. Ancak dikkat, aynı yöne çok fazla bakmak bazen ilişkinin dış dünyadan kopmasına neden olabilir.\n\n";
    } else if ((e1 == "Ateş" && e2 == "Hava") || (e1 == "Hava" && e2 == "Ateş")) {
      text += "Ateş ve Hava birlikteliği, adeta bir havai fişek gösterisi gibidir! Hava, ateşi besler ve onu daha yükseğe taşır. Bu ilişki entelektüel derinlik, tutku ve bitmek bilmeyen bir macera potansiyeli taşır. ";
      text += "Birlikteyken kendinizi çok daha özgür ve güçlü hissedersiniz. Birbirinizin ilham kaynağısınız. Sosyal ortamlarda parlayan, herkesin özendiği o çift olmaya adaysınız.\n\n";
    } else if ((e1 == "Toprak" && e2 == "Su") || (e1 == "Su" && e2 == "Toprak")) {
      text += "İşte doğanın en huzurlu uyumu: Toprak ve Su. Su, toprağa can verir; toprak ise suya bir yuva ve şekil sağlar. Bu ilişki son derece besleyici, güven verici ve kalıcıdır. ";
      text += "Birbirinize olan sadakatiniz, ilişkinin sarsılmaz temelini oluşturur. Duygusal derinliğiniz (Su) ile gerçekçi yaklaşımlarınız (Toprak) birleştiğinde, hayal ettiğiniz o huzurlu yuvayı kurmanız an meselesidir.\n\n";
    } else {
      text += "Bu eşleşme, zıt kutupların birbirini çekmesi gibidir. Bir taraf ne kadar rasyonelse, diğer taraf o kadar sezgisel olabilir. Aranızdaki farklar, aslında birbirinizi tamamlamanız için evrenin bir oyunudur. ";
      text += "Zaman zaman anlaşmakta zorlansanız da, birbirinizden öğreneceğiniz çok şey var. Sabır ve anlayışla harmanlandığında, bu ilişki her iki tarafı da muazzam bir şekilde olgunlaştıracaktır.\n\n";
    }

    // İlişki Dinamiği Detayları
    text += "❤️ **Aşk ve İlişki Dinamiği:**\n";
    if (score > 90) {
      text += "Sizler 'Ruh Eşi' tanımına en yakın çiftsiniz. Aranızdaki çekim sadece fiziksel değil, aynı zamanda spiritüel bir boyutta. Tartışmalarınız bile sonunda sizi birbirinize daha çok bağlama yeteneğine sahip. Paylaştığınız bu özel bağın kıymetini bilin.\n\n";
    } else if (score > 80) {
      text += "Oldukça dengeli ve güven dolu bir ilişkiniz var. Birbirinizin sınırlarına saygı duyuyor, bireysel özgürlüklerinizi kısıtlamadan ortak bir ritim yakalıyorsunuz. Uyumunuz, zamanla daha da köklenecek bir çınarı anımsatıyor.\n\n";
    } else {
      text += "Bu ilişkide en önemli anahtar 'İletişim'. Duygularınızı açıkça ifade etmekten çekinmeyin. Farklılıklarınız sizi bazen yorsa da, bu zorlukları aşmak karakterlerinizi daha da güçlendirecektir. Aşkın emek istediği bir yolculuktasınız.\n\n";
    }

    // Yükselen Burç Etkisi
    if (a1 != null || a2 != null) {
      text += "✨ **Yükselen Etkisi:**\n";
      text += "İşin içine yükselen burçlar girdiğinde, dış dünyaya verdiğiniz imajın uyumu daha da netleşiyor. $s1 ve $s2 arasındaki derin bağ, yükselenlerin getirdiği (ve muhtemelen karakterlerinize kattığı yan özellikler) sayesinde sosyal çevrenizde de çok dengeli algılanmanıza yardımcı oluyor. Maskelerinizin altında sakladığınız gerçek kimliklerinizi birbirinize açmaktan korkmadığınız sürece bu uyum parlamaya devam edecek.";
    }

    return text;
  }
}

// **********************************************************
// UZMAN (ADMIN) PANELİ
// **********************************************************
class AdminLoginPage extends StatefulWidget {
  const AdminLoginPage({super.key});
  @override
  State<AdminLoginPage> createState() => _AdminLoginPageState();
}

class _AdminLoginPageState extends State<AdminLoginPage> {
  final TextEditingController _passCtrl = TextEditingController();
  String? _error;

  void _login() {
    if (_passCtrl.text == "M!st1kM@y4_2026*") {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const AdminDashboardPage()));
    } else {
      setState(() => _error = "Hatalı şifre");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0A18),
      appBar: AppBar(title: const Text("Uzman Girişi"), backgroundColor: Colors.transparent),
      body: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.remove_red_eye, color: Color(0xFFCFB53B), size: 60),
            const SizedBox(height: 30),
            TextField(
              controller: _passCtrl,
              obscureText: true,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: "Uzman Şifresi",
                hintStyle: const TextStyle(color: Colors.white24),
                errorText: _error,
                filled: true,
                fillColor: Colors.white10,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _login,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFCFB53B),
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                ),
                child: const Text("Giriş Yap", style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            )
          ],
        ),
      ),
    );
  }
}

class AdminDashboardPage extends StatelessWidget {
  const AdminDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0A18),
      appBar: AppBar(title: const Text("Uzman Paneli"), backgroundColor: const Color(0xFF1E1428)),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('expert_queries').orderBy('createdAt', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text("Hata: ${snapshot.error}"));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

          final docs = snapshot.data!.docs;
          if (docs.isEmpty) return const Center(child: Text("Henüz başvuru yok."));

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final d = docs[index];
              final data = d.data() as Map<String, dynamic>;
              final bool isReplied = data['status'] == 'replied';

              return ListTile(
                leading: Icon(isReplied ? Icons.check_circle : Icons.pending_actions, color: isReplied ? Colors.green : Colors.orange),
                title: Text(data['question'] ?? "Soru yok", maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text("Durum: ${isReplied ? 'Yanıtlandı' : 'Bekliyor'}"),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AdminChatDetail(queryId: d.id, data: data))),
              );
            },
          );
        },
      ),
    );
  }
}

class AdminChatDetail extends StatefulWidget {
  final String queryId;
  final Map<String, dynamic> data;
  const AdminChatDetail({super.key, required this.queryId, required this.data});

  @override
  State<AdminChatDetail> createState() => _AdminChatDetailState();
}

class _AdminChatDetailState extends State<AdminChatDetail> {
  final TextEditingController _replyCtrl = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0A18),
      appBar: AppBar(title: const Text("Yanıtla")),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('expert_queries').doc(widget.queryId).collection('messages').orderBy('timestamp').snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final msgs = snapshot.data!.docs;
                return ListView.builder(
                  itemCount: msgs.length,
                  itemBuilder: (context, i) {
                    final m = msgs[i].data() as Map<String, dynamic>;
                    bool isMe = m['isMe'] == false; // Admin ise false gönderilmiş olmalı
                    return Container(
                      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                      padding: const EdgeInsets.all(10),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: isMe ? Colors.blueGrey : Colors.white12, borderRadius: BorderRadius.circular(10)),
                        child: Text(m['message'] ?? ""),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.all(15),
            color: const Color(0xFF1E1428),
            child: Row(
              children: [
                Expanded(child: TextField(controller: _replyCtrl, decoration: const InputDecoration(hintText: "Yanıtınızı yazın..."))),
                IconButton(
                  icon: const Icon(Icons.send),
                  onPressed: () async {
                    if (_replyCtrl.text.isNotEmpty) {
                      await FirebaseFirestore.instance.collection('expert_queries').doc(widget.queryId).collection('messages').add({
                        'message': _replyCtrl.text,
                        'isMe': false,
                        'sender': 'Mistik Maya',
                        'timestamp': FieldValue.serverTimestamp(),
                      });
                      await FirebaseFirestore.instance.collection('expert_queries').doc(widget.queryId).update({'status': 'replied'});
                      _replyCtrl.clear();
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class LibraryPage extends StatelessWidget {
  final List<dynamic> cards;
  const LibraryPage({super.key, required this.cards});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kart Rehberi')),
      body: ListView.builder(
        itemCount: cards.length,
        itemBuilder: (context, index) {
          final card = cards[index];
          return ListTile(
            leading: Image.asset(card['image'], width: 40, height: 60, fit: BoxFit.cover, errorBuilder: (c,e,s) => const Icon(Icons.image)),
            title: Text(card['name_tr'], style: const TextStyle(color: Color(0xFFE6C782))),
            subtitle: Text(card['meaning_upright'], maxLines: 1, overflow: TextOverflow.ellipsis),
            onTap: () {
              showModalBottomSheet(
                context: context,
                backgroundColor: const Color(0xFF1E1428),
                builder: (c) => Padding(
                  padding: const EdgeInsets.all(25),
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                         Image.asset(card['image'], height: 200),
                         const SizedBox(height: 15),
                         Text(card['name_tr'], style: const TextStyle(fontSize: 22, color: Color(0xFFE6C782), fontWeight: FontWeight.bold)),
                         const SizedBox(height: 15),
                         Text("Düz Anlamı: ${card['meaning_upright']}"),
                         const SizedBox(height: 10),
                         Text("Ters Anlamı: ${card['meaning_reversed']}"),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _MenuButton extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _MenuButton({required this.title, required this.subtitle, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white.withAlpha(5),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: const Color(0xFFE6C782).withAlpha(40)),
        ),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFFE6C782), size: 30),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                  Text(subtitle, style: const TextStyle(color: Colors.white38, fontSize: 12)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.white12, size: 14),
          ],
        ),
      ),
    );
  }
}

class ReadingHistoryPage extends StatefulWidget {
  final List<dynamic> cards;
  const ReadingHistoryPage({super.key, required this.cards});

  @override
  State<ReadingHistoryPage> createState() => _ReadingHistoryPageState();
}

class _ReadingHistoryPageState extends State<ReadingHistoryPage> {
  String _userId = '';

  @override
  void initState() {
    super.initState();
    _loadUserId();
  }

  Future<void> _loadUserId() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _userId = prefs.getString('user_stable_id') ?? prefs.getString('user_id') ?? 'anon';
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_userId.isEmpty) {
      return Scaffold(
        backgroundColor: const Color(0xFF0F0A18),
        appBar: AppBar(title: const Text('Geçmişim'), backgroundColor: Colors.transparent),
        body: const Center(child: CircularProgressIndicator(color: Color(0xFFE6C782))),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0F0A18),
      appBar: AppBar(title: const Text('Geçmiş Açılımlarım'), backgroundColor: Colors.transparent),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(_userId)
            .collection('reading_history')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Center(child: Text("Bir hata oluştu."));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: Color(0xFFE6C782)));

          final docs = snapshot.data!.docs;
          if (docs.isEmpty) {
             return Center(
               child: Column(
                 mainAxisAlignment: MainAxisAlignment.center,
                 children: [
                   const Icon(Icons.history_toggle_off, color: Colors.white24, size: 80),
                   const SizedBox(height: 20),
                   const Text("Henüz geçmiş bir açılımınız yok.", style: TextStyle(color: Colors.white54, fontSize: 16)),
                   const SizedBox(height: 10),
                   const Text("Kartların bilgeliğine danıştığınızda burada listelenecek.", style: TextStyle(color: Colors.white38, fontSize: 12)),
                 ]
               ),
             );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;
              final timestamp = data['createdAt'] as Timestamp?;
              final DateTime date = timestamp != null ? timestamp.toDate() : DateTime.now();
              final String dateStr = "${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}";
              
              final String readingType = data['readingType'] ?? 'Bilinmeyen Açılım';
              final String question = data['question'] ?? '';
              
              return GestureDetector(
                onTap: () {
                  Navigator.push(context, MaterialPageRoute(builder: (c) => ReadingHistoryDetailPage(data: data)));
                },
                child: Container(
                  margin: const EdgeInsets.only(bottom: 15),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(5),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: const Color(0xFFE6C782).withAlpha(30)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 45, height: 45,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE6C782).withAlpha(20),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.style, color: Color(0xFFE6C782)),
                      ),
                      const SizedBox(width: 15),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(readingType, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                            if (question.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4.0),
                                child: Text('"$question"', style: const TextStyle(color: Colors.white54, fontStyle: FontStyle.italic, fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis),
                              ),
                            const SizedBox(height: 5),
                            Text(dateStr, style: const TextStyle(color: Colors.white38, fontSize: 11)),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: Colors.white24),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class ReadingHistoryDetailPage extends StatelessWidget {
  final Map<String, dynamic> data;
  const ReadingHistoryDetailPage({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final cards = data['cards'] as List<dynamic>? ?? [];
    final timestamp = data['createdAt'] as Timestamp?;
    final DateTime date = timestamp != null ? timestamp.toDate() : DateTime.now();
    final String dateStr = "${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}";
    
    return Scaffold(
      backgroundColor: const Color(0xFF0F0A18),
      appBar: AppBar(title: const Text('Açılım Detayı'), backgroundColor: Colors.transparent),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(25),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Align(
              alignment: Alignment.center,
              child: Text(data['readingType'] ?? '', style: const TextStyle(color: Color(0xFFE6C782), fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
            ),
            Align(
              alignment: Alignment.center,
              child: Text(dateStr, style: const TextStyle(color: Colors.white38, fontSize: 12)),
            ),
            const SizedBox(height: 30),
            
            if (data['question'] != null && data['question'].toString().isNotEmpty) ...[
               Container(
                 width: double.infinity,
                 padding: const EdgeInsets.all(15),
                 decoration: BoxDecoration(color: Colors.white.withAlpha(5), borderRadius: BorderRadius.circular(12)),
                 child: Column(
                   crossAxisAlignment: CrossAxisAlignment.start,
                   children: [
                     const Text("Sorun:", style: TextStyle(color: Colors.white54, fontSize: 12)),
                     const SizedBox(height: 5),
                     Text('"${data['question']}"', style: const TextStyle(color: Colors.white, fontSize: 15, fontStyle: FontStyle.italic)),
                   ],
                 ),
               ),
               const SizedBox(height: 30),
            ],

            const Text("Çekilen Kartlar", style: TextStyle(color: Colors.white70, fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 15),
            
            Column(
              children: cards.map((c) {
                bool isReversed = c['isReversed'] ?? false;
                return Container(
                  margin: const EdgeInsets.only(bottom: 20),
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(5),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Transform.rotate(
                        angle: isReversed ? 3.14159 : 0,
                        child: Image.asset(c['image'] ?? 'assets/images/card_back.png', width: 60, fit: BoxFit.cover),
                      ),
                      const SizedBox(width: 15),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("${c['name_tr'] ?? c['name']}${isReversed ? ' (Ters)' : ''}", style: const TextStyle(color: Color(0xFFE6C782), fontSize: 16, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 8),
                            Text(c['meaning'] ?? '', style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.5)),
                          ],
                        ),
                      )
                    ],
                  ),
                );
              }).toList(),
            ),
            
            const SizedBox(height: 20),
            const Text("Sentez ve Yorum", style: TextStyle(color: Colors.white70, fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 15),
            Container(
              padding: const EdgeInsets.all(25),
              decoration: BoxDecoration(
                color: Colors.white.withAlpha(5),
                borderRadius: BorderRadius.circular(25),
                border: Border.all(color: const Color(0xFFCFB53B).withAlpha(30)),
              ),
              child: Text(
                data['interpretation'] ?? 'Yorum bulunamadı.',
                style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.8),
              ),
            ),
            const SizedBox(height: 50),
          ],
        ),
      ),
    );
  }
}
