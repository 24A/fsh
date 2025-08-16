// lib/screens/day_view_screen.dart
// A new screen dedicated to showing the hourly view and event form for a single day.

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_calendar/calendar.dart';
import 'package:uuid/uuid.dart'; 
import '../models/event_model.dart';
import '../widgets/custom_drawer.dart'; // Import the custom drawer
import '../widgets/events_data_source.dart';

class DayViewScreen extends StatefulWidget {
  final DateTime initialDate;
  final Event? eventToEdit;

  const DayViewScreen({
    super.key, 
    required this.initialDate, 
    this.eventToEdit,
  });

  @override
  State<DayViewScreen> createState() => _DayViewScreenState();
}

class _DayViewScreenState extends State<DayViewScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final User? _currentUser = FirebaseAuth.instance.currentUser;
  
  late DateTime _selectedDate;

  final Map<String, Color> _colorOptions = {
    'Red': Colors.red, 'Blue': Colors.blue, 'Green': Colors.green,
    'Orange': Colors.orange, 'Purple': Colors.purple,
  };

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.initialDate;
    if (widget.eventToEdit != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showAddOrEditEventModal(event: widget.eventToEdit);
      });
    }
  }

  void _showAddOrEditEventModal({Event? event, DateTime? tappedDate}) {
    if (_currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Error: Not signed in.'), backgroundColor: Colors.red));
      return;
    }
    final String userId = _currentUser.uid;
    final bool isEditing = event != null;

    final TextEditingController eventNameController = TextEditingController(text: isEditing ? event.eventName : '');
    TimeOfDay? selectedStartTime = isEditing ? TimeOfDay.fromDateTime(event.eventTime) : (tappedDate != null ? TimeOfDay.fromDateTime(tappedDate) : null);
    TimeOfDay? selectedEndTime = isEditing ? TimeOfDay.fromDateTime(event.endTime) : (tappedDate != null ? TimeOfDay.fromDateTime(tappedDate.add(const Duration(hours: 1))) : null);
    Color selectedColor = isEditing && _colorOptions.containsValue(event.color) ? event.color : _colorOptions.values.first;
    bool setAsReminder = isEditing ? event.isReminder : false;

    String recurrenceOption = 'Does not repeat';
    int recurrenceDuration = 4;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            
            Future<void> saveEvent() async {
              if (eventNameController.text.isEmpty || selectedStartTime == null || selectedEndTime == null) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please fill all fields.'), backgroundColor: Colors.redAccent));
                return;
              }

              final startDateTime = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day, selectedStartTime!.hour, selectedStartTime!.minute);
              var endDateTime = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day, selectedEndTime!.hour, selectedEndTime!.minute);

              if (endDateTime.isBefore(startDateTime)) {
                endDateTime = endDateTime.add(const Duration(days: 1));
              }

              if (endDateTime == startDateTime) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('End time must be after start time.'), backgroundColor: Colors.redAccent));
                return;
              }

              final userEventsCollection = _firestore.collection('users').doc(userId).collection('events');
              
              final dayStart = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day);
              final dayEnd = dayStart.add(const Duration(days: 1));

              final conflictQuery = await userEventsCollection
                  .where('eventTime', isLessThan: dayEnd)
                  .where('eventTime', isGreaterThanOrEqualTo: dayStart.subtract(const Duration(days: 1)))
                  .get();

              bool hasConflict = false;
              for (var doc in conflictQuery.docs) {
                  final existingEvent = Event.fromFirestore(doc);
                  if (startDateTime.isBefore(existingEvent.endTime) && endDateTime.isAfter(existingEvent.eventTime)) {
                      if (isEditing && event.id == existingEvent.id) {
                          continue; 
                      }
                      hasConflict = true;
                      break;
                  }
              }

              if (hasConflict) {
                  showDialog(
                    context: context,
                    builder: (BuildContext context) {
                      return AlertDialog(
                        title: const Text("Time Slot Unavailable"),
                        content: const Text("The event cannot be added because it overlaps with an existing event."),
                        actions: <Widget>[
                          TextButton(
                            child: const Text("OK"),
                            onPressed: () {
                              Navigator.of(context).pop();
                            },
                          ),
                        ],
                      );
                    },
                  );
                  return; 
              }
              
              if (recurrenceOption != 'Does not repeat' && !isEditing) {
                final batch = _firestore.batch();
                final recurrenceId = const Uuid().v4();

                for (int i = 0; i < recurrenceDuration; i++) {
                  DateTime instanceStart, instanceEnd;
                  if (recurrenceOption == 'Weekly') {
                    instanceStart = startDateTime.add(Duration(days: 7 * i));
                    instanceEnd = endDateTime.add(Duration(days: 7 * i));
                  } else { 
                    instanceStart = _addMonths(startDateTime, i);
                    instanceEnd = _addMonths(endDateTime, i);
                  }

                  final newEvent = Event(
                    id: '', userId: userId, eventName: eventNameController.text,
                    eventTime: instanceStart, endTime: instanceEnd,
                    color: selectedColor, isReminder: setAsReminder,
                    recurrenceId: recurrenceId,
                  );
                  
                  final newDocRef = userEventsCollection.doc();
                  batch.set(newDocRef, newEvent.toFirestore());
                }
                await batch.commit();
              } else {
                final eventToSave = Event(
                  id: isEditing ? event.id : '', userId: userId,
                  eventName: eventNameController.text, eventTime: startDateTime,
                  endTime: endDateTime, color: selectedColor, isReminder: setAsReminder,
                  recurrenceId: isEditing ? event.recurrenceId : null,
                );
                if (isEditing) {
                  await userEventsCollection.doc(event.id).update(eventToSave.toFirestore());
                } else {
                  await userEventsCollection.add(eventToSave.toFirestore());
                }
              }

              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Event ${isEditing ? 'updated' : 'added'} successfully!'), backgroundColor: Colors.green),
              );
            }

            Future<void> deleteEvent() async {
              if (event == null) return;
              final bool? confirmed = await showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Delete Event?'),
                  content: const Text('Are you sure you want to delete this event? This action cannot be undone.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                    TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
                  ],
                ),
              );

              if (confirmed == true) {
                try {
                  await _firestore.collection('users').doc(userId).collection('events').doc(event.id).delete();
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Event deleted.'), backgroundColor: Colors.redAccent));
                } catch (e) {
                  debugPrint("Error deleting event: $e");
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error deleting event: $e'), backgroundColor: Colors.red),
                  );
                }
              }
            }

            Future<void> selectTime({required bool isStartTime}) async {
              final TimeOfDay? picked = await showTimePicker(
                context: context, 
                initialTime: (isStartTime ? selectedStartTime : selectedEndTime) ?? TimeOfDay.now()
              );
              if (picked != null) {
                setModalState(() {
                  if (isStartTime) {
                    selectedStartTime = picked;
                  } else {
                    selectedEndTime = picked;
                  }
                });
              }
            }
            
            final formFieldFillColor = Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.3);

            return Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(isEditing ? 'Edit Event' : 'Add New Event', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                    if (!isEditing) Text('For ${DateFormat('EEEE, MMM d').format(_selectedDate)}', style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.grey[600])),
                    const SizedBox(height: 24),
                    TextField(
                      controller: eventNameController,
                      decoration: InputDecoration(labelText: 'Event Name', filled: true, fillColor: formFieldFillColor, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(child: InkWell(onTap: () => selectTime(isStartTime: true), child: InputDecorator(
                          decoration: InputDecoration(labelText: 'Start Time', filled: true, fillColor: formFieldFillColor, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)),
                          child: Text(selectedStartTime?.format(context) ?? '--:--'),
                        ))),
                        const SizedBox(width: 16),
                        Expanded(child: InkWell(onTap: () => selectTime(isStartTime: false), child: InputDecorator(
                          decoration: InputDecoration(labelText: 'End Time', filled: true, fillColor: formFieldFillColor, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)),
                          child: Text(selectedEndTime?.format(context) ?? '--:--'),
                        ))),
                      ],
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<Color>(
                      value: selectedColor,
                      decoration: InputDecoration(labelText: 'Color', filled: true, fillColor: formFieldFillColor, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)),
                      items: _colorOptions.entries.map((entry) => DropdownMenuItem<Color>(
                        value: entry.value, 
                        child: Row(children: [
                          Container(
                            width: 16, height: 16, 
                            margin: const EdgeInsets.only(right: 8), 
                            decoration: BoxDecoration(
                              color: entry.value,
                              borderRadius: BorderRadius.circular(4)
                            ),
                          ), 
                          Text(entry.key)
                        ])
                      )).toList(),
                      onChanged: (value) => setModalState(() => selectedColor = value!),
                    ),
                    const SizedBox(height: 8),

                    if (!isEditing) ...[
                      const Divider(height: 24),
                      Text('Repeat Event', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        value: recurrenceOption,
                        decoration: InputDecoration(labelText: 'Frequency', filled: true, fillColor: formFieldFillColor, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)),
                        items: ['Does not repeat', 'Weekly', 'Monthly'].map((String value) {
                          return DropdownMenuItem<String>(value: value, child: Text(value));
                        }).toList(),
                        onChanged: (String? newValue) {
                          setModalState(() {
                            recurrenceOption = newValue!;
                          });
                        },
                      ),
                      if (recurrenceOption != 'Does not repeat') ...[
                        const SizedBox(height: 16),
                        DropdownButtonFormField<int>(
                          value: recurrenceDuration,
                          decoration: InputDecoration(labelText: 'For the next...', filled: true, fillColor: formFieldFillColor, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)),
                          items: List.generate(12, (i) => i + 1).map((int value) {
                            return DropdownMenuItem<int>(value: value, child: Text('$value ${recurrenceOption == 'Weekly' ? 'weeks' : 'months'}'));
                          }).toList(),
                          onChanged: (int? newValue) {
                            setModalState(() {
                              recurrenceDuration = newValue!;
                            });
                          },
                        ),
                      ],
                    ],
                    
                    const SizedBox(height: 8),
                    CheckboxListTile(
                      title: const Text('Set as reminder'), value: setAsReminder,
                      onChanged: (bool? value) => setModalState(() => setAsReminder = value!),
                      controlAffinity: ListTileControlAffinity.leading, contentPadding: EdgeInsets.zero, activeColor: Colors.red,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        if (isEditing) ...[
                          OutlinedButton.icon(
                            onPressed: deleteEvent,
                            icon: const Icon(Icons.delete_outline, color: Colors.red),
                            label: const Text('Delete', style: TextStyle(color: Colors.red)),
                            style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.red), padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                          ),
                          const SizedBox(width: 16),
                        ],
                        Expanded(child: ElevatedButton.icon(
                          onPressed: saveEvent,
                          icon: Icon(isEditing ? Icons.save_alt_rounded : Icons.add_task_rounded),
                          label: Text(isEditing ? 'Save Changes' : 'Add Event'),
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                        )),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  DateTime _addMonths(DateTime date, int months) {
    int newMonth = date.month + months;
    int year = date.year + (newMonth - 1) ~/ 12;
    int month = (newMonth - 1) % 12 + 1;
    int day = date.day;
    int lastDayOfMonth = DateTime(year, month + 1, 0).day;
    if (day > lastDayOfMonth) {
      day = lastDayOfMonth;
    }
    return DateTime(year, month, day, date.hour, date.minute, date.second, date.millisecond, date.microsecond);
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      endDrawer: const CustomDrawer(),
      appBar: AppBar(
        title: Text(DateFormat('EEEE, MMM d').format(_selectedDate), style: const TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          Builder(
            builder: (context) => IconButton(
              icon: const Icon(Icons.menu_rounded),
              onPressed: () => Scaffold.of(context).openEndDrawer(),
              tooltip: 'Open Menu',
            ),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _firestore.collection('users').doc(_currentUser?.uid).collection('events')
            .where('eventTime', isGreaterThanOrEqualTo: _selectedDate.subtract(const Duration(days: 1)))
            .where('eventTime', isLessThan: _selectedDate.add(const Duration(days: 1)))
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: Colors.red));
          if (snapshot.hasError) {
            debugPrint('Firestore Error: ${snapshot.error}');
            return const Center(child: Text('Error loading events. Check debug console.'));
          }
          
          final allFetchedEvents = snapshot.data?.docs.map((doc) => Event.fromFirestore(doc)).toList() ?? [];
          
          final dayStart = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day);
          final dayEnd = dayStart.add(const Duration(days: 1));

          final eventsForThisDay = allFetchedEvents.where((event) {
            return event.eventTime.isBefore(dayEnd) && event.endTime.isAfter(dayStart);
          }).toList();

          return SfCalendar(
            view: CalendarView.day, 
            dataSource: EventDataSource(eventsForThisDay),
            initialDisplayDate: _selectedDate, 
            headerHeight: 0,
            onTap: (details) {
              if (details.targetElement == CalendarElement.appointment && details.appointments!.isNotEmpty) {
                final Event event = details.appointments!.first;
                _showAddOrEditEventModal(event: event);
              } else if (details.targetElement == CalendarElement.calendarCell) {
                _showAddOrEditEventModal(tappedDate: details.date);
              }
            },
            appointmentBuilder: (context, details) {
              final event = details.appointments.first as Event;
              
              final bool isOvernight = !_isSameDay(event.eventTime, event.endTime);
              final String startTimeString = DateFormat('h:mm a').format(event.eventTime);
              final String endTimeString = isOvernight 
                  ? DateFormat('EEE, MMM d, h:mm a').format(event.endTime) 
                  : DateFormat('h:mm a').format(event.endTime);
              final String displayTime = '$startTimeString - $endTimeString';
              
              // Using theme-aware colors for text
              final textColor = Theme.of(context).brightness == Brightness.dark ? Colors.white70 : Colors.black87;
              final timeColor = Theme.of(context).brightness == Brightness.dark ? Colors.white60 : Colors.black54;

              return Container(
                margin: const EdgeInsets.only(right: 4, top: 2, bottom: 2),
                decoration: BoxDecoration(color: event.color.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                child: Row(
                  children: [
                    Container(width: 6, decoration: BoxDecoration(color: event.color, borderRadius: const BorderRadius.only(topLeft: Radius.circular(8), bottomLeft: Radius.circular(8)))),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(event.eventName, style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 14), overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 2),
                          Text(
                            displayTime,
                            style: TextStyle(color: timeColor, fontSize: 12)
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
            timeSlotViewSettings: TimeSlotViewSettings(
              startHour: 6, 
              endHour: 24, 
              timeIntervalHeight: 80, 
              // Using theme-aware color for the time labels
              timeTextStyle: TextStyle(fontSize: 12, color: Theme.of(context).textTheme.bodySmall?.color)
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddOrEditEventModal(),
        elevation: 4, child: const Icon(Icons.add, size: 28),
      ),
    );
  }
}