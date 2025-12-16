import 'package:flutter/material.dart';
import '../../services/database_service.dart';
import '../../services/sync_service.dart';
import '../../services/supabase_service.dart';
import '../../models/store_profile.dart';

class CloudSyncCard extends StatefulWidget {
  const CloudSyncCard({super.key});

  @override
  State<CloudSyncCard> createState() => _CloudSyncCardState();
}

class _CloudSyncCardState extends State<CloudSyncCard> {
  bool _isLoading = false;
  String? _userEmail;
  bool _isActive = false;
  DateTime? _lastSynced;
  
  final DatabaseService _db = DatabaseService();
  late SyncService _sync;

  @override
  void initState() {
    super.initState();
    _sync = SyncService(_db); // Normally this is injected, but this works
    _loadState();
  }

  Future<void> _loadState() async {
    final profile = _db.getProfile();
    setState(() {
      _isActive = profile?.isPremium ?? false;
      _userEmail = profile?.userEmail; // Or fetch from keySupabaseService.currentUserEmail
      _lastSynced = profile?.lastUpdated; // Simplification
    });
    
    // Check actual auth status
    final email = SupabaseService.currentUserEmail;
    if (email != null) {
      if (_userEmail != email) {
          // Update profile if needed
      }
      setState(() => _userEmail = email);
    }
  }

  Future<void> _handleToggle(bool value) async {
    if (value) {
      // User wants to enable sync
      if (_userEmail == null) {
        _showLoginDialog();
      } else {
        await _setPremium(true);
      }
    } else {
      // Disable sync
      await _setPremium(false);
    }
  }

  Future<void> _setPremium(bool premium) async {
      final profile = _db.getProfile() ?? StoreProfile(storeName: 'My Store');
      profile.isPremium = premium;
      profile.userEmail = _userEmail;
      await _db.saveProfile(profile);
      setState(() => _isActive = premium);
      if (premium) {
         await _sync.initSync();
      }
  }

  void _showLoginDialog() {
    final emailController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cloud Login'),
        content: TextField(
          controller: emailController,
          decoration: const InputDecoration(labelText: 'Enter Email'),
          keyboardType: TextInputType.emailAddress,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context); // Close email dialog
              await _sendOtp(emailController.text.trim());
            }, 
            child: const Text('Send OTP')
          ),
        ],
      ),
    );
  }

  Future<void> _sendOtp(String email) async {
    setState(() => _isLoading = true);
    try {
      await SupabaseService.signInWithOtp(email);
      _showOtpDialog(email);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showOtpDialog(String email) {
      final otpController = TextEditingController();
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
            title: const Text('Verify OTP'),
            content: TextField(
                controller: otpController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Enter 6-digit OTP'),
            ),
            actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                ElevatedButton(
                    onPressed: () async {
                        Navigator.pop(context);
                        await _verifyOtp(email, otpController.text.trim());
                    },
                    child: const Text('Verify'),
                )
            ],
        )
      );
  }

  Future<void> _verifyOtp(String email, String token) async {
      setState(() => _isLoading = true);
      try {
          await SupabaseService.verifyOtp(token, null);
          setState(() => _userEmail = email);
          await _setPremium(true);
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Login Success! Cloud Sync Active.')));
      } catch (e) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Verify failed: $e')));
      } finally {
          setState(() => _isLoading = false);
      }
  }

  Future<void> _backup() async {
      if (!_isActive) return;
      setState(() => _isLoading = true);
      try {
          await _sync.pushChanges(type: 'profile', data: _db.getProfile()!); // Example: force push
          // In reality, SyncService needs a 'forcePushAll'
          await _sync.migrateLocalToCloud(); // As per user script
          setState(() => _lastSynced = DateTime.now());
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Backup Complete')));
      } catch (e) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Backup Failed: $e')));
      } finally {
          setState(() => _isLoading = false);
      }
  }

    Future<void> _restore() async {
      if (!_isActive) return;
      setState(() => _isLoading = true);
      try {
          await _sync.initSync(); // Pulls remote
          setState(() => _lastSynced = DateTime.now());
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Restore Complete')));
      } catch (e) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Restore Failed: $e')));
      } finally {
          setState(() => _isLoading = false);
      }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.cloud_upload_outlined, color: Colors.blue),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Cloud Backup',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      if (_isLoading)
                        const SizedBox(height: 4, width: 24, child: LinearProgressIndicator())
                      else if (_isActive)
                        Text(
                          'Active • ${_userEmail ?? 'Unknown'}',
                          style: TextStyle(color: Colors.blue.shade700, fontSize: 12),
                          overflow: TextOverflow.ellipsis,
                        )
                      else
                        const Text(
                          'Inactive',
                          style: TextStyle(color: Colors.grey, fontSize: 12),
                        ),
                    ],
                  ),
                ),
                Switch(
                  value: _isActive,
                  onChanged: _handleToggle,
                  activeColor: Colors.blue,
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isActive ? _backup : null,
                    icon: const Icon(Icons.upload),
                    label: const Text('Backup'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isActive ? _restore : null,
                    icon: const Icon(Icons.download),
                    label: const Text('Restore'),
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),
              ],
            ),
            if (_lastSynced != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Center(
                  child: Text(
                    'Last synced: ${_formatDate(_lastSynced!)}',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
  
  String _formatDate(DateTime dt) {
      // Basic formatting
      return "${dt.year}-${dt.month}-${dt.day} ${dt.hour}:${dt.minute}";
  }
}
