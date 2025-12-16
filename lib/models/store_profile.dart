import 'package:hive/hive.dart';

part 'store_profile.g.dart';

@HiveType(typeId: 8)
class StoreProfile extends HiveObject {
  @HiveField(0)
  String storeName;

  @HiveField(1)
  String? ownerName;

  @HiveField(2)
  String? address;

  @HiveField(3)
  String? pinCode;

  @HiveField(4)
  String? phone;

  @HiveField(5)
  String? upiId;

  @HiveField(6)
  String? logoUrl;

  @HiveField(7)
  String? footerNote;

  @HiveField(8)
  String? invoicePrefix;

  @HiveField(9)
  String themeMode;  // 'light', 'dark', 'system'

  @HiveField(10)
  bool isPremium;

  @HiveField(11)
  DateTime lastUpdated;

  @HiveField(12)
  String? userEmail;

  StoreProfile({
    required this.storeName,
    this.ownerName,
    this.address,
    this.pinCode,
    this.phone,
    this.upiId,
    this.logoUrl,
    this.footerNote,
    this.invoicePrefix,
    this.themeMode = 'system',
    this.isPremium = false,
    String? userEmail,
  })  : lastUpdated = DateTime.now(),
        this.userEmail = userEmail;

  Map<String, dynamic> toJson() => {
        'store_name': storeName,
        'owner_name': ownerName,
        'address': address,
        'pin_code': pinCode,
        'phone': phone,
        'upi_id': upiId,
        'logo_url': logoUrl,
        'footer_note': footerNote,
        'invoice_prefix': invoicePrefix,
        'theme_mode': themeMode,
        'is_premium': isPremium,
        'last_updated': lastUpdated.toIso8601String(),
        'user_email': userEmail,
      };

  factory StoreProfile.fromJson(Map<String, dynamic> json) => StoreProfile(
        storeName: json['store_name'],
        ownerName: json['owner_name'],
        address: json['address'],
        pinCode: json['pin_code'],
        phone: json['phone'],
        upiId: json['upi_id'],
        logoUrl: json['logo_url'],
        footerNote: json['footer_note'],
        invoicePrefix: json['invoice_prefix'],
        themeMode: json['theme_mode'] ?? 'system',
        isPremium: json['is_premium'] ?? false,
        userEmail: json['user_email'],
      );
}
