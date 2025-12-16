import 'package:hive/hive.dart';

part 'bill_item.g.dart';

@HiveType(typeId: 7)
class BillItem extends HiveObject {
  @HiveField(0)
  String productBarcode;

  @HiveField(1)
  double qty;

  @HiveField(2)
  String unit;

  @HiveField(3)
  double price;

  BillItem({
    required this.productBarcode,
    required this.qty,
    required this.unit,
    required this.price,
  });

  // From your CartItem (assuming dynamic or specific type if avail)
  factory BillItem.fromCartItem(dynamic cartItem) => BillItem(
        productBarcode: cartItem.productId,
        qty: cartItem.quantity.toDouble(), // Ensure double
        unit: 'unit',  // Todo: Fetch from product if possible, default 'unit'
        price: cartItem.pricePerUnit.toDouble(),
      );

  Map<String, dynamic> toJson() => {
        'barcode': productBarcode,
        'qty': qty,
        'unit': unit,
        'price': price,
      };

  factory BillItem.fromJson(Map<String, dynamic> json) => BillItem(
        productBarcode: json['barcode'],
        qty: (json['qty'] as num).toDouble(),
        unit: json['unit'],
        price: (json['price'] as num).toDouble(),
      );
}
