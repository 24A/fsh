// lib/screens/schedule_screen.dart
// Main schedule screen with Month View, All Events list, and new AI Assistant.

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_calendar/calendar.dart';
import '../models/event_model.dart';
import '../widgets/custom_drawer.dart'; // Import the custom drawer
import '../widgets/events_data_source.dart';
import 'day_view_screen.dart';

class AiRecommendation {
  final String date;
  final String startTime;
  final String endTime;
  final String activity;
  final String reason;

  AiRecommendation({
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.activity,
    required this.reason,
  });

  factory AiRecommendation.fromJson(Map<String, dynamic> json) {
    return AiRecommendation(
      date: json['date'] ?? 'Date not provided',
      startTime: json['start_time'] ?? '',
      endTime: json['end_time'] ?? '',
      activity: json['activity'] ?? 'No activity suggested',
      reason: json['reason'] ?? 'No reason provided',
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'date': date,
      'start_time': startTime,
      'end_time': endTime,
      'activity': activity,
      'reason': reason,
    };
  }
}

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final CalendarController _calendarController = CalendarController();
  final User? _currentUser = FirebaseAuth.instance.currentUser;

  bool _isAiLoading = false;
  String? _aiError;

  void _onDateTapped(CalendarTapDetails details) {
    if (details.targetElement == CalendarElement.calendarCell) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        setState(() {
           if (details.date != null) {
            _calendarController.selectedDate = details.date;
           }
        });
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => DayViewScreen(initialDate: details.date!),
          ),
        );
      });
    }
  }

  Future<void> _showEventDetailsDialog(Event event) async {
    final bool isCompleted = event.endTime.isBefore(DateTime.now());

    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          title: Text(
            event.eventName,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              decoration: isCompleted ? TextDecoration.lineThrough : TextDecoration.none,
            ),
          ),
          content: SingleChildScrollView(
            child: ListBody(
              children: <Widget>[
                ListTile(
                  leading: Icon(Icons.calendar_today, color: event.color),
                  title: Text(DateFormat('EEEE, MMM d, yyyy').format(event.eventTime)),
                ),
                ListTile(
                  leading: Icon(Icons.access_time_filled, color: event.color),
                  title: Text('${DateFormat('h:mm a').format(event.eventTime)} - ${DateFormat('h:mm a').format(event.endTime)}'),
                ),
                if (event.isReminder)
                  const ListTile(
                    leading: Icon(Icons.notifications_active, color: Colors.red),
                    title: Text('Reminder is set'),
                  ),
                if (isCompleted)
                  const ListTile(
                    leading: Icon(Icons.check_circle, color: Colors.green),
                    title: Text('This event is completed'),
                  ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Close'),
              onPressed: () => Navigator.of(context).pop(),
            ),
            TextButton(
              child: const Text('Edit'),
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => DayViewScreen(
                      initialDate: event.eventTime,
                      eventToEdit: event,
                    ),
                  ),
                );
              },
            ),
            TextButton(
              child: const Text('Delete', style: TextStyle(color: Colors.red)),
              onPressed: () {
                Navigator.of(context).pop();
                _confirmDeleteEvent(event);
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _confirmDeleteEvent(Event event) async {
    if (_currentUser == null) return;
    final String userId = _currentUser.uid;

    final bool? confirmed = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Event?'),
        content: const Text('Are you sure you want to delete this event? This action cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _firestore.collection('users').doc(userId).collection('events').doc(event.id).delete();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Event deleted.'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  Future<void> _analyzeSchedule() async {
    if (_currentUser == null) return;
    final String userId = _currentUser.uid;

    setState(() {
      _isAiLoading = true;
      _aiError = null;
    });

    const String apiKey = 'AIzaSyAXDg0JFCAwcPoUrwUG5l6PIasqnYNfY94'; 
    
    final url = Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash-latest:generateContent?key=$apiKey');

    try {
      final now = DateTime.now();
      final weekFromNow = now.add(const Duration(days: 7));
      final querySnapshot = await _firestore.collection('users').doc(userId).collection('events')
          .where('eventTime', isGreaterThanOrEqualTo: now)
          .where('eventTime', isLessThanOrEqualTo: weekFromNow)
          .orderBy('eventTime')
          .get();

      if (querySnapshot.docs.isEmpty) {
        setState(() {
          _aiError = 'No upcoming events found in the next 7 days to analyze.';
          _isAiLoading = false;
        });
        return;
      }

      final scheduleList = querySnapshot.docs.map((doc) {
        final event = Event.fromFirestore(doc);
        return '- ${event.eventName} from ${DateFormat('EEE, MMM d, h:mm a').format(event.eventTime)} to ${DateFormat('EEE, MMM d, h:mm a').format(event.endTime)}';
      }).join('\n');

      final prompt = """
      You are an expert academic advisor for a student. Your task is to analyze the student's upcoming 7-day schedule and recommend specific, actionable study blocks in their free time.

      RULES:
      1. Identify free time slots between the scheduled events. A free slot must be at least 45 minutes long.
      2. Do not suggest studying too late at night (e.g., after 11 PM) or too early in the morning (e.g., before 7 AM).
      3. CRITICAL: If a user has an overnight shift that ends in the morning, followed by a class later that same day, you MUST prioritize scheduling a significant 'Sleep' or 'Nap' block of at least 3-4 hours *after the class ends* and before suggesting any evening study activities. Acknowledge that the user has had a long day and needs to recover.
      4. Be mindful of user energy. After an overnight shift, suggest only light activities like "Organize notes" or "Plan your week" for the rest of the day.
      5. Prioritize well-being. If you schedule two study blocks back-to-back in the evening (around 8 PM - 9 PM), explicitly suggest a dinner break between them. If you suggest a single study block longer than 2 hours, recommend a short 15-minute nap or break in the middle within the reason.
      6. For each free slot you identify, suggest a specific study activity. Be creative, for example: "Review notes for [Subject]", "Work on [Assignment]", "Prepare for upcoming [Quiz]".
      7. Provide a brief, encouraging reason for each suggestion.
      8. Respond ONLY with a valid JSON object containing a single key "recommendations". The value should be an array of JSON objects.
      9. Each object in the array must have FIVE keys: "date", "start_time", "end_time", "activity", and "reason".
      10. Format the "date" key as "EEE, MMM d" (e.g., "Sun, Jul 6").
      11. Format times like "8:00 AM" or "3:30 PM".

      Here is the student's schedule:
      $scheduleList
      """;

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'contents': [{'parts': [{'text': prompt}]}],
          "generationConfig": {
            "responseMimeType": "application/json",
          }
        }),
      );

      if (response.statusCode == 200) {
        final responseBody = json.decode(response.body);
        final recommendationsData = responseBody['candidates'][0]['content']['parts'][0]['text'];
        final recommendationsList = json.decode(recommendationsData)['recommendations'] as List;
        
        final recommendationsToSave = recommendationsList.map((data) => AiRecommendation.fromJson(data).toJson()).toList();
        
        await _firestore.collection('users').doc(userId).collection('recommendations').doc('latest').set({
          'createdAt': FieldValue.serverTimestamp(),
          'recommendations': recommendationsToSave,
        });

      } else {
        throw Exception('API Error: ${response.statusCode}\nBody: ${response.body}');
      }
    } catch (e) {
      debugPrint('AI Analysis Error: $e');
      if (mounted) {
        setState(() {
          _aiError = 'Sorry, an error occurred. Please check the debug console for details.';
        });
      }
    } finally {
       if (mounted) {
        setState(() {
          _isAiLoading = false;
        });
      }
    }
  }


  @override
  Widget build(BuildContext context) {
    if (_currentUser == null) {
      return const Scaffold(
        body: Center(
          child: Text("User not signed in. Please restart the app."),
        ),
      );
    }
    final String userId = _currentUser.uid;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        endDrawer: const CustomDrawer(),
        appBar: AppBar(
          title: const Text('Schedule Planner'),
          automaticallyImplyLeading: false,
          actions: [
            Builder(
              builder: (context) => IconButton(
                icon: const Icon(Icons.menu_rounded),
                onPressed: () => Scaffold.of(context).openEndDrawer(),
                tooltip: 'Open Menu',
              ),
            ),
          ],
          bottom: TabBar(
            labelColor: Theme.of(context).colorScheme.onPrimary,
            unselectedLabelColor: Theme.of(context).colorScheme.onPrimary.withOpacity(0.7),
            indicatorColor: Theme.of(context).colorScheme.onPrimary,
            tabs: const [
              Tab(text: 'Month View'),
              Tab(text: 'All Events'),
              Tab(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.auto_awesome_rounded, size: 16),
                    SizedBox(width: 6),
                    Text('Assistant'),
                  ],
                ),
              ),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildMonthCalendar(userId),
            _buildAllEventsList(userId),
            _buildAiAssistantTab(userId),
          ],
        ),
      ),
    );
  }

  Widget _buildAiAssistantTab(String userId) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor.withOpacity(0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Theme.of(context).primaryColor.withOpacity(0.2))
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline_rounded, color: Theme.of(context).primaryColor),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Let our AI assistant analyze your schedule for the next 7 days and find the best times for you to study.',
                    style: TextStyle(height: 1.4),
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: StreamBuilder<DocumentSnapshot>(
            stream: _firestore.collection('users').doc(userId).collection('recommendations').doc('latest').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting && !_isAiLoading) {
                return const Center(child: CircularProgressIndicator(color: Colors.red));
              }
              if (_aiError != null) {
                return Center(child: Text(_aiError!, style: const TextStyle(color: Colors.red)));
              }
              if (!snapshot.hasData || !snapshot.data!.exists) {
                return const Center(child: Text('No recommendations yet. Analyze your schedule!'));
              }
              
              final data = snapshot.data!.data() as Map<String, dynamic>;
              final recommendationsList = data['recommendations'] as List;
              final recommendations = recommendationsList.map((recData) => AiRecommendation.fromJson(recData)).toList();

              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: recommendations.length,
                itemBuilder: (context, index) {
                  final rec = recommendations[index];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Theme.of(context).dividerColor),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          width: 100,
                          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                          decoration: BoxDecoration(
                            color: Theme.of(context).primaryColor,
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(12),
                              bottomLeft: Radius.circular(12),
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(rec.date, textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).colorScheme.onPrimary, fontWeight: FontWeight.bold, fontSize: 14)),
                              const SizedBox(height: 4),
                              Text('${rec.startTime}\n-\n${rec.endTime}', textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).colorScheme.onPrimary.withOpacity(0.9), fontSize: 12)),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.all(12.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(rec.activity, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                const SizedBox(height: 8),
                                Text(rec.reason, style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, height: 1.4)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isAiLoading ? null : _analyzeSchedule,
              icon: const Icon(Icons.auto_awesome_rounded),
              label: Text(_isAiLoading ? 'Analyzing...' : 'Analyze My Schedule'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMonthCalendar(String userId) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _firestore.collection('users').doc(userId).collection('events').snapshots(),
        builder: (context, snapshot) {
          final List<Event> events = snapshot.hasData
              ? snapshot.data!.docs.map((doc) => Event.fromFirestore(doc)).toList()
              : [];
      
          return SfCalendar(
            controller: _calendarController,
            view: CalendarView.month,
            onTap: _onDateTapped,
            dataSource: EventDataSource(events),
            headerStyle: CalendarHeaderStyle(
              textAlign: TextAlign.center,
              textStyle: TextStyle(
                fontSize: 22,
                color: Theme.of(context).primaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
            viewHeaderStyle: ViewHeaderStyle(
              dayTextStyle: TextStyle(
                fontSize: 12,
                color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.7),
                fontWeight: FontWeight.w600,
              ),
            ),
            monthViewSettings: const MonthViewSettings(
              appointmentDisplayMode: MonthAppointmentDisplayMode.indicator,
              appointmentDisplayCount: 4,
              dayFormat: 'EEE',
            ),
            monthCellBuilder: (BuildContext context, MonthCellDetails details) {
              final bool isToday = isSameDay(details.date, DateTime.now());
              final bool isSelected = isSameDay(details.date, _calendarController.selectedDate);
              final bool isCurrentMonth = details.date.month == _calendarController.displayDate?.month;
      
              return Container(
                margin: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: isSelected ? Theme.of(context).primaryColor.withOpacity(0.1) : Colors.transparent,
                  border: isToday ? Border.all(color: Theme.of(context).primaryColor, width: 2) : null,
                  shape: BoxShape.rectangle,
                  borderRadius: BorderRadius.circular(8)
                ),
                child: Center(
                  child: Text(
                    details.date.day.toString(),
                    style: TextStyle(
                      color: isCurrentMonth ? Theme.of(context).textTheme.bodyLarge?.color : Theme.of(context).textTheme.bodyLarge?.color?.withOpacity(0.3),
                      fontWeight: isSelected || isToday ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  bool isSameDay(DateTime? a, DateTime? b) {
    if (a == null || b == null) {
      return false;
    }
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  Widget _buildAllEventsList(String userId) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _firestore.collection('users').doc(userId).collection('events').orderBy('eventTime', descending: true).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Colors.red));
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Text(
              'No events scheduled.',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
          );
        }
        if (snapshot.hasError) {
          return const Center(child: Text('Something went wrong.'));
        }
  
        var events = snapshot.data!.docs.map((doc) => Event.fromFirestore(doc)).toList();
  
        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
          itemCount: events.length,
          itemBuilder: (context, index) {
            final event = events[index];
            final bool isCompleted = event.endTime.isBefore(DateTime.now());
  
            return GestureDetector(
              onTap: () => _showEventDetailsDialog(event),
              child: Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Theme.of(context).dividerColor),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 5,
                      height: 50,
                      decoration: BoxDecoration(
                        color: isCompleted ? Colors.grey : event.color,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            event.eventName,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              decoration: isCompleted ? TextDecoration.lineThrough : TextDecoration.none,
                              color: isCompleted ? Colors.grey.shade600 : Theme.of(context).textTheme.bodyLarge?.color,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${DateFormat('EEE, MMM d').format(event.eventTime)}  •  ${DateFormat('h:mm a').format(event.eventTime)} - ${DateFormat('h:mm a').format(event.endTime)}',
                            style: TextStyle(
                              fontSize: 13,
                              color: isCompleted ? Colors.grey.shade500 : Theme.of(context).textTheme.bodySmall?.color,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    if (isCompleted)
                      Icon(Icons.check_circle, color: Colors.green.shade400)
                    else if (event.isReminder)
                      Icon(Icons.notifications_active, color: Colors.red.shade400)
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}