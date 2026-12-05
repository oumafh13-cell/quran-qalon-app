import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: ReadScreen(),
      ),
    );
  }
}

const List<String> ayahs = [
  'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
  'ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَٰلَمِينَ',
  'ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
  'مَلِكِ يَوْمِ ٱلدِّينِ',
  'إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ',
  'ٱهْدِنَا ٱلصِّرَٰطَ ٱلْمُسْتَقِيمَ',
];

String norm(String s) {
  final out = StringBuffer();
  for (final c in s.runes) {
    if ((c >= 0x064B && c <= 0x065F) ||
        c == 0x0670 ||
        (c >= 0x06D6 && c <= 0x06ED) ||
        c == 0x0640) {
      continue;
    }
    if (c == 0x0623 || c == 0x0625 || c == 0x0622 || c == 0x0671) {
      out.writeCharCode(0x0627);
    } else if (c == 0x0649) {
      out.writeCharCode(0x064A);
    } else {
      out.writeCharCode(c);
    }
  }
  return out.toString();
}

class ReadScreen extends StatefulWidget {
  const ReadScreen({super.key});

  @override
  State<ReadScreen> createState() => ReadScreenState();
}

class ReadScreenState extends State<ReadScreen> {
  final SpeechToText stt = SpeechToText();
  bool ready = false;
  bool listening = false;
  int idx = 0;
  int ok = 0;
  int? bad;
  String msg = 'اضغط على الميكروفون وابدأ القراءة';

  List<String> get words => ayahs[idx].split(' ');

  Future<void> start() async {
    if (!ready) {
      ready = await stt.initialize();
    }
    if (!ready) {
      setState(() {
        msg = 'الميكروفون ما خدمش، تأكد من الإذن';
      });
      return;
    }
    setState(() {
      ok = 0;
      bad = null;
      listening = true;
      msg = 'نسمع فيك...';
    });
    await stt.listen(
      localeId: 'ar-SA',
      listenOptions: SpeechListenOptions(partialResults: true),
      onResult: (r) {
        check(r.recognizedWords, r.finalResult);
      },
    );
  }

  void check(String text, bool fin) {
    if (bad != null || !listening) {
      return;
    }
    final exp = words.map(norm).toList();
    final h = norm(text).split(' ').where((w) => w.isNotEmpty).toList();
    final n = (fin || h.length >= exp.length) ? h.length : h.length - 1;
    for (var i = 0; i < n && i < exp.length; i++) {
      if (h[i] != exp[i]) {
        stt.stop();
        SystemSound.play(SystemSoundType.alert);
        HapticFeedback.heavyImpact();
        setState(() {
          bad = i;
          ok = i;
          listening = false;
          msg = 'غلطة! سمعتك قلت: ${h[i]}';
        });
        return;
      }
    }
    final good = n < 0 ? 0 : (n > exp.length ? exp.length : n);
    setState(() {
      ok = good;
    });
    if (good >= exp.length) {
      stt.stop();
      setState(() {
        listening = false;
        msg = 'أحسنت! ✅';
      });
    }
  }

  void go(int d) {
    stt.stop();
    setState(() {
      idx += d;
      ok = 0;
      bad = null;
      listening = false;
      msg = 'اضغط على الميكروفون وابدأ القراءة';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('قراءة برواية قالون')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: RichText(
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                  text: TextSpan(
                    style: const TextStyle(fontSize: 34, height: 2),
                    children: [
                      for (var i = 0; i < words.length; i++)
                        TextSpan(
                          text: '${words[i]} ',
                          style: TextStyle(
                            color: i == bad
                                ? Colors.red
                                : (i < ok ? Colors.green : Colors.black),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            Text(msg, style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                TextButton(
                  onPressed: idx > 0 ? () => go(-1) : null,
                  child: const Text('السابقة'),
                ),
                FloatingActionButton(
                  onPressed: start,
                  child: Icon(listening ? Icons.hearing : Icons.mic),
                ),
                TextButton(
                  onPressed: idx < ayahs.length - 1 ? () => go(1) : null,
                  child: const Text('التالية'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
