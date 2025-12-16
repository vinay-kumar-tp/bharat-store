import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';  
import '../models/product.dart';
import '../models/bill.dart';
import '../models/store_profile.dart';
import 'supabase_service.dart';
import 'database_service.dart'; 

class SyncService {
  static const String _queueBoxName = 'sync_queue';
  late Box _queueBox;
  late DatabaseService _db; 

  SyncService(this._db);

  Future<void> init() async {
    // await SupabaseService.init(); // Already called in main
    _queueBox = await Hive.openBox(_queueBoxName);
    _listenToConnectivity();
  }

  void _listenToConnectivity() {
    Connectivity().onConnectivityChanged.listen((result) async {
       // onConnectivityChanged emits a List<ConnectivityResult> in newer versions or a single one in older.
       // The user requested ^6.1.0 which returns List<ConnectivityResult>.
       // We should check if any result is not none.
      bool isConnected = false;
      if (result is List<ConnectivityResult>) {
         isConnected = !result.contains(ConnectivityResult.none);
      } else {
         // Fallback if older version logic lingers, but type check handles it
         isConnected = result != ConnectivityResult.none;
      }
      
      if (isConnected && await _isPremium()) {
        await _handleOfflineQueue();
      }
    });
  }

  Future<bool> _isPremium() async {
    final profile = _db.getProfile(); 
    return profile?.isPremium ?? false;
  }

  // Full sync on login/start
  Future<void> initSync() async {
    if (!await _isPremium()) return;
    
    var connectivityResult = await Connectivity().checkConnectivity();
    bool isConnected = false;
     if (connectivityResult is List<ConnectivityResult>) {
         isConnected = !connectivityResult.contains(ConnectivityResult.none);
      } else {
         isConnected = connectivityResult != ConnectivityResult.none;
      }

    if (!isConnected) return;

    try {
      // Pull remote → merge local (last_updated wins)
      final remoteProducts = await SupabaseService.selectProducts();
      for (var remote in remoteProducts) {
        final local = _db.getProductByBarcode(remote.barcode);
        if (local == null || remote.lastUpdated.isAfter(local.lastUpdated)) {
          await _db.saveProduct(remote);
        }
      }

      // Similar for bills, profile
      final remoteBills = await SupabaseService.selectBills();
      for (var remote in remoteBills) {
        // Merge logic: upsert if newer
        await _db.saveBill(remote);
      }

      final remoteProfile = await SupabaseService.selectProfile();
      if (remoteProfile != null) await _db.saveProfile(remoteProfile);

      // Pull analytics if needed
      await _pushLocalChanges();  // Push any local deltas
    } catch (e) {
      print('Sync error: $e');
    }
  }

  // Push single change
  Future<void> pushChanges({required String type, required dynamic data}) async {
    if (!await _isPremium()) return;

     var connectivityResult = await Connectivity().checkConnectivity();
    bool isOnline = false;
     if (connectivityResult is List<ConnectivityResult>) {
         isOnline = !connectivityResult.contains(ConnectivityResult.none);
      } else {
         isOnline = connectivityResult != ConnectivityResult.none;
      }

    if (!isOnline) {
      // Queue offline
      await _queueBox.add({'type': type, 'data': data.toJson(), 'timestamp': DateTime.now()});
      return;
    }

    await _pushSingle(type, data);
  }

  Future<void> _pushSingle(String type, dynamic data) async {
    switch (type) {
      case 'product':
        // Product Logic
        final p = data as Product;
        // Try insert, if fail (unique constraint), update
        // Or check existence first. Supabase upsert is safer if ID is key.
        // Assuming upsert logic or user's provided logic "insertProduct ?? updateProduct"
        // But the provided logic was `insertProduct` returns Future<Product>.
        // Let's use update if insert fails or just upsert in SupabaseService?
        // User provided: await SupabaseService.insertProduct(data) ?? SupabaseService.updateProduct(data.barcode, data);
        // But insertProduct throws exception on duplicate usually.
        // I will just use upsert logic in SupabaseService if possible, but adhering to user prompt:
        try {
           await SupabaseService.insertProduct(p);
        } catch (e) {
           await SupabaseService.updateProduct(p.barcode, p);
        }
        break;
      case 'bill':
        await SupabaseService.insertBill(data as Bill);
        // Recompute & sync analytics
        await _syncAnalyticsAfterBill(data);
        break;
      case 'profile':
        await SupabaseService.upsertProfile(data as StoreProfile);
        break;
    }
  }

  Future<void> _handleOfflineQueue() async {
    for (var i = 0; i < _queueBox.length; i++) {
      final queued = _queueBox.getAt(i);
      if (queued != null) {
        // We need to reconstruct object from JSON based on type
        dynamic data;
        if (queued['type'] == 'product') data = Product.fromJson(Map<String,dynamic>.from(queued['data']));
        if (queued['type'] == 'bill') data = Bill.fromJson(Map<String,dynamic>.from(queued['data']));
        if (queued['type'] == 'profile') data = StoreProfile.fromJson(Map<String,dynamic>.from(queued['data']));
        
        if (data != null) {
             await _pushSingle(queued['type'], data);
        }
        _queueBox.deleteAt(i);
      }
    }
  }

  Future<void> _pushLocalChanges() async {
    // Push unsynced locals (add 'synced' flag to models if needed)
    final localProducts = await _db.getAllProducts();
    for (var p in localProducts) {
      // Logic to check if execution is needed? For now push all or rely on 'lastUpdated' check on server?
      // User says "Push any local deltas".
      await pushChanges(type: 'product', data: p);
    }
    // Similar for bills, profile
  }

  Future<void> _syncAnalyticsAfterBill(Bill bill) async {
    // Use your analytics_service.dart logic
    // e.g., insert daily revenue
    await SupabaseService.insertAnalyticsSummary(
      type: 'daily_revenue',
      date: bill.datetime,
      value: bill.total,
    );
    // More: top sellers, etc., batched
  }

  // One-time migration
  Future<void> migrateLocalToCloud() async {
    if (!await _isPremium()) return;
    await _pushLocalChanges();
  }
}
