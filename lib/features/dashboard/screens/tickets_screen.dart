import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../helpdesk/models/ticket.dart';
import '../../helpdesk/widgets/ticket_card.dart';
import '../models/admin_models.dart';
import '../widgets/admin_list.dart';
import 'ticket_screen.dart';

/// Every user's help desk tickets.
class TicketsScreen extends StatelessWidget {
  /// Preselects "me" or "unassigned".
  final String assignment;

  const TicketsScreen({super.key, this.assignment = ''});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tiket Bantuan'),
        backgroundColor: AppColors.secondary700,
      ),
      body: AdminList<AdminTicket>(
        path: 'helpdesk/tickets/',
        statsPath: 'helpdesk/tickets/stats/',
        read: AdminTicket.fromJson,
        initialQuery: {if (assignment.isNotEmpty) 'assignment': assignment},
        searchHint: 'Cari subjek atau pengirim',
        metrics: const [
          AdminMetricSpec('active', 'Tiket aktif'),
          AdminMetricSpec('unassigned', 'Belum diambil'),
          AdminMetricSpec('high_active', 'Prioritas tinggi aktif'),
          AdminMetricSpec('resolved_week', 'Selesai minggu ini'),
        ],
        filters: [
          AdminFilter.any('status', 'Status', {
            for (final status in TicketStatus.values) status.api: status.label,
          }),
          AdminFilter.any('priority', 'Prioritas', {
            for (final priority in TicketPriority.values)
              priority.api: priority.label,
          }),
          AdminFilter.any('assignment', 'Penanganan', const {
            'me': 'Saya pegang',
            'unassigned': 'Belum diambil',
            'others': 'Admin lain',
          }),
          AdminFilter('sort', 'Urutkan', {
            for (final sort in TicketSort.values) sort.api: sort.label,
          }),
        ],
        item: (context, ticket, reload) => TicketCard(
          ticket: ticket,
          showRequester: true,
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => AdminTicketScreen(ticketId: ticket.id),
              ),
            );
            reload();
          },
        ),
      ),
    );
  }
}
