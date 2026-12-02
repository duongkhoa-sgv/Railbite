import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/state_views.dart';
import '../models/ticket.dart';
import '../state/ticket_provider.dart';

class TicketsScreen extends StatefulWidget {
  const TicketsScreen({super.key});

  @override
  State<TicketsScreen> createState() => _TicketsScreenState();
}

class _TicketsScreenState extends State<TicketsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<TicketProvider>().loadTickets();
      }
    });
  }

  Future<void> _confirm(Ticket ticket) async {
    final provider = context.read<TicketProvider>();
    final ok = await provider.confirmTicket(ticket.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Đã xác nhận vé ${ticket.pnrNumber}'
              : (provider.errorMessage ?? 'Không xác nhận được vé.'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TicketProvider>();
    final tickets = provider.tickets;

    Widget body;
    if (provider.isLoading && tickets.isEmpty) {
      body = const Center(child: CircularProgressIndicator());
    } else if (provider.errorMessage != null && tickets.isEmpty) {
      body = ErrorState(
        message: provider.errorMessage!,
        onRetry: provider.loadTickets,
      );
    } else if (tickets.isEmpty) {
      body = const EmptyState(
        icon: Icons.confirmation_number_outlined,
        message: 'Bạn chưa có vé nào.',
      );
    } else {
      body = RefreshIndicator(
        onRefresh: provider.loadTickets,
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
          itemCount: tickets.length,
          itemBuilder: (context, index) => _TicketCard(
            ticket: tickets[index],
            busy: provider.isLoading,
            onConfirm: () => _confirm(tickets[index]),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Vé của tôi')),
      body: body,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/home/tickets/new'),
        icon: const Icon(Icons.add),
        label: const Text('Thêm vé'),
      ),
    );
  }
}

class _TicketCard extends StatelessWidget {
  const _TicketCard({
    required this.ticket,
    required this.busy,
    required this.onConfirm,
  });

  final Ticket ticket;
  final bool busy;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final seat = [
      if (ticket.coach != null && ticket.coach!.isNotEmpty)
        'Toa ${ticket.coach}',
      if (ticket.seatNumber != null && ticket.seatNumber!.isNotEmpty)
        'Ghế ${ticket.seatNumber}',
    ].join(' · ');

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.confirmation_number, color: colors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'PNR ${ticket.pnrNumber}',
                    style: text.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Chip(
                  label: Text(
                    ticket.isConfirmed ? 'Đã xác nhận' : 'Chưa xác nhận',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('${ticket.trainNumber} · ${ticket.trainName}'),
            const SizedBox(height: 4),
            Text(ticket.routeLabel),
            const SizedBox(height: 4),
            Text(
              'Ngày đi: ${ticket.travelDate}',
              style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
            ),
            if (seat.isNotEmpty)
              Text(
                seat,
                style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
              ),
            if (!ticket.isConfirmed) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: busy ? null : onConfirm,
                  icon: const Icon(Icons.check),
                  label: const Text('Xác nhận vé'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}