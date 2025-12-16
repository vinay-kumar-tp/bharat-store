// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'store_profile.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class StoreProfileAdapter extends TypeAdapter<StoreProfile> {
  @override
  final int typeId = 8;

  @override
  StoreProfile read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return StoreProfile(
      storeName: fields[0] as String,
      ownerName: fields[1] as String?,
      address: fields[2] as String?,
      pinCode: fields[3] as String?,
      phone: fields[4] as String?,
      upiId: fields[5] as String?,
      logoUrl: fields[6] as String?,
      footerNote: fields[7] as String?,
      invoicePrefix: fields[8] as String?,
      themeMode: fields[9] as String,
      isPremium: fields[10] as bool,
      userEmail: fields[12] as String?,
    )..lastUpdated = fields[11] as DateTime;
  }

  @override
  void write(BinaryWriter writer, StoreProfile obj) {
    writer
      ..writeByte(13)
      ..writeByte(0)
      ..write(obj.storeName)
      ..writeByte(1)
      ..write(obj.ownerName)
      ..writeByte(2)
      ..write(obj.address)
      ..writeByte(3)
      ..write(obj.pinCode)
      ..writeByte(4)
      ..write(obj.phone)
      ..writeByte(5)
      ..write(obj.upiId)
      ..writeByte(6)
      ..write(obj.logoUrl)
      ..writeByte(7)
      ..write(obj.footerNote)
      ..writeByte(8)
      ..write(obj.invoicePrefix)
      ..writeByte(9)
      ..write(obj.themeMode)
      ..writeByte(10)
      ..write(obj.isPremium)
      ..writeByte(11)
      ..write(obj.lastUpdated)
      ..writeByte(12)
      ..write(obj.userEmail);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StoreProfileAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
