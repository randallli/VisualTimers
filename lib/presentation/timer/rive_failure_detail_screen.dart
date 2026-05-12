import 'package:flutter/material.dart';

import '../../domain/timer/rive_failure_report.dart';

class RiveFailureDetailScreen extends StatelessWidget {
  const RiveFailureDetailScreen({
    required this.report,
    super.key,
  });

  final RiveFailureReport report;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Timer animation problem'),
      ),
      body: ListView(
        children: switch (report) {
          RiveLoadFailed(:final assetPath, :final errorMessage) => [
            ListTile(
              title: Text(assetPath),
              subtitle: const Text('Asset'),
            ),
            ListTile(
              title: Text(errorMessage ?? 'No further detail available'),
            ),
            const ListTile(
              title: Text('See assets/rive/README.md'),
              subtitle: Text('For authoring guidance'),
            ),
          ],
          RiveContractViolation(:final assetPath, :final missingMembers) => [
            ListTile(
              title: Text(assetPath),
              subtitle: const Text('Asset'),
            ),
            ..._buildContractRows(missingMembers),
          ],
        },
      ),
    );
  }

  List<Widget> _buildContractRows(List<String> missingMembers) {
    const canonicalOrder = ['progress', 'overtime', 'paused', 'finish', 'reset'];
    return canonicalOrder.map((memberName) {
      final isMissing = missingMembers.contains(memberName);
      return ListTile(
        title: Text(memberName),
        trailing: Icon(
          isMissing ? Icons.cancel : Icons.check_circle,
          color: isMissing ? Colors.red : Colors.green,
        ),
      );
    }).toList();
  }
}
