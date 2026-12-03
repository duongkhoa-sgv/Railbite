import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../home/models/train.dart';
import '../state/ticket_provider.dart';

class CreateTicketScreen extends StatefulWidget {
  const CreateTicketScreen({super.key});

  @override
  State<CreateTicketScreen> createState() => _CreateTicketScreenState();
}

class _CreateTicketScreenState extends State<CreateTicketScreen> {
  final _formKey = GlobalKey<FormState>();
  final _pnr = TextEditingController();
  final _imageUrl = TextEditingController();
  final _coach = TextEditingController();
  final _seat = TextEditingController();

  Train? _train;
  TrainStop? _from;
  TrainStop? _to;
  DateTime? _date;
  String? _selectionError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<TicketProvider>().loadTrains();
      }
    });
  }

  @override
  void dispose() {
    _pnr.dispose();
    _imageUrl.dispose();
    _coach.dispose();
    _seat.dispose();
    super.dispose();
  }

  String _formatDate(DateTime d) {
    final month = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$month-$day';
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  void _selectTrain(Train train) {
    setState(() {
      _train = train;
      _from = null;
      _to = null;
    });
    context.read<TicketProvider>().loadStops(train.id);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_train == null || _from == null || _to == null || _date == null) {
      setState(
        () => _selectionError = 'Vui lòng chọn tàu, ga đi, ga đến và ngày đi.',
      );
      return;
    }
    setState(() => _selectionError = null);

    final provider = context.read<TicketProvider>();
    final created = await provider.createTicket(
      pnrNumber: _pnr.text,
      imageUrl: _imageUrl.text,
      trainId: _train!.id,
      fromStopId: _from!.id,
      toStopId: _to!.id,
      travelDate: _formatDate(_date!),
      coach: _coach.text,
      seatNumber: _seat.text,
    );
    if (!mounted) return;

    if (created != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã tạo vé. Hãy xác nhận vé trong danh sách.')),
      );
      context.pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.errorMessage ?? 'Không tạo được vé.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TicketProvider>();
    final colors = Theme.of(context).colorScheme;
    final titleStyle = Theme.of(context).textTheme.titleSmall?.copyWith(
      fontWeight: FontWeight.w700,
    );

    final stops = provider.stops;
    final toOptions = _from == null
        ? stops
        : stops.where((s) => s.stopOrder > _from!.stopOrder).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Thêm vé')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _pnr,
              decoration: const InputDecoration(labelText: 'Số PNR'),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Vui lòng nhập số PNR'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _imageUrl,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Link ảnh vé (URL)',
                hintText: 'https://...',
              ),
              validator: (v) {
                final value = v?.trim() ?? '';
                if (value.isEmpty) return 'Vui lòng nhập link ảnh vé';
                if (!value.startsWith('http')) return 'Link phải bắt đầu bằng http';
                return null;
              },
            ),
            const SizedBox(height: 20),
            Text('Chọn tàu', style: titleStyle),
            const SizedBox(height: 8),
            if (provider.trains.isEmpty && provider.isLoading)
              const LinearProgressIndicator()
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: provider.trains.map((train) {
                  return ChoiceChip(
                    label: Text('${train.trainNumber} · ${train.trainName}'),
                    selected: _train?.id == train.id,
                    onSelected: (_) => _selectTrain(train),
                  );
                }).toList(),
              ),
            if (_train != null) ...[
              const SizedBox(height: 20),
              Text('Ga đi', style: titleStyle),
              const SizedBox(height: 8),
              if (stops.isEmpty && provider.isLoading)
                const LinearProgressIndicator()
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: stops.map((stop) {
                    return ChoiceChip(
                      label: Text(stop.stationName),
                      selected: _from?.id == stop.id,
                      onSelected: (_) => setState(() {
                        _from = stop;
                        if (_to != null && _to!.stopOrder <= stop.stopOrder) {
                          _to = null;
                        }
                      }),
                    );
                  }).toList(),
                ),
              const SizedBox(height: 20),
              Text('Ga đến', style: titleStyle),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: toOptions.map((stop) {
                  return ChoiceChip(
                    label: Text(stop.stationName),
                    selected: _to?.id == stop.id,
                    onSelected: (_) => setState(() => _to = stop),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_today),
              label: Text(
                _date == null ? 'Chọn ngày đi' : 'Ngày đi: ${_formatDate(_date!)}',
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _coach,
                    decoration: const InputDecoration(labelText: 'Toa (tùy chọn)'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _seat,
                    decoration: const InputDecoration(labelText: 'Ghế (tùy chọn)'),
                  ),
                ),
              ],
            ),
            if (_selectionError != null) ...[
              const SizedBox(height: 12),
              Text(_selectionError!, style: TextStyle(color: colors.error)),
            ],
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: provider.isLoading ? null : _submit,
              icon: const Icon(Icons.save),
              label: const Text('Lưu vé'),
            ),
          ],
        ),
      ),
    );
  }
}