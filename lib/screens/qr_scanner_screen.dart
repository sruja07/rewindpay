import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../models/risk_analysis_result.dart';
import '../services/dashboard_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/gradient_button.dart';
import 'payment_screen.dart';

/// Parsed RewindPay QR recipient details.
class _ParsedQrRecipient {
  const _ParsedQrRecipient({
    required this.name,
    required this.upiId,
  });

  final String name;
  final String upiId;
}

/// QR Scanner screen for Scan & Pay.
///
/// Opens the device camera via `mobile_scanner`, validates RewindPay QR codes,
/// shows recipient confirmation, and hands off to `PaymentScreen` for amount
/// entry and risk assessment (never executes a payment immediately on scan).
class QrScannerScreen extends StatefulWidget {
  QrScannerScreen({
    super.key,
    DashboardRepository? repository,
  }) : _repository = repository ?? MockDashboardRepository.instance;

  final DashboardRepository _repository;

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );

  bool _isProcessingScan = false;
  bool _torchEnabled = false;
  String? _scanError;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  _ParsedQrRecipient? _parseRewindPayQr(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    // 1. RewindPay URI: rewindpay://pay?pa=<upiId>&pn=<name>
    final uri = Uri.tryParse(trimmed);
    if (uri != null && uri.scheme.toLowerCase() == 'rewindpay') {
      final upiId = (uri.queryParameters['pa'] ?? '').trim();
      final name = (uri.queryParameters['pn'] ?? '').trim();
      if (upiId.isNotEmpty) {
        return _ParsedQrRecipient(
          name: name.isNotEmpty ? name : upiId.split('@').first,
          upiId: upiId,
        );
      }
    }

    // 2. JSON payload: {"app":"rewindpay","name":"...","upiId":"..."}
    if (trimmed.startsWith('{') && trimmed.endsWith('}')) {
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is Map<String, dynamic>) {
          final app = (decoded['app'] ?? '').toString().toLowerCase();
          final upiId =
              (decoded['upiId'] ?? decoded['pa'] ?? '').toString().trim();
          final name =
              (decoded['name'] ?? decoded['pn'] ?? '').toString().trim();
          if (app == 'rewindpay' && upiId.isNotEmpty) {
            return _ParsedQrRecipient(
              name: name.isNotEmpty ? name : upiId.split('@').first,
              upiId: upiId,
            );
          }
        }
      } catch (_) {
        return null;
      }
    }

    return null;
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_isProcessingScan) return;
    final rawValue = capture.barcodes
        .map((b) => b.rawValue)
        .firstWhere((v) => v != null && v.trim().isNotEmpty, orElse: () => null);
    if (rawValue == null) return;

    setState(() {
      _isProcessingScan = true;
      _scanError = null;
    });

    final parsed = _parseRewindPayQr(rawValue);
    if (parsed == null) {
      await _controller.stop();
      if (mounted) {
        setState(() {
          _scanError =
              'Invalid QR code. Please scan a valid RewindPay payment QR.';
        });
      }
      return;
    }

    await _controller.stop();
    if (!mounted) return;

    final proceed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.cardBorder,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: AppColors.softLavender,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.verified_user_rounded,
                      color: AppColors.primaryViolet,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Confirm Recipient',
                          style: TextStyle(
                            color: AppColors.text,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'RewindPay QR verified',
                          style: TextStyle(
                            color: AppColors.safeGreen,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      parsed.name,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      parsed.upiId,
                      style: const TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 13.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'You will enter the amount and run RewindPay risk assessment on the next screen.',
                style: TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 12.5,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),
              GradientPrimaryButton(
                label: 'Confirm & Pay',
                icon: const Icon(
                  Icons.arrow_forward_rounded,
                  size: 18,
                  color: Colors.white,
                ),
                onPressed: () => Navigator.of(sheetContext).pop(true),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.deepPurple,
                    side: const BorderSide(color: AppColors.cardBorder),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => Navigator.of(sheetContext).pop(false),
                  child: const Text(
                    'Scan Again',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );

    if (!mounted) return;

    if (proceed == true) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => PaymentScreen(
            repository: widget._repository,
            initialRecipient: '${parsed.name} (${parsed.upiId})',
            initialPurpose: 'QR Scan Payment',
            isQrPayment: true,
            qrMetadata: QrPaymentMetadata(
              rawPayload: rawValue,
              recipientName: parsed.name,
              upiId: parsed.upiId,
            ),
          ),
        ),
      );
    } else {
      await _resumeScanning();
    }
  }

  Future<void> _resumeScanning() async {
    setState(() {
      _isProcessingScan = false;
      _scanError = null;
    });
    await _controller.start();
  }

  void _showMyQrSheet() {
    final profile = widget._repository.profile.value;
    final qrPayload =
        'rewindpay://pay?pa=${Uri.encodeComponent(profile.accountHandle)}&pn=${Uri.encodeComponent(profile.displayName)}';

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.cardBorder,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'My RewindPay QR',
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${profile.displayName} • ${profile.accountHandle}',
                style: const TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: QrImageView(
                  data: qrPayload,
                  size: 180,
                  backgroundColor: Colors.white,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.deepPurple,
                    side: const BorderSide(color: AppColors.cardBorder),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  child: const Text(
                    'Close',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AppColors.headerGradient),
        ),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Scan & Pay',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'My QR',
            icon: const Icon(
              Icons.qr_code_2_rounded,
              color: Colors.white,
            ),
            onPressed: _showMyQrSheet,
          ),
          IconButton(
            tooltip: 'Toggle Flash',
            icon: Icon(
              _torchEnabled ? Icons.flash_on_rounded : Icons.flash_off_rounded,
              color: Colors.white,
            ),
            onPressed: () async {
              await _controller.toggleTorch();
              if (mounted) {
                setState(() => _torchEnabled = !_torchEnabled);
              }
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.softLavender,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.accentLavender.withValues(alpha: 0.7),
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.shield_outlined,
                      size: 18,
                      color: AppColors.deepPurple,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Point your camera at a RewindPay QR code. Risk assessment runs before any payment.',
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 12.5,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: _scanError != null
                      ? _ScannerMessageState(
                          icon: Icons.qr_code_2_rounded,
                          title: 'Unsupported QR Code',
                          message: _scanError!,
                          actionLabel: 'Scan Again',
                          onAction: _resumeScanning,
                        )
                      : Stack(
                          fit: StackFit.expand,
                          children: [
                            MobileScanner(
                              controller: _controller,
                              onDetect: _onDetect,
                              placeholderBuilder: (context) => const Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    CircularProgressIndicator(
                                      color: AppColors.primaryViolet,
                                    ),
                                    SizedBox(height: 12),
                                    Text(
                                      'Starting camera...',
                                      style: TextStyle(
                                        color: AppColors.secondaryText,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              errorBuilder: (context, error) {
                                final isPermissionDenied = error.errorCode ==
                                    MobileScannerErrorCode.permissionDenied;
                                return _ScannerMessageState(
                                  icon: Icons.videocam_off_outlined,
                                  title: isPermissionDenied
                                      ? 'Camera Permission Required'
                                      : 'Camera Unavailable',
                                  message: isPermissionDenied
                                      ? 'Please allow camera permission in Android Settings to scan RewindPay QR codes.'
                                      : 'Could not start the camera (${error.errorCode.name}).',
                                  actionLabel: 'Try Again',
                                  onAction: _resumeScanning,
                                );
                              },
                            ),
                            IgnorePointer(
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 220,
                                      height: 220,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(24),
                                        border: Border.all(
                                          color: Colors.white
                                              .withValues(alpha: 0.9),
                                          width: 3,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.black
                                            .withValues(alpha: 0.55),
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: const Text(
                                        'Align the RewindPay QR code inside the frame',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScannerMessageState extends StatelessWidget {
  const _ScannerMessageState({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.white,
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: const BoxDecoration(
              color: AppColors.softLavender,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 34, color: AppColors.primaryViolet),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: const TextStyle(
              color: AppColors.secondaryText,
              fontSize: 13.5,
              height: 1.45,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 22),
          GradientPrimaryButton(
            label: actionLabel,
            onPressed: onAction,
          ),
        ],
      ),
    );
  }
}
