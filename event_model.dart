// lib/models/event_model.dart
// Defines the data structure for a calendar event.

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class Event {
  final String id;
  final String userId; 
  final String eventName;
  final DateTime eventTime;
  final DateTime endTime;
  final Color color;
  final bool isReminder;
  final String? recurrenceId; // --- NEW: To group recurring events ---

  Event({
    required this.id,
    required this.userId,
    required this.eventName,
    required this.eventTime,
    required this.endTime,
    required this.color,
    required this.isReminder,
    this.recurrenceId, // --- NEW: Added to constructor ---
  });

  // Factory constructor to create an Event instance from a Firestore document.
  factory Event.fromFirestore(DocumentSnapshot<Map<String, dynamic>> snapshot) {
    final data = snapshot.data()!;
    final startTime = (data['eventTime'] as Timestamp).toDate();
    
    // Fallback for endTime for older events that don't have it.
    final endTime = data['endTime'] != null 
                    ? (data['endTime'] as Timestamp).toDate()
                    : startTime.add(const Duration(hours: 1));

    return Event(
      id: snapshot.id,
      userId: data['userId'] ?? '', 
      eventName: data['eventName'] ?? 'Untitled Event',
      eventTime: startTime,
      endTime: endTime,
      color: (data['color'] != null) ? Color(data['color']) : Colors.blue,
      isReminder: data['isReminder'] ?? false,
      recurrenceId: data['recurrenceId'], // --- NEW: Read from Firestore ---
    );
  }

  // Method to convert an Event instance to a map for Firestore.
  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'eventName': eventName,
      'eventTime': Timestamp.fromDate(eventTime),
      'endTime': Timestamp.fromDate(endTime),
      // ignore: deprecated_member_use
      'color': color.value,
      'isReminder': isReminder,
      'recurrenceId': recurrenceId, // --- NEW: Write to Firestore ---
    };
  }
}
