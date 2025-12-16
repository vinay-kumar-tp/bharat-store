// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'product.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class ProductAdapter extends TypeAdapter<Product> {
  @override
  final int typeId = 0;

  @override
  Product read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Product(
      id: fields[0] as String?,
      barcode: fields[1] as String,
      sku: fields[2] as String?,
      name: fields[3] as String,
      brand: fields[4] as String?,
      description: fields[5] as String?,
      unit: fields[6] as String,
      defaultPrice: fields[7] as int,
      taxRate: fields[8] as double?,
      quantityInStock: fields[9] as double,
      images: (fields[10] as List).cast<String>(),
      source: fields[11] as ProductSource,
      createdAt: fields[12] as DateTime?,
      updatedAt: fields[13] as DateTime?,
      ingredients: fields[14] as String?,
      nutritionScore: fields[15] as String?,
      ecoScore: fields[16] as String?,
      lowStockLimit: fields[17] as double,
      lastUpdated: fields[18] as DateTime?,
      userEmail: fields[19] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, Product obj) {
    writer
      ..writeByte(20)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.barcode)
      ..writeByte(2)
      ..write(obj.sku)
      ..writeByte(3)
      ..write(obj.name)
      ..writeByte(4)
      ..write(obj.brand)
      ..writeByte(5)
      ..write(obj.description)
      ..writeByte(6)
      ..write(obj.unit)
      ..writeByte(7)
      ..write(obj.defaultPrice)
      ..writeByte(8)
      ..write(obj.taxRate)
      ..writeByte(9)
      ..write(obj.quantityInStock)
      ..writeByte(10)
      ..write(obj.images)
      ..writeByte(11)
      ..write(obj.source)
      ..writeByte(12)
      ..write(obj.createdAt)
      ..writeByte(13)
      ..write(obj.updatedAt)
      ..writeByte(14)
      ..write(obj.ingredients)
      ..writeByte(15)
      ..write(obj.nutritionScore)
      ..writeByte(16)
      ..write(obj.ecoScore)
      ..writeByte(17)
      ..write(obj.lowStockLimit)
      ..writeByte(18)
      ..write(obj.lastUpdated)
      ..writeByte(19)
      ..write(obj.userEmail);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProductAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class CartItemAdapter extends TypeAdapter<CartItem> {
  @override
  final int typeId = 2;

  @override
  CartItem read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return CartItem(
      productId: fields[0] as String,
      quantity: fields[1] as double,
      pricePerUnit: fields[2] as int,
      addedAt: fields[3] as DateTime?,
      productName: fields[4] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, CartItem obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.productId)
      ..writeByte(1)
      ..write(obj.quantity)
      ..writeByte(2)
      ..write(obj.pricePerUnit)
      ..writeByte(3)
      ..write(obj.addedAt)
      ..writeByte(4)
      ..write(obj.productName);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CartItemAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class TransactionAdapter extends TypeAdapter<Transaction> {
  @override
  final int typeId = 3;

  @override
  Transaction read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Transaction(
      id: fields[0] as String?,
      items: (fields[1] as List).cast<CartItem>(),
      totalAmount: fields[2] as int,
      taxAmount: fields[3] as int,
      timestamp: fields[4] as DateTime?,
      notes: fields[5] as String?,
      customerId: fields[6] as String?,
      paymentMethod: fields[7] as String?,
      externalTransactionId: fields[8] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, Transaction obj) {
    writer
      ..writeByte(9)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.items)
      ..writeByte(2)
      ..write(obj.totalAmount)
      ..writeByte(3)
      ..write(obj.taxAmount)
      ..writeByte(4)
      ..write(obj.timestamp)
      ..writeByte(5)
      ..write(obj.notes)
      ..writeByte(6)
      ..write(obj.customerId)
      ..writeByte(7)
      ..write(obj.paymentMethod)
      ..writeByte(8)
      ..write(obj.externalTransactionId);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TransactionAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class ProductSourceAdapter extends TypeAdapter<ProductSource> {
  @override
  final int typeId = 1;

  @override
  ProductSource read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return ProductSource.local;
      case 1:
        return ProductSource.openFoodFacts;
      case 2:
        return ProductSource.upcSearch;
      case 3:
        return ProductSource.manual;
      default:
        return ProductSource.local;
    }
  }

  @override
  void write(BinaryWriter writer, ProductSource obj) {
    switch (obj) {
      case ProductSource.local:
        writer.writeByte(0);
        break;
      case ProductSource.openFoodFacts:
        writer.writeByte(1);
        break;
      case ProductSource.upcSearch:
        writer.writeByte(2);
        break;
      case ProductSource.manual:
        writer.writeByte(3);
        break;
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProductSourceAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
