import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/api_exceptions.dart';
import '../../models/reservation.dart';
import '../../models/restaurant_table.dart';
import '../../state/auth_notifier.dart';
import '../../state/reservation_notifier.dart';
import '../../widgets/async_state_view.dart';

class BookingScreen extends StatefulWidget {
  const BookingScreen({super.key});

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  final _commentController = TextEditingController();
  final _promoController = TextEditingController();

  String? _selectedTableId;
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _selectedTime = const TimeOfDay(hour: 19, minute: 0);
  int _durationHours = 2;
  int _guestsCount = 2;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final user = context.read<AuthNotifier>().user;
      final notifier = context.read<ReservationNotifier>();
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        await notifier.loadTablesAndReservations(
          onlyClientId: (user != null && user.isClient) ? user.id : null,
        );
        if (mounted && notifier.tables.isNotEmpty) {
          setState(() {
            _selectedTableId ??= notifier.tables.first.id;
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    _promoController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 90)),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null) {
      setState(() => _selectedTime = picked);
    }
  }

  Future<void> _submitBooking() async {
    final auth = context.read<AuthNotifier>();
    final notifier = context.read<ReservationNotifier>();
    final user = auth.user;
    if (user == null) return;

    final tableMatches = notifier.tables.where((t) => t.id == _selectedTableId);
    if (tableMatches.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Выберите столик для бронирования')),
      );
      return;
    }

    final startDateTime = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );

    try {
      await notifier.createReservation(
        table: tableMatches.first,
        clientId: user.id,
        clubProfile: auth.clubProfile,
        startTime: startDateTime,
        durationHours: _durationHours,
        guestsCount: _guestsCount,
        comment: _commentController.text,
        reloadOnlyForClient: user.isClient,
      );

      if (mounted) {
        _commentController.clear();
        _promoController.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Столик успешно забронирован!')),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  String _formatDateTime(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$d.$m.${dt.year} $h:$min';
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthNotifier>();
    final notifier = context.watch<ReservationNotifier>();
    final user = auth.user;
    final isClient = user?.isClient ?? false;
    final theme = Theme.of(context);

    RestaurantTable? selectedTable;
    for (final t in notifier.tables) {
      if (t.id == _selectedTableId) {
        selectedTable = t;
        break;
      }
    }
    final maxCapacity = selectedTable?.capacity ?? 12;
    if (_guestsCount > maxCapacity) {
      _guestsCount = maxCapacity;
    }

    final totalDiscount = notifier.previewDiscountPercent(auth.clubProfile);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isClient ? 'Бронирование столика' : 'Управление бронями зала',
        ),
        actions: [
          IconButton(
            tooltip: 'Обновить',
            onPressed: () => notifier.loadTablesAndReservations(
              onlyClientId: isClient ? user?.id : null,
            ),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: AsyncStateView(
        isLoading: notifier.isLoading,
        errorMessage: notifier.errorMessage,
        isEmpty: notifier.tables.isEmpty,
        emptyTitle: 'Нет доступных столиков',
        emptySubtitle: 'Администратор ещё не добавил столики зала.',
        onRetry: () => notifier.loadTablesAndReservations(
          onlyClientId: isClient ? user?.id : null,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 860),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (isClient) ...[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Новая бронь столика',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 14),

                            DropdownButtonFormField<String>(
                              initialValue:
                                  notifier.tables.any(
                                    (t) => t.id == _selectedTableId,
                                  )
                                  ? _selectedTableId
                                  : null,
                              decoration: const InputDecoration(
                                labelText: 'Выберите столик и зону зала',
                                border: OutlineInputBorder(),
                              ),
                              items: notifier.tables
                                  .map(
                                    (t) => DropdownMenuItem(
                                      value: t.id,
                                      child: Text(t.displayTitle),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (val) {
                                setState(() => _selectedTableId = val);
                              },
                            ),
                            const SizedBox(height: 14),

                            Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: _pickDate,
                                  icon: const Icon(Icons.calendar_today),
                                  label: Text(
                                    'Дата: ${_selectedDate.day.toString().padLeft(2, '0')}.${_selectedDate.month.toString().padLeft(2, '0')}.${_selectedDate.year}',
                                  ),
                                ),
                                OutlinedButton.icon(
                                  onPressed: _pickTime,
                                  icon: const Icon(Icons.access_time),
                                  label: Text(
                                    'Время: ${_selectedTime.hour.toString().padLeft(2, '0')}:${_selectedTime.minute.toString().padLeft(2, '0')}',
                                  ),
                                ),
                                SizedBox(
                                  width: 170,
                                  child: DropdownButtonFormField<int>(
                                    initialValue: _durationHours,
                                    decoration: const InputDecoration(
                                      labelText: 'Длительность',
                                      border: OutlineInputBorder(),
                                      isDense: true,
                                    ),
                                    items: const [
                                      DropdownMenuItem(
                                        value: 1,
                                        child: Text('1 час'),
                                      ),
                                      DropdownMenuItem(
                                        value: 2,
                                        child: Text('2 часа'),
                                      ),
                                      DropdownMenuItem(
                                        value: 3,
                                        child: Text('3 часа'),
                                      ),
                                      DropdownMenuItem(
                                        value: 4,
                                        child: Text('4 часа'),
                                      ),
                                    ],
                                    onChanged: (v) {
                                      if (v != null) {
                                        setState(() => _durationHours = v);
                                      }
                                    },
                                  ),
                                ),
                                SizedBox(
                                  width: 150,
                                  child: DropdownButtonFormField<int>(
                                    initialValue: _guestsCount,
                                    decoration: const InputDecoration(
                                      labelText: 'Гостей',
                                      border: OutlineInputBorder(),
                                      isDense: true,
                                    ),
                                    items: List.generate(
                                      maxCapacity,
                                      (i) => DropdownMenuItem(
                                        value: i + 1,
                                        child: Text('${i + 1} чел.'),
                                      ),
                                    ),
                                    onChanged: (v) {
                                      if (v != null) {
                                        setState(() => _guestsCount = v);
                                      }
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),

                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _promoController,
                                    textCapitalization:
                                        TextCapitalization.characters,
                                    decoration: const InputDecoration(
                                      labelText:
                                          'Промокод к брони (необязательно)',
                                      hintText: 'BAMBOO10',
                                      border: OutlineInputBorder(),
                                      isDense: true,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                FilledButton.tonal(
                                  onPressed: () => notifier.applyPromoCode(
                                    _promoController.text,
                                  ),
                                  child: const Text('Проверить'),
                                ),
                              ],
                            ),
                            if (notifier.promoMessage != null) ...[
                              const SizedBox(height: 6),
                              Text(
                                notifier.promoMessage!,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: notifier.appliedPromo != null
                                      ? Colors.green.shade700
                                      : theme.colorScheme.error,
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),

                            TextField(
                              controller: _commentController,
                              decoration: const InputDecoration(
                                labelText:
                                    'Пожелания к столу (детский стул, у окна и т.д.)',
                                border: OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 14),

                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primaryContainer
                                    .withValues(alpha: 0.45),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.discount_outlined),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Закрепляемая скидка на визит по вашей клубной карте и промокоду: $totalDiscount%',
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),

                            Align(
                              alignment: Alignment.centerRight,
                              child: FilledButton.icon(
                                onPressed: notifier.isSubmitting
                                    ? null
                                    : _submitBooking,
                                icon: notifier.isSubmitting
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(Icons.event_available),
                                label: const Text('Забронировать столик'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  Text(
                    isClient
                        ? 'Мои бронирования'
                        : 'Все бронирования ресторана',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),

                  if (notifier.reservations.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Text(
                          'Активных и прошедших бронирований пока нет.',
                        ),
                      ),
                    )
                  else
                    ...notifier.reservations.map((res) {
                      final canCancel =
                          res.status == ReservationStatus.pending ||
                          res.status == ReservationStatus.confirmed;

                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Стол №${res.tableNumber ?? '?'} • ${res.guestsCount} чел.',
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                  ),
                                  Chip(
                                    label: Text(res.status.label),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Время: ${_formatDateTime(res.startTime)} — ${res.endTime.hour.toString().padLeft(2, '0')}:${res.endTime.minute.toString().padLeft(2, '0')}',
                              ),
                              if (!isClient && res.clientName != null)
                                Text('Гость: ${res.clientName}'),
                              if (res.appliedDiscountPercent > 0)
                                Text(
                                  'Закреплённая скидка: ${res.appliedDiscountPercent}%',
                                  style: TextStyle(
                                    color: Colors.green.shade700,
                                  ),
                                ),
                              if (res.comment.isNotEmpty)
                                Text('Комментарий: ${res.comment}'),
                              if (canCancel) ...[
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  children: [
                                    if (!isClient &&
                                        res.status == ReservationStatus.pending)
                                      FilledButton.tonal(
                                        onPressed: () =>
                                            notifier.updateReservationStatus(
                                              reservationId: res.id,
                                              status:
                                                  ReservationStatus.confirmed,
                                            ),
                                        child: const Text('Подтвердить'),
                                      ),
                                    if (!isClient &&
                                        res.status ==
                                            ReservationStatus.confirmed)
                                      FilledButton.tonal(
                                        onPressed: () =>
                                            notifier.updateReservationStatus(
                                              reservationId: res.id,
                                              status:
                                                  ReservationStatus.completed,
                                            ),
                                        child: const Text(
                                          'Гость пришёл / Завершить',
                                        ),
                                      ),
                                    OutlinedButton(
                                      onPressed: () =>
                                          notifier.updateReservationStatus(
                                            reservationId: res.id,
                                            status: ReservationStatus.cancelled,
                                            reloadOnlyClientId: isClient
                                                ? user?.id
                                                : null,
                                          ),
                                      child: const Text('Отменить бронь'),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
