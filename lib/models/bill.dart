import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';
import 'bill_item.dart';

part 'bill.g.dart'; 

@HiveType(typeId: 6)
class Bill extends HiveObject {
  @HiveField(0)
  String billId;

  @HiveField(1)
  DateTime datetime;

  @HiveField(2)
  List<BillItem> items;

  @HiveField(3)
  double total;

  @HiveField(4)
  String? paymentMethod;

  @HiveField(5)
  DateTime lastUpdated;

  @HiveField(6)
  String? userEmail;

  Bill({
    String? billId,
    required this.datetime,
    required this.items,
    required this.total,
    this.paymentMethod,
    String? userEmail,
  })  : billId = billId ?? const Uuid().v4(),
        lastUpdated = DateTime.now(),
        userEmail = userEmail;

  Map<String, dynamic> toJson() => {
        'bill_id': billId,
        'datetime': datetime.toIso8601String(),
        'items': items.map((i) => i.toJson()).toList(),
        'total': total,
        'payment_method': paymentMethod,
        'last_updated': lastUpdated.toIso8601String(),
        'user_email': userEmail,
      };

  factory Bill.fromJson(Map<String, dynamic> json) => Bill(
        billId: json['bill_id'], // Ensure we keep ID from cloud
        datetime: DateTime.parse(json['datetime']),
        items: (json['items'] as List).map((i) => BillItem.fromJson(i)).toList(),
        total: (json['total'] as num).toDouble(),
        paymentMethod: json['payment_method'],
        userEmail: json['user_email'],
      );
}
