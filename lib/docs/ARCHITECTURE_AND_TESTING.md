# Architecture & Testing Guide

## 🏗️ System Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    KHATABOOK BARCODE APP                    │
└─────────────────────────────────────────────────────────────┘

┌──────────────────────┐
│  UI LAYER (Screens)  │
├──────────────────────┤
│ • BarcodeScannerUI   │
│ • InventoryUI        │
│ • BillingUI          │
│ • ReportsUI          │
│ • ProductDetailUI    │
│ • AddProductUI       │
└──────────┬───────────┘
           │
┌──────────▼──────────────────┐
│  SERVICE LAYER              │
├─────────────────────────────┤
│ • DatabaseService           │  (Local Hive DB)
│ • ProductLookupService      │  (API Integration)
│ • ExportService             │  (CSV/Backup)
└──────────┬────────┬──────┬──┘
           │        │      │
    ┌──────▼─┐  ┌──▼──┐  ┌▼──────────┐
    │  Hive  │  │ HTTP │  │ File I/O  │
    │  DB    │  │/Dio  │  │ (CSV)     │
    └────────┘  └──────┘  └───────────┘
                   │
                   │
        ┌──────────┴──────────┐
        │                     │
    ┌───▼────┐        ┌──────▼─────┐
    │OpenFood│        │ UPC Search  │
    │Facts   │        │ API         │
    │API     │        └─────────────┘
    └────────┘
```

## 📊 Data Flow Diagram

```
BARCODE SCAN
    │
    ▼
┌──────────────────────┐
│ Lookup Service       │
│ (ProductLookup)      │
└──────────┬───────────┘
           │
    ┌──────┴──────┐
    │             │
    ▼             ▼
┌────────┐   ┌────────┐
│ Local  │   │ Remote │
│ DB     │   │ APIs   │
│(Hive)  │   │        │
└───┬────┘   └────┬───┘
    │             │
    ├─(Found)─┐   │
    │         │   │
    │    ┌────▼──▼──────┐
    │    │ Cache Result │
    │    │ to Local DB  │
    │    └────┬─────────┘
    │         │
    └─────┬───┘
          │
          ▼
    ┌──────────────┐
    │ Product      │
    │ Found        │
    └──┬───────────┘
       │
       ├─(Inventory Mode)──▶ ProductDetailScreen
       │
       └─(Checkout Mode)──▶ Add to CartItem
                              │
                              ▼
                        ┌──────────────┐
                        │ Shopping Cart│
                        │  (List)      │
                        └──┬───────────┘
                           │
                           ▼
                    ┌─────────────────┐
                    │ Complete Sale   │
                    │ (Transaction)   │
                    └─────────────────┘
```

## 🔄 State Management Flow

```
Main App (Navigation Bar)
    │
    ├─ InventoryScreen
    │  └─ DatabaseService.getAllProducts()
    │     └─ ListView with Product cards
    │
    ├─ BillingScreen
    │  └─ DatabaseService.getCartItems()
    │     └─ Cart list + Totals
    │
    └─ ReportsScreen
       └─ DatabaseService.getTransactions()
          └─ Analytics + Charts

Note: Using setState for simplicity, can upgrade to Provider/Riverpod
```

## 🧪 Testing Guide

### Unit Tests

```dart
// test/services/product_lookup_test.dart

void main() {
  group('ProductLookupService', () {
    late ProductLookupService lookupService;

    setUp(() {
      lookupService = ProductLookupService();
    });

    test('Returns local product if barcode exists', () async {
      // Arrange
      final testBarcode = '5099751015397';
      
      // Act
      final product = await lookupService.lookupProduct(testBarcode);
      
      // Assert
      expect(product, isNotNull);
      expect(product!.source, equals(ProductSource.local));
    });

    test('Queries OpenFoodFacts for unknown barcode', () async {
      // Arrange
      final testBarcode = '5099751015397'; // Real food barcode
      
      // Act
      final product = await lookupService.lookupProduct(testBarcode);
      
      // Assert
      expect(product, isNotNull);
      expect([ProductSource.openFoodFacts, ProductSource.local],
        contains(product!.source));
    });

    test('Caches API results for offline use', () async {
      // Arrange
      final testBarcode = '5099751015397';
      
      // Act - First call (API)
      final product1 = await lookupService.lookupProduct(testBarcode);
      
      // Act - Second call (should be cached)
      final product2 = await lookupService.lookupProduct(testBarcode);
      
      // Assert
      expect(product1!.id, equals(product2!.id));
    });
  });
}
```

### Widget Tests

```dart
// test/screens/barcode_scanner_test.dart

void main() {
  group('BarcodeScannerScreen', () {
    testWidgets('Shows camera view', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: BarcodeScannerScreen()),
      );

      expect(find.byType(MobileScanner), findsOneWidget);
      expect(find.byIcon(Icons.flash_off), findsOneWidget);
    });

    testWidgets('Displays status text', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: BarcodeScannerScreen()),
      );

      expect(find.text('Ready to scan...'), findsOneWidget);
    });

    testWidgets('Shows product not found dialog', (WidgetTester tester) async {
      // Simulate barcode scan that returns nothing
      // This would require mocking mobile_scanner
    });
  });
}
```

### Integration Tests

```dart
// test_driver/app_test.dart

void main() {
  group('Full Khatabook Barcode Flow', () {
    late FlutterDriver driver;

    setUpAll(() async {
      driver = await FlutterDriver.connect();
    });

    tearDownAll(() async {
      await driver.close();
    });

    test('Complete inventory to billing flow', () async {
      // 1. Navigate to inventory
      await driver.tap(find.byIcon(Icons.inventory));
      await driver.pumpAndSettle();

      // 2. Tap add product
      await driver.tap(find.byIcon(Icons.add));
      await driver.pumpAndSettle();

      // 3. Enter product manually
      await driver.tap(find.byType(TextField).first);
      await driver.enterText(find.byType(TextField).first, '5099751015397');
      
      // 4. Save product
      await driver.tap(find.byText('Save Product'));
      await driver.pumpAndSettle();

      // 5. Navigate to billing
      await driver.tap(find.byIcon(Icons.receipt));
      await driver.pumpAndSettle();

      // 6. Scan item
      await driver.tap(find.byIcon(Icons.qr_code));
      // ... simulate scan

      // 7. Complete sale
      await driver.tap(find.byText('Complete Sale'));
      await driver.pumpAndSettle();

      // 8. Verify transaction shows
      expect(
        find.text('Transaction Complete'),
        findsOneWidget,
      );
    });
  });
}
```

## 🧪 Manual Testing Checklist

### Barcode Scanning
- [ ] Scan EAN-13 barcode (food) → Lookup works
- [ ] Scan Code128 barcode → Lookup works
- [ ] Scan invalid barcode → Manual entry shows
- [ ] Flashlight toggle works
- [ ] Close button returns to previous screen
- [ ] Status text updates during lookup

### Product Management
- [ ] Add product via scanner → Shows API results
- [ ] Edit scanned product → Fields editable
- [ ] Save changes → Data persists
- [ ] Search filters correctly
- [ ] Sort by name/price/stock
- [ ] Bulk import from CSV
- [ ] Delete product → Removed from list
- [ ] Refresh from API → Updates info

### Inventory
- [ ] View all products listed
- [ ] Stock indicators show correctly (In Stock, Low, Out)
- [ ] Search by barcode finds product
- [ ] Search by brand filters
- [ ] Statistics update (total, low stock, out of stock)
- [ ] Add 1000 products → Still responsive

### Billing
- [ ] Scan item → Adds to cart
- [ ] Change quantity → Updates total
- [ ] Remove item → Recalculates
- [ ] Complete sale → Transaction saved
- [ ] Stock decremented after sale
- [ ] Tax calculated correctly (18% on ₹100 = ₹118 total)
- [ ] Multiple items taxed individually
- [ ] Transaction appears in Reports

### Reports
- [ ] Date range picker works
- [ ] Sales total calculated correctly
- [ ] Tax breakdown accurate
- [ ] Top products list showing
- [ ] Transaction list sorted by date
- [ ] Inventory metrics display
- [ ] Low stock items highlighted

### Offline
- [ ] Disable network
- [ ] Scan product added before → Works instantly
- [ ] Disable network
- [ ] Complete sale → Transaction saves locally
- [ ] Enable network
- [ ] View reports → All history still there
- [ ] Export CSV → Works offline

### Data Export
- [ ] Export products CSV → File created
- [ ] CSV opens in spreadsheet app
- [ ] Export transactions CSV → Includes dates, amounts
- [ ] Import products CSV → Bulk add works
- [ ] Create backup → All data included

### UI/UX
- [ ] All buttons responsive
- [ ] Text readable in all themes
- [ ] Images load properly (or show placeholder)
- [ ] No crashes on rapid tapping
- [ ] Proper error messages
- [ ] Loading indicators show

---

## 🐛 Debugging Tips

### Enable Verbose Logging
```bash
flutter run -v 2>&1 | grep -E "(Lookup|API|Cache|Save)"
```

### Check Hive Database
```dart
// In main or any screen
print('Hive path: ${Hive.path}');
print('Products in DB: ${DatabaseService().getProductCount()}');
```

### Monitor API Calls
```dart
// Add to product_lookup_service.dart at top
const String _debug = 'ProductLookup';

// Then in methods
print('[$_debug] Querying OpenFoodFacts for $barcode');
```

### Test Specific Barcode
```dart
// In add_product_screen.dart, hardcode for testing
_barcodeController.text = '5099751015397'; // Maggi (known food product)
```

### Force API Call
```dart
// Delete local product to force API lookup
await DatabaseService().deleteProduct(productId);

// Then scan same barcode - will hit API
```

---

## 📈 Performance Profiling

### Timeline Profiler
```bash
# Record performance
flutter run --profile

# In DevTools: Select 'Performance' tab
# Perform actions and observe:
# - Frame time (should be <16ms for 60fps)
# - CPU usage
# - Memory usage
```

### Memory Profile
```bash
flutter run --profile

# In DevTools: Select 'Memory' tab
# Check:
# - Initial memory
# - After adding 100 products
# - After 50 transactions
# - After large CSV import
```

### Network Profile
```bash
# Monitor API calls in DevTools
# Check:
# - OpenFoodFacts response time
# - UPC Search response time
# - Cache hit vs miss ratio
```

---

## ✅ Release Checklist

Before deploying:
- [ ] All tests passing
- [ ] No console errors/warnings
- [ ] Tested on real device (iOS + Android)
- [ ] Barcode scanning works reliably
- [ ] OpenFoodFacts lookup tested with real barcodes
- [ ] Offline mode tested (scan cached product with no network)
- [ ] Cart and checkout works
- [ ] Transactions save and persist
- [ ] CSV export works
- [ ] Reports show correct data
- [ ] App permissions requested properly
- [ ] Camera permission dialog appears
- [ ] No hardcoded test data
- [ ] Version bumped in pubspec.yaml
- [ ] Privacy policy written
- [ ] OpenFoodFacts attribution included

---

## 📚 Additional Resources

- **Flutter Testing**: https://flutter.dev/docs/testing
- **Hive Documentation**: https://docs.hivedb.dev/
- **Mobile Scanner**: https://pub.dev/packages/mobile_scanner
- **Flutter DevTools**: https://flutter.dev/docs/development/tools/devtools

---

**Testing ensures reliability. Quality code = Happy users!**
