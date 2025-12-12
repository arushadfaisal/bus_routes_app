import 'package:flutter/material.dart';
import 'data.dart'; // Import the new data file

class FerryScheduleScreen extends StatefulWidget {
  const FerryScheduleScreen({super.key});

  @override
  State<FerryScheduleScreen> createState() => _FerryScheduleScreenState();
}

class _FerryScheduleScreenState extends State<FerryScheduleScreen> {
  // Helper list for mapping index to day name for the selector chips.
  // Index 0 = Sun, 6 = Sat.
  final List<String> _days = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
  Size get screenSize => MediaQuery.of(context).size;
  int get screenWidth => screenSize.width.ceil();

  // State variable to track the selected day (0=Sun, 6=Sat).
  int _selectedDayIndex = 0; 
  
  @override
  void initState() {
    super.initState();
    // Automatically select today's day
    final now = DateTime.now();
    // Dart's weekday: 1 (Mon) - 7 (Sun).
    // Our index: 0 (Sun) - 6 (Sat).
    // The modulo 7 operation maps 7 (Sunday) to 0, and 1-6 (Mon-Sat) to 1-6.
    final todayIndex = now.weekday % 7; 
    _selectedDayIndex = todayIndex;
  }

  // Helper: Get the list of times based on the selected day
  List<String> _getTimesForSelectedDay(List<FerryTime> schedule) {
    // 0-4 (Sun-Thu) map to Weekdays (index 0 in schedule list)
    // 5 (Fri) maps to Friday (index 1)
    // 6 (Sat) maps to Saturday (index 2)
    int scheduleIndex;
    if (_selectedDayIndex >= 0 && _selectedDayIndex <= 4) {
      scheduleIndex = 0; // Sun-Thu (Weekdays)
    } else if (_selectedDayIndex == 5) {
      scheduleIndex = 1; // Friday
    } else { // _selectedDayIndex == 6
      scheduleIndex = 2; // Saturday
    }
    
    if (scheduleIndex < schedule.length) {
      return schedule[scheduleIndex].times;
    }
    return [];
  }
  
  // Helper: Finds the next future departure time in a list of times
  String _findNextFerryTime(List<String> times) {
    if (_selectedDayIndex < 0 || _selectedDayIndex > 6) return '';
    
    final now = DateTime.now();
    // Only highlight if the selected day is today
    final todayIndex = now.weekday % 7; 
    if (_selectedDayIndex != todayIndex) return '';

    final currentHour = now.hour;
    final currentMinute = now.minute;
    
    for (final timeString in times) {
      try {
        final parts = timeString.split(':');
        final hour = int.parse(parts[0]);
        final minute = int.parse(parts[1]);

        // Compare time: Is this time slot in the future?
        if (hour > currentHour || (hour == currentHour && minute > currentMinute)) {
          return timeString; // Return the time string of the next ferry
        }
      } catch (e) {
        // Time parsing error - continue
      }
    }
    return ''; // No future ferry today
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('MACL Ferry Schedule', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Effective from 05 October 2025',
              style: TextStyle(fontSize: screenWidth * 0.05, fontStyle: FontStyle.italic, color: Colors.grey),
            ),
            const SizedBox(height: 20),
            
            _buildDaySelector(),
            const SizedBox(height: 16),
            
            _buildFerryTable(context),
            const SizedBox(height: 30),
            _buildNotes(),
          ],
        ),
      ),
    );
  }

  // --- Day Selector Widget ---
  Widget _buildDaySelector() {
    // In Flutter, 'overflow: hidden' is achieved using clipping widgets like ClipRRect.
    // We wrap the Row containing the day chips to ensure any children or effects
    // that might visually overflow the Row boundaries are clipped.
    return ClipRRect(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(_days.length, (index) {
          final isSelected = index == _selectedDayIndex;
          
          // Determine the text: full name if selected, otherwise just the first letter
          final dayText = isSelected 
              ? _days[index] 
              : _days[index].substring(0, 1);

          return Expanded(
            flex: isSelected ? 10 : 9, // Slightly larger flex for selected day
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2.0),
              child: ActionChip(
                label: Text(dayText),
                labelStyle: TextStyle(
                  color: isSelected ? Colors.white : Colors.indigo.shade800,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  fontSize: screenWidth * 0.04,
                ),
                backgroundColor: isSelected ? Colors.indigo.shade600 : Colors.indigo.shade50,
                side: BorderSide(color: isSelected ? Colors.indigo.shade800 : Colors.indigo.shade200),
                padding: isSelected ? const EdgeInsets.symmetric(horizontal: 3.0) : null,
                onPressed: () {
                  setState(() {
                    _selectedDayIndex = index;
                  });
                },
              ),
            ),
          );
        }),
      ),
    );
  }

  // --- Widget for a single column of times (times now flow horizontally using Wrap) ---
  Widget _TimeColumn({required String title, required List<String> times, required String nextFerryTime}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Column Header
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.indigo.shade800,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            title,
            style: TextStyle(
              color: Colors.white, 
              fontWeight: FontWeight.bold, 
              fontSize: screenWidth * 0.05
            ),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 12),
        // Time List - Uses Column to display times in a single vertical list
        Column( 
          crossAxisAlignment: CrossAxisAlignment.stretch, // Ensure entries stretch to fill the width
          children: times.map((time) {
            final isNext = time == nextFerryTime;
            
            // Highlight early morning times (00:00 to 07:00)
            final isEarlyMorning = (time.startsWith('00') || time.startsWith('01') || time.startsWith('02') || 
                                    time.startsWith('03') || time.startsWith('04') || time.startsWith('05') || 
                                    time.startsWith('06') || time.startsWith('07'));
                                    
            Color backgroundColor = Colors.transparent;
            Color textColor = Colors.black87;
            FontWeight fontWeight = FontWeight.normal;

            if (isNext) {
              backgroundColor = Colors.orange.shade100;
              textColor = Colors.orange.shade800;
              fontWeight = FontWeight.w900;
            } else if (isEarlyMorning) {
              textColor = Colors.green.shade700;
              fontWeight = FontWeight.bold;
            }

            return Container(
              width: double.infinity, // Ensures each time entry spans the full width
              padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 12.0), // Increased vertical padding
              margin: const EdgeInsets.only(bottom: 6), // Adds vertical spacing between times
              decoration: BoxDecoration(
                color: backgroundColor,
                borderRadius: BorderRadius.circular(6),
                border: isNext ? Border.all(color: Colors.orange.shade300, width: 1.5) : null,
              ),
              child: Text(
                time,
                style: TextStyle(
                  fontSize: screenWidth * 0.05,
                  fontWeight: fontWeight,
                  color: textColor,
                ),
                textAlign: TextAlign.center, // Center the time text in the wide box
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // --- Updated Ferry Table Widget (Uses Row for side-by-side display) ---
  Widget _buildFerryTable(BuildContext context) {
    final maleTimes = _getTimesForSelectedDay(ferryScheduleMale);
    final hulhumaleTimes = _getTimesForSelectedDay(ferryScheduleHulhumale);

    // Find the next ferry time for each departure point
    final nextMaleTime = _findNextFerryTime(maleTimes);
    final nextHulhumaleTime = _findNextFerryTime(hulhumaleTimes);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white, // Ensure background is white for contrast
        border: Border.all(color: Colors.indigo.shade200),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.indigo.shade100, blurRadius: 8, spreadRadius: 2)],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        // Use a Row to place the two complete time blocks side-by-side
        child: Row( 
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Malé Departure block (Column 1)
            Expanded(
              child: _TimeColumn(
                title: 'Malé Departure', 
                times: maleTimes, 
                nextFerryTime: nextMaleTime
              ),
            ),
            
            // Vertical separator between the two schedules
            const SizedBox(width: 16), // Use width for horizontal separation
            
            // Hulhulé Departure block (Column 2)
            Expanded(
              child: _TimeColumn(
                title: 'Hulhulé Departure', 
                times: hulhumaleTimes, 
                nextFerryTime: nextHulhumaleTime
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotes() {
    return Padding(
      padding: EdgeInsets.only(top: 8.0),
      child: Text(
         'Notes:\n - This is a test project. Its not an official application.\n' 
        ' - Please note that the timings mentioned above are the departure times of the buses from each starting point.\n'
        ' - There will be no ferry service on Friday from 11:45 - 14:00 hours.\n',
        style: TextStyle(fontSize: screenWidth * 0.04, color: Colors.black54),
      ),
    );
  }
}
