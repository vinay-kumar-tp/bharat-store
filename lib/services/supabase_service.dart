import 'package:supabase_flutter/supabase_flutter.dart';
import '../env.dart';  
import '../models/product.dart';  
import '../models/bill.dart';
import '../models/store_profile.dart';

class SupabaseService {
  static SupabaseClient? _client;
  static SupabaseClient get client => _client ??= Supabase.instance.client;

  static Future<void> init() async {
    await Supabase.initialize(
      url: supabaseUrl,
      anonKey: supabaseAnonKey,
    );
  }

  // Auth: Augment your Firebase with Supabase email/OTP
  static Future<void> signInWithOtp(String email) async {
    await client.auth.signInWithOtp(email: email);
  }

  static Future<void> verifyOtp(String token, String? phone) async {
    await client.auth.verifyOTP(type: OtpType.email, token: token);
  }

  static String? get currentUserEmail => client.auth.currentUser?.email;

  // CRUD for Products (adapt your Product fields)
  static Future<Product> insertProduct(Product product) async {
    final json = product.toJson();  
    json['user_email'] = currentUserEmail;
    final response = await client.from('products').insert(json).select();
    return Product.fromJson(response.first);  
  }

  static Future<List<Product>> selectProducts() async {
    final response = await client
        .from('products')
        .select()
        .eq('user_email', currentUserEmail!)
        .order('last_updated', ascending: false);
    return response.map((json) => Product.fromJson(json)).toList();
  }

  static Future<Product?> updateProduct(String barcode, Product updates) async {
    final json = updates.toJson();
    json['last_updated'] = DateTime.now().toIso8601String();
    final response = await client
        .from('products')
        .update(json)
        .eq('barcode', barcode)
        .eq('user_email', currentUserEmail!)
        .select();
    if (response.isNotEmpty) return Product.fromJson(response.first);
    return null;
  }

  static Future<void> deleteProduct(String barcode) async {
    await client
        .from('products')
        .delete()
        .eq('barcode', barcode)
        .eq('user_email', currentUserEmail!);
  }

  // Similar for Bills
  static Future<Bill> insertBill(Bill bill) async {
    final json = bill.toJson();
    json['user_email'] = currentUserEmail;
    final response = await client.from('bills').insert(json).select();
    return Bill.fromJson(response.first);
  }

  static Future<List<Bill>> selectBills({DateTime? since}) async {
    var query = client.from('bills').select().eq('user_email', currentUserEmail!);
    if (since != null) query = query.gt('datetime', since.toIso8601String());
    final response = await query.order('datetime', ascending: false);
    return response.map((json) => Bill.fromJson(json)).toList();
  }

  // For StoreProfile (singleton)
  static Future<StoreProfile?> selectProfile() async {
    final response = await client
        .from('store_profiles')
        .select()
        .eq('user_email', currentUserEmail!)
        .maybeSingle();
    if (response == null) return null;
    return StoreProfile.fromJson(response);
  }

  static Future<void> upsertProfile(StoreProfile profile) async {
    final json = profile.toJson();
    json['user_email'] = currentUserEmail;
    await client.from('store_profiles').upsert(json);
  }

  // Analytics: Insert summary
  static Future<void> insertAnalyticsSummary({
    required String type,
    required DateTime date,
    required double value,
    String? category,
  }) async {
    await client.from('analytics_summaries').insert({
      'type': type,
      'date': date.toIso8601String().split('T')[0],
      'value': value,
      'category': category,
      'user_email': currentUserEmail,
    });
  }

  // Realtime: Subscribe to bills (e.g., for multi-device)
  static Stream<List<Bill>> streamBills() {
    return client
        .from('bills')
        .stream(primaryKey: ['id'])
        .eq('user_email', currentUserEmail!)
        .map((data) => data.map((json) => Bill.fromJson(json)).toList());
  }
}
