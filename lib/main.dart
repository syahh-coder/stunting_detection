import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

// --- MODEL SEDERHANA (PENGGANTI height_result.dart) ---
class HeightResult {
  final double height; // Disini kita pakai prob sebagai placeholder
  final double percentile; // confidence
  final String status; // class

  HeightResult({
    required this.height,
    required this.percentile,
    required this.status,
  });
}

// --- MAIN ENTRY POINT ---
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. WAJIB: Inisialisasi Supabase
  await Supabase.initialize(
    url: 'https://dlmkeyosxcyslhxdhdao.supabase.co', // Ganti dengan URL Supabase kamu
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImRsbWtleW9zeGN5c2xoeGRoZGFvIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjQzMTg5NzYsImV4cCI6MjA3OTg5NDk3Nn0.223g03asucI2PotmvfEQmqB2Z-qYWcK3uci1LwcCaLY', // Ganti dengan Anon Key Supabase kamu
  );

  runApp(const StuntingApp());
}

class StuntingApp extends StatelessWidget {
  const StuntingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Stunting Detection',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFB30017)),
        useMaterial3: true,
      ),
      home: const SplashPage(),
    );
  }
}

/* ---------------- Splash Screen ---------------- */
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});
  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 2000), () {
      if (mounted) {
        Navigator.pushReplacement(
            context, MaterialPageRoute(builder: (_) => const InputPage()));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFB30017),
      body: Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.health_and_safety, color: Colors.white, size: 96),
          const SizedBox(height: 12),
          Text('Stunting Detection',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.white, fontWeight: FontWeight.bold)),
          Text('Demi Indonesia Emas 2045',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: Colors.white70,
              )),
        ]),
      ),
    );
  }
}

/* --------------- Input Data Anak --------------- */
class InputPage extends StatefulWidget {
  const InputPage({super.key});
  @override
  State<InputPage> createState() => _InputPageState();
}

class _InputPageState extends State<InputPage> {
  final name = TextEditingController();
  final age = TextEditingController();

  @override
  void dispose() {
    name.dispose();
    age.dispose();
    super.dispose();
  }

  void _goCamera() {
    if (name.text.trim().isEmpty || age.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Nama & umur wajib diisi')));
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CameraAndUploadPage(
          childName: name.text.trim(),
          childAge: age.text.trim(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Data Anak')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('Masukkan Identitas',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          TextField(
            controller: name,
            decoration: const InputDecoration(
              labelText: 'Nama Anak',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.person),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: age,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Umur Anak (tahun)',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.cake),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _goCamera,
            icon: const Icon(Icons.camera_alt),
            label: const Text('Lanjut ke Pemindaian'),
            style: FilledButton.styleFrom(padding: const EdgeInsets.all(16)),
          ),
        ],
      ),
    );
  }
}

/* ------- Kamera & Logic Upload ------- */
class CameraAndUploadPage extends StatefulWidget {
  final String childName;
  final String childAge;
  const CameraAndUploadPage(
      {super.key, required this.childName, required this.childAge});

  @override
  State<CameraAndUploadPage> createState() => _CameraAndUploadPageState();
}

class _CameraAndUploadPageState extends State<CameraAndUploadPage> {
  final _picker = ImagePicker();
  bool _busy = false;

  // LOGIC UTAMA: Ambil Foto -> Kirim HF -> Upload Supabase -> Save DB
  Future<void> _takeAndSend() async {
    setState(() => _busy = true);

    try {
      // 1. AMBIL GAMBAR DARI KAMERA
      final XFile? shot = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 50, // Kompresi agar upload lebih cepat
        maxWidth: 800,
      );

      if (shot == null) {
        setState(() => _busy = false);
        return;
      }

      final file = File(shot.path);

      /* -----------------------------------
       2. KIRIM KE HUGGING FACE API
      ----------------------------------- */
      // GANTI DENGAN MODEL KAMU SENDIRI
      const hfApiKey = "TAMBAHKEYNYADISINI";
      const modelUrl = "https://syahhh01-stunting-detector-app.hf.space/predict-image";

      final hfResponse = await http.post(
        Uri.parse(modelUrl),
        headers: {
          "Authorization": "Bearer $hfApiKey",
          "Content-Type": "application/octet-stream",
        },
        body: await file.readAsBytes(),
      );

      if (hfResponse.statusCode != 200) {
        throw Exception("HF Error: ${hfResponse.statusCode} - ${hfResponse.body}");
      }

      // Parsing JSON Result
      // Asumsi output HF Image Classification standard: [{"label": "Stunted", "score": 0.9}, ...]
      final List<dynamic> jsonList = jsonDecode(hfResponse.body);
      if (jsonList.isEmpty) throw Exception("Model tidak mengembalikan hasil.");

      final topResult = jsonList[0]; // Ambil prediksi tertinggi
      final String modelClass = topResult["label"] ?? "Unknown";
      final double confidence = (topResult["score"] ?? 0).toDouble();

      // Karena ini klasifikasi gambar, probabilitas stunting bisa dianggap sebagai score jika class == Stunted
      final double prob = modelClass.toLowerCase().contains("stunt") ? confidence : (1 - confidence);

      /* -----------------------------------
       3. UPLOAD GAMBAR KE SUPABASE STORAGE
      ----------------------------------- */
      final supabase = Supabase.instance.client;
      final fileBytes = await file.readAsBytes();
      final fileName = "${DateTime.now().millisecondsSinceEpoch}_${widget.childName.replaceAll(' ', '')}.jpg";

      // Pastikan bucket "child_photos" sudah Public di Supabase Dashboard
      await supabase.storage.from("child_photos").uploadBinary(fileName, fileBytes);

      final imageUrl = supabase.storage.from("child_photos").getPublicUrl(fileName);

      /* -----------------------------------
       4. SIMPAN DATA HASIL KE TABLE
      ----------------------------------- */
      await supabase.from("results").insert({
        "name": widget.childName,
        "age": int.parse(widget.childAge),
        "prob": prob, // Menyimpan nilai probabilitas/score
        "confidence": confidence,
        "class": modelClass, // Normal / Stunting / Severely Stunted
        "image_url": imageUrl,
        // created_at biasanya default now() di database
      });

      if (!mounted) return;

      // PINDAH KE HALAMAN HASIL
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ResultPage(
            name: widget.childName,
            age: widget.childAge,
            previewPath: file.path,
            result: HeightResult(
              height: prob, // Placeholder untuk data teknis
              percentile: confidence * 100,
              status: modelClass,
            ),
          ),
        ),
      );

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // UI HALAMAN KAMERA (Yang sebelumnya hilang)
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Ambil Foto")),
      body: Center(
        child: _busy
            ? Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text("Sedang menganalisis...", style: TextStyle(fontSize: 16)),
          ],
        )
            : Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.camera_enhance_rounded,
                size: 100, color: Colors.grey),
            const SizedBox(height: 20),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 40),
              child: Text(
                "Pastikan seluruh tubuh anak terlihat jelas dan pencahayaan cukup.",
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 40),
            FilledButton.icon(
              onPressed: _takeAndSend,
              icon: const Icon(Icons.camera),
              label: const Text("Buka Kamera & Analisis"),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                    horizontal: 32, vertical: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/* ---------------- Hasil Deteksi ---------------- */
class ResultPage extends StatelessWidget {
  final String name, age, previewPath;
  final HeightResult result;

  const ResultPage({
    super.key,
    required this.name,
    required this.age,
    required this.result,
    required this.previewPath,
  });

  @override
  Widget build(BuildContext context) {
    // Tentukan warna berdasarkan status
    final isDanger = result.status.toLowerCase().contains("stunt");
    final statusColor = isDanger ? Colors.red : Colors.green;

    return Scaffold(
      appBar: AppBar(title: const Text('Hasil Analisis AI')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.file(File(previewPath), height: 300, fit: BoxFit.cover),
          ),
          const SizedBox(height: 20),

          // Card Hasil
          Card(
            elevation: 4,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  Text("Status Gizi", style: Theme.of(context).textTheme.labelLarge),
                  const SizedBox(height: 4),
                  Text(
                    result.status.toUpperCase(),
                    style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: statusColor
                    ),
                  ),
                  const Divider(height: 30),
                  Table(
                    columnWidths: const {0: FlexColumnWidth(1), 1: FlexColumnWidth(2)},
                    children: [
                      _row('Nama', name),
                      _row('Umur', '$age Tahun'),
                      _row('Akurasi AI', '${result.percentile.toStringAsFixed(1)}%'),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () => Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const InputPage()),
                    (_) => false),
            style: ElevatedButton.styleFrom(padding: const EdgeInsets.all(16)),
            child: const Text('Periksa Anak Lain'),
          ),
        ],
      ),
    );
  }

  TableRow _row(String label, String value) {
    return TableRow(children: [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(value),
      ),
    ]);
  }
}