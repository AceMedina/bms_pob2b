import 'package:flutter/material.dart';
import '../../widgets/portal_widgets.dart';

class SettingsView extends StatelessWidget {
  final String fullName;
  final String position;

  const SettingsView({
    super.key,
    required this.fullName,
    required this.position,
  });

  @override
  Widget build(BuildContext context) => ModuleScaffold(
        title: 'User Settings',
        child: Column(
          children: [
            const CircleAvatar(
              radius: 34,
              backgroundColor: navy,
              child: Icon(Icons.person, color: Colors.white, size: 36),
            ),
            const SizedBox(height: 12),
            Text(
              fullName,
              style: const TextStyle(
                color: navy,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              position.toUpperCase(),
              style: const TextStyle(
                color: Colors.black54,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 20),
            TextFormField(
              initialValue: fullName,
              decoration: const InputDecoration(
                labelText: 'Full Name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              initialValue: position.toUpperCase(),
              readOnly: true,
              decoration: const InputDecoration(
                labelText: 'Official Position',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            Align(
              alignment: Alignment.centerRight,
              child: PrimaryPillButton(
                label: 'Save Changes',
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Settings saved locally for this demo.'),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
}