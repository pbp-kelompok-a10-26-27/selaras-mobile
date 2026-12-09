import 'package:flutter/material.dart';

import '../widgets/ticket_detail_view.dart';

/// A ticket on its own page. The route argument is the ticket's id.
class TicketDetailScreen extends StatelessWidget {
  const TicketDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final id = ModalRoute.of(context)!.settings.arguments! as String;
    return TicketDetailView(
      ticketId: id,
      onDeleted: () => Navigator.pop(context),
    );
  }
}
