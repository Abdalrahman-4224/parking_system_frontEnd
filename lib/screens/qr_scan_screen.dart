import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class QrScanScreen extends StatefulWidget {
  final bool isActive;
  const QrScanScreen({super.key, required this.isActive});

  @override
  State<QrScanScreen> createState() => _QrScanScreenState();
}

class _QrScanScreenState extends State<QrScanScreen>
    with SingleTickerProviderStateMixin {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    autoStart: false,
  );
  bool _isFlashOn = false;
  bool _hasScanned = false; // Prevent multiple scans

  @override
  void initState() {
    super.initState();
    if (widget.isActive) {
      _controller.start();
    }
  }

  @override
  void didUpdateWidget(covariant QrScanScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive != oldWidget.isActive) {
      if (widget.isActive) {
        _controller.start();
      } else {
        _controller.stop();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_hasScanned) return;

    final List<Barcode> barcodes = capture.barcodes;
    for (final barcode in barcodes) {
      if (barcode.rawValue != null) {
        setState(() => _hasScanned = true);
        _showScanSuccessDialog(barcode.rawValue!);
        break;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // 1. Camera Layer
          MobileScanner(controller: _controller, onDetect: _onDetect),

          // 2. Overlay Layer (Darkened background with cutout)
          // Simplified overlay for performance
          Container(
            decoration: ShapeDecoration(
              shape: QrScannerOverlayShape(
                borderColor: const Color(0xFF667EEA),
                borderRadius: 24,
                borderLength: 30,
                borderWidth: 10,
                cutOutSize: 280,
              ),
            ),
          ),

          // 3. UI Layer (Buttons & Text)
          SafeArea(
            child: Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 20,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Flashlight
                      // Flashlight
                      GestureDetector(
                        onTap: () {
                          _controller.toggleTorch();
                          setState(() {
                            _isFlashOn = !_isFlashOn;
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _isFlashOn
                                ? const Color(0xFF667EEA)
                                : Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            _isFlashOn
                                ? Icons.flashlight_on
                                : Icons.flashlight_off,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                      ),

                      // Title
                      Text(
                        'مسح رمز QR',
                        style: GoogleFonts.cairo(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),

                      // Spacer
                      const SizedBox(width: 48),
                    ],
                  ),
                ),

                const SizedBox(height: 40),

                // Instructions
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    'وجه الدائرة نحو الرمز للمسح',
                    style: GoogleFonts.cairo(color: Colors.white, fontSize: 14),
                  ),
                ),

                const Spacer(),

                // Manual Entry Text
                Padding(
                  padding: const EdgeInsets.only(bottom: 40),
                  child: TextButton(
                    onPressed: _showManualEntryDialog,
                    child: Text(
                      'إدخال الرمز يدوياً',
                      style: GoogleFonts.cairo(
                        color: Colors.white.withValues(alpha: 0.8),
                        decoration: TextDecoration.underline,
                        decorationColor: Colors.white.withValues(alpha: 0.5),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showScanSuccessDialog(String code) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle, color: Color(0xFF00C853), size: 64),
            const SizedBox(height: 16),
            Text(
              'تم المسح بنجاح',
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'الرمز: $code',
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(color: Colors.grey[600]),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context); // Close dialog
                  setState(() => _hasScanned = false); // Reset scan
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF667EEA),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'حسناً',
                  style: GoogleFonts.cairo(color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showManualEntryDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              'إدخال الرمز',
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
            ),
            const SizedBox(width: 10),
            const Icon(Icons.edit, color: Color(0xFF667EEA), size: 24),
          ],
        ),
        content: TextField(
          textAlign: TextAlign.right,
          decoration: InputDecoration(
            hintText: 'أدخل رمز الموقف',
            hintStyle: GoogleFonts.cairo(color: Colors.grey),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('إلغاء', style: GoogleFonts.cairo(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'تأكيد',
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.bold,
                color: const Color(0xFF667EEA),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Custom Overlay Shape painter if package doesn't provide one cleanly or we want custom look
// Using MobileScanner's built-in ScannerOverlayShape is easier but checks imports?
// It seems `QrScannerOverlayShape` is from `qr_code_scanner` package usually.
// MobileScanner handles it differently, usually just overlaying widgets.
// I will create a simple CustomPainter to replicate the look for MobileScanner.

class QrScannerOverlayShape extends ShapeBorder {
  final Color borderColor;
  final double borderWidth;
  final Color overlayColor;
  final double borderRadius;
  final double borderLength;
  final double cutOutSize;
  final double cutOutBottomOffset;

  const QrScannerOverlayShape({
    this.borderColor = Colors.red,
    this.borderWidth = 10.0,
    this.overlayColor = const Color.fromRGBO(0, 0, 0, 80),
    this.borderRadius = 0,
    this.borderLength = 40,
    this.cutOutSize = 250,
    this.cutOutBottomOffset = 0,
  });

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) {
    return Path()
      ..fillType = PathFillType.evenOdd
      ..addPath(getOuterPath(rect), Offset.zero);
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    Path getLeftTopPath(Rect rect) {
      return Path()
        ..moveTo(rect.left, rect.bottom)
        ..lineTo(rect.left, rect.top)
        ..lineTo(rect.right, rect.top);
    }

    return getLeftTopPath(rect);
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final width = rect.width;
    final height = rect.height;
    final borderOffset = borderWidth / 2;
    final cutOutSizeLocal = cutOutSize;
    final cutOutBottomOffsetLocal = cutOutBottomOffset;

    final backgroundPaint = Paint()
      ..color = overlayColor
      ..style = PaintingStyle.fill;

    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth;

    final cutOutRect = Rect.fromLTWH(
      rect.left + width / 2 - cutOutSizeLocal / 2 + borderOffset,
      rect.top +
          height / 2 -
          cutOutSizeLocal / 2 +
          borderOffset -
          cutOutBottomOffsetLocal,
      cutOutSizeLocal - borderWidth,
      cutOutSizeLocal - borderWidth,
    );

    canvas
      ..saveLayer(rect, backgroundPaint)
      ..drawRect(rect, backgroundPaint)
      ..drawRRect(
        RRect.fromRectAndRadius(cutOutRect, Radius.circular(borderRadius)),
        Paint()..blendMode = BlendMode.clear,
      )
      ..restore();

    final borderPath = _getBorderPath(cutOutRect, borderLength, borderRadius);

    canvas.drawPath(borderPath, borderPaint);
  }

  Path _getBorderPath(Rect rect, double length, double radius) {
    final path = Path();
    // Top Left
    path.moveTo(rect.left, rect.top + length);
    path.lineTo(rect.left, rect.top + radius);
    path.quadraticBezierTo(rect.left, rect.top, rect.left + radius, rect.top);
    path.lineTo(rect.left + length, rect.top);

    // Top Right
    path.moveTo(rect.right - length, rect.top);
    path.lineTo(rect.right - radius, rect.top);
    path.quadraticBezierTo(rect.right, rect.top, rect.right, rect.top + radius);
    path.lineTo(rect.right, rect.top + length);

    // Bottom Right
    path.moveTo(rect.right, rect.bottom - length);
    path.lineTo(rect.right, rect.bottom - radius);
    path.quadraticBezierTo(
      rect.right,
      rect.bottom,
      rect.right - radius,
      rect.bottom,
    );
    path.lineTo(rect.right - length, rect.bottom);

    // Bottom Left
    path.moveTo(rect.left + length, rect.bottom);
    path.lineTo(rect.left + radius, rect.bottom);
    path.quadraticBezierTo(
      rect.left,
      rect.bottom,
      rect.left,
      rect.bottom - radius,
    );
    path.lineTo(rect.left, rect.bottom - length);

    return path;
  }

  @override
  ShapeBorder scale(double t) {
    return QrScannerOverlayShape(
      borderColor: borderColor,
      borderWidth: borderWidth * t,
      overlayColor: overlayColor,
      borderRadius: borderRadius * t,
      borderLength: borderLength * t,
      cutOutSize: cutOutSize * t,
      cutOutBottomOffset: cutOutBottomOffset * t,
    );
  }
}
