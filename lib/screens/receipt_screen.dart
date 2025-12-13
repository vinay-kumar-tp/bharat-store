import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';

class ReceiptScreen extends StatefulWidget {
  final List<Map<String, dynamic>> cartItems;
  final double total;
  final Function(String paymentMethod, String? transactionId) onPaymentSuccess;

  const ReceiptScreen({
    super.key,
    required this.cartItems,
    required this.total,
    required this.onPaymentSuccess,
  });

  @override
  State<ReceiptScreen> createState() => _ReceiptScreenState();
}

class _ReceiptScreenState extends State<ReceiptScreen> {
  late TextEditingController _amountController;
  final TextEditingController _txnIdController =
      TextEditingController(); // Added
  String? _selectedPaymentMethod;
  bool _isProcessingPayment = false;

  final List<PaymentMethod> paymentMethods = [
    PaymentMethod(
      name: 'Google Pay',
      icon: '🔵',
      upiId: 'merchant@googleplay',
      color: const Color(0xFF4285F4),
      description: 'Quick & Secure',
    ),
    PaymentMethod(
      name: 'PhonePe',
      icon: '💜',
      upiId: 'merchant@ybl',
      color: const Color(0xFF5E2D84),
      description: 'Cashback Offers',
    ),
    PaymentMethod(
      name: 'Paytm',
      icon: '🔵',
      upiId: 'merchant@paytm',
      color: const Color(0xFF002970),
      description: 'Fast Payment',
    ),
    PaymentMethod(
      name: 'BHIM',
      icon: '🏦',
      upiId: 'merchant@okaxis',
      color: const Color(0xFF1F4E78),
      description: 'Government App',
    ),
    PaymentMethod(
      name: 'WhatsApp Pay',
      icon: '💬',
      upiId: 'merchant@whatsapp',
      color: const Color(0xFF25D366),
      description: 'Simple & Easy',
    ),
    PaymentMethod(
      name: 'Cash',
      icon: '💵',
      upiId: null,
      color: const Color(0xFF4CAF50),
      description: 'Pay at Counter',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _amountController =
        TextEditingController(text: (widget.total / 100).toStringAsFixed(2));
  }

  @override
  void dispose() {
    _amountController.dispose();
    _txnIdController.dispose();
    super.dispose();
  }

  String _generateQRData() {
    final amount = (widget.total / 100).toStringAsFixed(2);
    final upiId = _selectedPaymentMethod != null
        ? paymentMethods
            .firstWhere((m) => m.name == _selectedPaymentMethod)
            .upiId
        : 'merchant@upi';

    if (upiId == null) return ''; // For Cash payment

    return 'upi://pay?pa=$upiId&pn=Kirana%20Store&am=$amount&tr=${DateTime.now().millisecondsSinceEpoch}&tn=Bill%20Payment';
  }

  void _completePayment() {
    if (_selectedPaymentMethod == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a payment method')),
      );
      return;
    }

    if (_selectedPaymentMethod != 'Cash' && _txnIdController.text.isEmpty) {
      // Validate Transaction ID for online payments
      // Making it optional if user doesn't have it, but prompted?
      // User requirement: "and the transaction id if they have paid it through the online like using the upi etc"
      // I'll make it mandatory for better record keeping, or warn.
      // Let's make it mandatory for now as per "there should be no flaws".
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter Transaction ID / UTR')),
      );
      return;
    }

    setState(() => _isProcessingPayment = true);

    // Simulate payment processing
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() => _isProcessingPayment = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Payment successful!')),
        );
        widget.onPaymentSuccess(_selectedPaymentMethod!,
            _selectedPaymentMethod == 'Cash' ? null : _txnIdController.text);
        Navigator.pop(context);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final dateTime = DateTime.now();
    final formattedDate = DateFormat('dd/MM/yyyy').format(dateTime);
    final formattedTime = DateFormat('HH:mm:ss').format(dateTime);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Receipt & Payment'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Shop Header with Logo
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  // Shop Logo/Icon
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue,
                      borderRadius: BorderRadius.circular(50),
                    ),
                    child: const Icon(
                      Icons.storefront,
                      size: 40,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Kirana Store',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Bill Date: $formattedDate | Time: $formattedTime',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Order Summary
            const Text(
              'Order Summary',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),

            // Items list
            Card(
              child: Column(
                children: [
                  ...widget.cartItems.map((item) {
                    final product = item['product'];
                    final quantity = item['quantity'];
                    final pricePerUnit = item['pricePerUnit'];
                    final itemTotal = (pricePerUnit * quantity).toInt();

                    return Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: Colors.grey.shade200),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  product.name,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  '$quantity ${product.unit}',
                                  style: TextStyle(
                                      color: Colors.grey.shade600,
                                      fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '₹${(pricePerUnit / 100).toStringAsFixed(2)}',
                            style: TextStyle(color: Colors.grey.shade600),
                          ),
                          const SizedBox(width: 16),
                          Text(
                            '₹${(itemTotal / 100).toStringAsFixed(2)}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Total section (No Tax)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total Amount:',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    '₹${(widget.total / 100).toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),

            // Payment Method Selection
            const Text(
              'Select Payment Method',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.0,
              ),
              itemCount: paymentMethods.length,
              itemBuilder: (context, index) {
                final method = paymentMethods[index];
                final isSelected = _selectedPaymentMethod == method.name;
                return GestureDetector(
                  onTap: () {
                    setState(() => _selectedPaymentMethod = method.name);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: isSelected ? method.color : Colors.grey.shade300,
                        width: isSelected ? 3 : 2,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      color: isSelected
                          ? method.color.withOpacity(0.1)
                          : Colors.white,
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: method.color.withOpacity(0.3),
                                blurRadius: 8,
                                spreadRadius: 2,
                              )
                            ]
                          : [],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Large icon
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: method.color.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(method.icon,
                              style: const TextStyle(fontSize: 36)),
                        ),
                        const SizedBox(height: 12),
                        // Payment method name
                        Text(
                          method.name,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight:
                                isSelected ? FontWeight.bold : FontWeight.w600,
                            color: isSelected ? method.color : Colors.black,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),
                        // Description
                        Text(
                          method.description,
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade600,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        // Check mark if selected
                        if (isSelected)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: method.color,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.check,
                                color: Colors.white,
                                size: 16,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 30),

            // QR Code for UPI Payments
            if (_selectedPaymentMethod != null &&
                _selectedPaymentMethod != 'Cash' &&
                _generateQRData().isNotEmpty)
              Column(
                children: [
                  const Text(
                    'Scan QR Code to Pay',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: QrImageView(
                      data: _generateQRData(),
                      version: QrVersions.auto,
                      size: 200.0,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Amount: ₹${(widget.total / 100).toStringAsFixed(2)}',
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 20),
                  // Transaction ID Input
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextField(
                      controller: _txnIdController,
                      decoration: const InputDecoration(
                        labelText: 'Enter Transaction ID / UTR',
                        border: OutlineInputBorder(),
                        helperText: 'Required for online payments',
                        prefixIcon: Icon(Icons.receipt_long),
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
                ],
              ),

            // Complete Payment Button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _isProcessingPayment ? null : _completePayment,
                child: _isProcessingPayment
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Text('Complete Payment'),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton(
                onPressed:
                    _isProcessingPayment ? null : () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
            ),
            const SizedBox(height: 24),

            // Footer
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  const Icon(Icons.favorite, color: Colors.red, size: 24),
                  const SizedBox(height: 8),
                  const Text(
                    'Thank You for Shopping!',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Visit Again Soon',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PaymentMethod {
  final String name;
  final String icon;
  final String? upiId;
  final Color color;
  final String description;

  PaymentMethod({
    required this.name,
    required this.icon,
    this.upiId,
    required this.color,
    required this.description,
  });
}
