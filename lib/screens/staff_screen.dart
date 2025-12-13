import 'package:flutter/material.dart';

// Simple model for Staff
class StaffMember {
  final String id;
  final String name;
  final String role; // 'Admin', 'Cashier', 'Manager'
  final bool isActive;

  StaffMember({
    required this.id,
    required this.name,
    required this.role,
    this.isActive = true,
  });
}

class StaffScreen extends StatefulWidget {
  const StaffScreen({super.key});

  @override
  State<StaffScreen> createState() => _StaffScreenState();
}

class _StaffScreenState extends State<StaffScreen> {
  // Mock Data for now as we don't have database support for staff yet
  final List<StaffMember> _staff = [
    StaffMember(id: '1', name: 'Vinay Kumar', role: 'Admin'),
    StaffMember(id: '2', name: 'Rahul Singer', role: 'Cashier'),
  ];

  void _addStaff() {
    // Show dialog to add staff (mock implementation)
    final nameController = TextEditingController();
    String role = 'Cashier';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Staff Member'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: role,
              items: ['Admin', 'Manager', 'Cashier']
                  .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                  .toList(),
              onChanged: (val) => role = val!,
              decoration: const InputDecoration(labelText: 'Role'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (nameController.text.isNotEmpty) {
                setState(() {
                  _staff.add(StaffMember(
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    name: nameController.text,
                    role: role,
                  ));
                });
                Navigator.pop(context);
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Staff Management')),
      floatingActionButton: FloatingActionButton(
        onPressed: _addStaff,
        child: const Icon(Icons.add),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _staff.length,
        itemBuilder: (context, index) {
          final member = _staff[index];
          return Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor:
                    Theme.of(context).colorScheme.primary.withOpacity(0.1),
                child: Text(member.name[0].toUpperCase()),
              ),
              title: Text(member.name,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(member.role),
              trailing: Switch(
                value: member.isActive,
                onChanged: (val) {
                  // Toggle active state
                  setState(() {
                    // re-creating list to trigger update for mock
                  });
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
