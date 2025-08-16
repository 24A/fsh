// lib/widgets/events_data_source.dart
// Provides data to the Syncfusion Calendar widget.

import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_calendar/calendar.dart';
import '../models/event_model.dart';

class EventDataSource extends CalendarDataSource {
  // Constructor takes a list of Event objects
  EventDataSource(List<Event> source) {
    // The 'appointments' property is from the parent CalendarDataSource class
    appointments = source;
  }

  // Override methods to map Event properties to calendar appointment properties

  @override
  DateTime getStartTime(int index) {
    // Cast the appointment object to our custom Event class to access its properties
    return (appointments![index] as Event).eventTime;
  }

  @override
  DateTime getEndTime(int index) {
    // --- UPDATED: Now uses the specific endTime from the event ---
    return (appointments![index] as Event).endTime;
  }

  @override
  String getSubject(int index) {
    return (appointments![index] as Event).eventName;
  }

  @override
  Color getColor(int index) {
    return (appointments![index] as Event).color;
  }
}
