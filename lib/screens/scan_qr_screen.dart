import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:qr_code_scanner/qr_code_scanner.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/friends_service.dart';

/// Screen to scan friend's QR code and send friend request
class ScanQRScreen extends StatefulWidget {
  const ScanQRScreen({super.key});

  @override
  State<ScanQRScreen> createState() => _ScanQRScreenState();
}

class _ScanQRScreenState extends State<ScanQRScreen> {
  final GlobalKey qrKey = GlobalKey(debugLabel: 'QR');
  QRViewController? controller;
  final _friendsService = FriendsService();
  bool _isProcessing = false;

  @override
  void dispose() {
    controller?.dispose();
    super.dispose();
  }

  void _onQRViewCreated(QRViewController controller) {
    this.controller = controller;
    controller.scannedDataStream.listen((scanData) {
      if (_isProcessing) return;
      _processScan(scanData.code);
    });
  }

  Future<void> _processScan(String? code) async {
    if (code == null || _isProcessing) return;
    
    setState(() => _isProcessing = true);

    try {
      // Parse QR code: ecoloop://addfriend/{userId}
      if (!code.startsWith('ecoloop://addfriend/')) {
        _showError('Invalid QR code');
        return;
      }

      final friendId = code.replaceFirst('ecoloop://addfriend/', '');
      final currentUser = FirebaseAuth.instance.currentUser;
      
      if (currentUser == null) {
        _showError('Please sign in first');
        return;
      }

      if (friendId == currentUser.uid) {
        _showError('You cannot add yourself as a friend');
        return;
      }

      // Send friend request
      final result = await _friendsService.sendFriendRequest(
        senderId: currentUser.uid,
        senderName: currentUser.displayName ?? 'User',
        senderPhoto: currentUser.photoURL,
        receiverId: friendId,
      );

      if (mounted) {
        if (result.success) {
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result.message),
              backgroundColor: Theme.of(context).colorScheme.primary,
            ),
          );
        } else {
          _showError(result.message);
        }
      }
    } catch (e) {
      _showError('Failed to process QR code');
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.error,
      ),
    );
    setState(() => _isProcessing = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Scan QR Code',
          style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
      ),
      body: Stack(
        children: [
          QRView(
            key: qrKey,
            onQRViewCreated: _onQRViewCreated,
            overlay: QrScannerOverlayShape(
              borderColor: Theme.of(context).colorScheme.primary,
              borderRadius: 16,
              borderLength: 30,
              borderWidth: 10,
              cutOutSize: 300,
            ),
          ),
          if (_isProcessing)
            Container(
              color: Colors.black54,
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            ),
        ],
      ),
    );
  }
}
