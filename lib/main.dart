import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Membuat status bar dan navigation bar menyatu dengan warna website (dark #0B0F19)
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Color(0xFF0B0F19),
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: Color(0xFF0B0F19),
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Jashubstore',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF4F46E5),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const WebViewScreen(),
    );
  }
}

class WebViewScreen extends StatefulWidget {
  const WebViewScreen({super.key});

  @override
  State<WebViewScreen> createState() => _WebViewScreenState();
}

class _WebViewScreenState extends State<WebViewScreen> {
  late final WebViewController _controller;
  bool _isLoading = true;
  double _progress = 0.0;
  bool _hasError = false;
  
  // Variabel untuk melacak waktu tombol back ditekan
  DateTime? _lastPressedAt;

  @override
  void initState() {
    super.initState();
    _initWebView();
  }

  void _initWebView() {
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted) // Wajib untuk HTML Obfuscator
      ..setBackgroundColor(const Color(0xFF0B0F19)) // Warna background menyatu
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (String url) {
            setState(() {
              _isLoading = true;
              _hasError = false;
            });
          },
          onProgress: (int progress) {
            setState(() {
              _progress = progress / 100;
            });
          },
          onPageFinished: (String url) {
            setState(() {
              _isLoading = false;
              _progress = 0.0;
            });
          },
          onWebResourceError: (WebResourceError error) {
            // Deteksi jika tidak ada koneksi internet / server offline
            if (error.errorType == WebResourceErrorType.hostLookup ||
                error.errorType == WebResourceErrorType.connect ||
                error.errorType == WebResourceErrorType.timeout) {
              setState(() {
                _hasError = true;
                _isLoading = false;
              });
            }
            debugPrint('Web Error: ${error.description}');
          },
        ),
      );

    // Mengaktifkan swipe gesture untuk back/forward khusus iOS
    if (_controller.platform is WebKitWebViewController) {
      (_controller.platform as WebKitWebViewController)
          .setAllowsBackForwardNavigationGestures(true);
    }

    _controller.loadRequest(Uri.parse('https://jashubsmm.web.id'));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false, // Menahan gesture back agar tidak langsung keluar app
      onPopInvokedWithResult: (bool didPop, dynamic result) async {
        if (didPop) return;
        
        // Periksa jika webview bisa mundur halaman
        if (await _controller.canGoBack()) {
          await _controller.goBack();
        } else {
          // Double tap back-to-exit untuk mencegah keluar aplikasi secara tidak sengaja
          final now = DateTime.now();
          if (_lastPressedAt == null || 
              now.difference(_lastPressedAt!) > const Duration(seconds: 2)) {
            _lastPressedAt = now;
            
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Row(
                    children: [
                      Icon(Icons.exit_to_app, color: Colors.white),
                      SizedBox(width: 10),
                      Text(
                        'Tekan sekali lagi untuk keluar',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                  duration: const Duration(seconds: 2),
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: const Color(0xFF1E293B), // Dark slate
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  margin: const EdgeInsets.all(20),
                ),
              );
            }
          } else {
            // Jika ditekan kembali dalam 2 detik, keluar bersih
            await SystemNavigator.pop();
          }
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF0B0F19),
        // Menggunakan LayoutBuilder agar responsif terhadap ukuran layar
        body: LayoutBuilder(
          builder: (context, constraints) {
            // Jika lebar layar > 800px (Tablet atau mode Landscape), kita batasi lebarnya agar UI tidak melebar canggung
            final bool isTablet = constraints.maxWidth > 800;
            
            return Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: isTablet ? 800 : double.infinity,
                ),
                child: SafeArea(
                  bottom: false,
                  child: Container(
                    decoration: BoxDecoration(
                      boxShadow: isTablet
                        ? [
                            const BoxShadow(
                              color: Color.fromRGBO(0, 0, 0, 0.5),
                              blurRadius: 20,
                              offset: Offset(0, 5),
                            )
                          ]
                        : null,
                  ),
                  child: Stack(
                    children: [
                      // WebView Utama
                      if (!_hasError) WebViewWidget(controller: _controller),
                      
                      // Tampilan offline jika koneksi internet terputus
                      if (_hasError)
                        Container(
                          color: const Color(0xFF0B0F19),
                          width: double.infinity,
                          height: double.infinity,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.wifi_off_rounded,
                                size: 80,
                                color: Color(0xFFEF4444),
                              ),
                              const SizedBox(height: 20),
                              const Text(
                                'Koneksi Terputus',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 10),
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 40),
                                child: Text(
                                  'Pastikan perangkat Anda terhubung ke internet lalu coba lagi.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 30),
                              ElevatedButton.icon(
                                onPressed: () {
                                  setState(() {
                                    _hasError = false;
                                    _isLoading = true;
                                  });
                                  _controller.reload();
                                },
                                icon: const Icon(Icons.refresh),
                                label: const Text('Coba Lagi'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF4F46E5),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 24,
                                    vertical: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                      // Progress Bar Tipis di Bagian Paling Atas (Modern)
                      if (_isLoading && _progress > 0.0 && _progress < 1.0)
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          child: LinearProgressIndicator(
                            value: _progress,
                            backgroundColor: Colors.transparent,
                            color: const Color(0xFF4F46E5),
                            minHeight: 3,
                          ),
                        ),

                      // Circular progress saat awal memuat halaman
                      if (_isLoading && _progress == 0.0)
                        const Center(
                          child: CircularProgressIndicator(
                            color: Color(0xFF4F46E5),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
          },
        ),
      ),
    );
  }
}


