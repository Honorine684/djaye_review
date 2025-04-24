import 'package:flutter/material.dart';

class TimeSlot {
  TimeOfDay start;
  TimeOfDay end;

  TimeSlot({required this.start, required this.end});

  String format(BuildContext context) {
    return '${_formatTime(start)}-${_formatTime(end)}';
  }

  String _formatTime(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}h${time.minute.toString().padLeft(2, '0')}';
  }
}

class DaySchedule {
  bool isOpen;
  List<TimeSlot> slots;

  DaySchedule({
    this.isOpen = false,
    List<TimeSlot>? slotsParam,
  }) : slots = slotsParam ??
            [
              TimeSlot(
                  start: TimeOfDay(hour: 8, minute: 0),
                  end: TimeOfDay(hour: 18, minute: 0))
            ];

  void addSlot(TimeSlot slot) => slots.add(slot);
  void removeSlot(int index) => slots.removeAt(index);

  String formatDay(BuildContext context) {
    return slots.map((slot) => slot.format(context)).join(', ');
  }
}

class HoursManager {
  final Map<String, DaySchedule> schedules;

  HoursManager()
      : schedules = {
          'Lundi': DaySchedule(),
          'Mardi': DaySchedule(),
          'Mercredi': DaySchedule(),
          'Jeudi': DaySchedule(),
          'Vendredi': DaySchedule(),
          'Samedi': DaySchedule(isOpen: false),
          'Dimanche': DaySchedule(isOpen: false),
        };

  String getFormattedSchedule(BuildContext context) {
    final buffer = StringBuffer();
    bool hasOpenDay = false;

    schedules.forEach((day, schedule) {
      if (schedule.isOpen && schedule.slots.isNotEmpty) {
        buffer.write('$day: ${schedule.formatDay(context)} | ');
        print("$day: formaté comme ${schedule.formatDay(context)}");
        hasOpenDay = true;
      }
    });

    if (!hasOpenDay) {
      return 'Aucun horaire défini';
    }

    String result = buffer.toString();
    if (result.endsWith(' | ')) {
      result = result.substring(0, result.length - 3);
    }

    return result;
  }
}

class Pickavailablehours extends StatefulWidget {
  final ValueChanged<HoursManager>? onHoursChanged;
  final HoursManager? initialHours;

  const Pickavailablehours({
    super.key,
    this.onHoursChanged,
    this.initialHours,
  });

  @override
  PickavailablehoursState createState() => PickavailablehoursState();
}

class PickavailablehoursState extends State<Pickavailablehours> {
  final TextEditingController _hoursController = TextEditingController();
  late HoursManager _hoursManager;

  @override
  void initState() {
    super.initState();
    _hoursManager = widget.initialHours ?? HoursManager();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateField();
    });
  }

  void _updateField() {
    if (!mounted) return;

    final text = _hoursManager.getFormattedSchedule(context);
    print("Mise à jour du champ: $text");

    setState(() {
      _hoursController.text = text;
    });

    widget.onHoursChanged?.call(_hoursManager);
  }

  Future<void> _showHoursPicker(BuildContext context) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SingleChildScrollView(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Container(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Horaires d\'ouverture',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    ..._hoursManager.schedules.entries.map((entry) {
                      final day = entry.key;
                      final schedule = entry.value;

                      return ExpansionTile(
                        title: Row(
                          children: [
                            Checkbox(
                              value: schedule.isOpen,
                              onChanged: (value) {
                                setModalState(() {
                                  schedule.isOpen = value ?? false;
                                  if (value == true && schedule.slots.isEmpty) {
                                    schedule.addSlot(TimeSlot(
                                        start:
                                            const TimeOfDay(hour: 8, minute: 0),
                                        end: const TimeOfDay(
                                            hour: 18, minute: 0)));
                                  }
                                });
                              },
                            ),
                            Text(day),
                          ],
                        ),
                        initiallyExpanded: schedule.isOpen,
                        children: [
                          ...List<Widget>.from(schedule.slots.map((slot) {
                            final index = schedule.slots.indexOf(slot);
                            return Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 16.0),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: TextButton(
                                      onPressed: () async {
                                        final newSlot =
                                            await _editTimeSlot(context, slot);
                                        if (newSlot != null) {
                                          setModalState(() {
                                            schedule.slots[index] = newSlot;
                                          });
                                        }
                                      },
                                      child: Text(
                                        slot.format(context),
                                        style: const TextStyle(
                                            color: Colors.black87),
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete,
                                        color: Colors.red),
                                    onPressed: () {
                                      setModalState(() {
                                        schedule.removeSlot(index);
                                        if (schedule.slots.isEmpty) {
                                          schedule.isOpen = false;
                                        }
                                      });
                                    },
                                  ),
                                ],
                              ),
                            );
                          }).toList()),
                          Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF228B22),
                                foregroundColor: Colors.white,
                                minimumSize: const Size(double.infinity, 40),
                              ),
                              onPressed: () async {
                                final newSlot = await _editTimeSlot(
                                    context,
                                    TimeSlot(
                                        start:
                                            const TimeOfDay(hour: 8, minute: 0),
                                        end: const TimeOfDay(
                                            hour: 18, minute: 0)));
                                if (newSlot != null) {
                                  setModalState(() {
                                    schedule.isOpen = true;
                                    schedule.addSlot(newSlot);
                                    print(
                                        "Après ajout: ${schedule.slots.length} créneaux");
                                    print(
                                        "Jour formaté: ${schedule.formatDay(context)}");
                                  });
                                }
                              },
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: const [
                                  Icon(Icons.add, size: 18),
                                  SizedBox(width: 8),
                                  Text('Ajouter un créneau'),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                      );
                    }),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF228B22),
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 50),
                      ),
                      onPressed: () {
                        Navigator.pop(context, true);
                      },
                      child: const Text('Enregistrer les horaires',
                          style: TextStyle(fontSize: 16)),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    ).then((result) {
      if (result == true) {
        setState(() {});
        _updateField();
      }
    });
  }

  Future<TimeSlot?> _editTimeSlot(
      BuildContext context, TimeSlot initialSlot) async {
    TimeOfDay start = initialSlot.start;
    TimeOfDay end = initialSlot.end;

    bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(builder: (context, setState) {
          return AlertDialog(
            title: const Text('Modifier créneau'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  title: const Text('Début'),
                  trailing: TextButton(
                    onPressed: () async {
                      final time = await showTimePicker(
                          context: context, initialTime: start);
                      if (time != null) {
                        setState(() {
                          start = time;
                        });
                      }
                    },
                    child: Text(
                      _formatTime(start),
                      style: const TextStyle(color: Color(0xFF228B22)),
                    ),
                  ),
                ),
                ListTile(
                  title: const Text('Fin'),
                  trailing: TextButton(
                    onPressed: () async {
                      final time = await showTimePicker(
                        context: context,
                        initialTime: end,
                      );
                      if (time != null) {
                        setState(() {
                          end = time;
                        });
                      }
                    },
                    child: Text(
                      _formatTime(end),
                      style: const TextStyle(color: Color(0xFF228B22)),
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                child:
                    const Text('Annuler', style: TextStyle(color: Colors.red)),
                onPressed: () => Navigator.pop(context, false),
              ),
              TextButton(
                child: const Text('Valider',
                    style: TextStyle(color: Color(0xFF228B22))),
                onPressed: () {
                  Navigator.pop(context, true);
                },
              ),
            ],
          );
        });
      },
    );

    return confirmed == true ? TimeSlot(start: start, end: end) : null;
  }

  String _formatTime(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}h${time.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 300),
      tween: Tween<double>(begin: 0.95, end: 1),
      curve: Curves.easeOut,
      builder: (context, scale, child) {
        return Transform.scale(
          scale: scale,
          child: child,
        );
      },
      child: AnimatedSize(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: TextFormField(
            controller: _hoursController,
            maxLines: null,
            readOnly: true,
            onTap: () => _showHoursPicker(context).then((_) => _updateField()),
            decoration: InputDecoration(
              labelText: 'Horaires d\'ouverture',
              hintText: 'ex: Lundi: 8h-12h, 14h-18h | Mardi: 9h-17h',
              suffixIcon: IconButton(
                icon: const Icon(Icons.access_time, color: Color(0xFF228B22)),
                onPressed: () =>
                    _showHoursPicker(context).then((_) => _updateField()),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    const BorderSide(color: Color(0xFF228B22), width: 2),
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            ),
          ),
        ),
      ),
    );
  }
}
