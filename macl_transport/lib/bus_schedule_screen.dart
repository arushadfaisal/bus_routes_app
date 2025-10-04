import 'package:flutter/material.dart';
import 'data.dart'; // Import the data file containing ScheduleTime and bus schedules

class BusScheduleScreen extends StatefulWidget {
  const BusScheduleScreen({super.key});

  @override
  State<BusScheduleScreen> createState() => _BusScheduleScreenState();
}

class _BusScheduleScreenState extends State<BusScheduleScreen> {
  // Helper list for mapping index to day name for the selector chips.
  // Index 0 = Sun, 6 = Sat.
  final List<String> _days = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

  // State variable to track the selected day (0=Sun, 6=Sat).
  int _selectedDayIndex = 0; 
  
  // --- Color Scheme based on Green Theme ---
  final Color primaryGreen = Colors.green.shade800;
  final Color secondaryGreen = Colors.green.shade50;
  final Color borderGreen = Colors.green.shade300;
  final Color earlyTimeGreen = Colors.teal.shade700;
  final Color nextTimeHighlight = Colors.orange.shade100;
  final Color nextTimeBorder = Colors.orange.shade300;
  final Color nextTimeText = Colors.orange.shade800;
  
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
  List<String> _getTimesForSelectedDay(List<ScheduleTime> schedule) {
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
  String _findNextBusTime(List<String> times) {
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
          return timeString; // Return the time string of the next bus
        }
      } catch (e) {
        // Time parsing error - continue
      }
    }
    return ''; // No future bus today
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('MACL Bus Route Schedule', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Effective from 20 July 2025',
              style: TextStyle(fontSize: 16, fontStyle: FontStyle.italic, color: Colors.grey),
            ),
            const SizedBox(height: 20),
            
            _buildDaySelector(),
            const SizedBox(height: 16),
            
            _buildBusTable(context),
            const SizedBox(height: 30),
            _buildNotes(),
          ],
        ),
      ),
    );
  }

  // --- Day Selector Widget ---
  Widget _buildDaySelector() {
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
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2.0),
              child: ActionChip(
                label: Text(dayText),
                labelStyle: TextStyle(
                  color: isSelected ? Colors.white : primaryGreen,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  fontSize: 12,
                ),
                backgroundColor: isSelected ? Colors.green.shade600 : secondaryGreen,
                side: BorderSide(color: isSelected ? Colors.green.shade800 : borderGreen),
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

  // --- Widget for a single column of times (times listed vertically) ---
  Widget _TimeColumn({required String title, required List<String> times, required String nextTime}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Column Header
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
          decoration: BoxDecoration(
            color: primaryGreen,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            title,
            style: const TextStyle(
              color: Colors.white, 
              fontWeight: FontWeight.bold, 
              fontSize: 12.5
            ),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 10),
        // Time List - Uses Column to display times in a single vertical list
        Column( 
          crossAxisAlignment: CrossAxisAlignment.stretch, // Ensure entries stretch to fill the width
          children: times.map((time) {
            final isNext = time == nextTime;
            
            // Highlight early morning times (00:00 to 07:00)
            final isEarlyMorning = (time.startsWith('00') || time.startsWith('01') || time.startsWith('02') || 
                                    time.startsWith('03') || time.startsWith('04') || time.startsWith('05') || 
                                    time.startsWith('06') || time.startsWith('07'));
                                    
            Color backgroundColor = Colors.transparent;
            Color textColor = Colors.black87;
            FontWeight fontWeight = FontWeight.normal;

            if (isNext) {
              // Orange Highlight for Next Bus Time (for clear visibility)
              backgroundColor = nextTimeHighlight;
              textColor = nextTimeText;
              fontWeight = FontWeight.w900;
            } else if (isEarlyMorning) {
              // Distinct Green for Early Morning Times
              textColor = earlyTimeGreen;
              fontWeight = FontWeight.bold;
            }

            return Container(
              width: double.infinity, // Ensures each time entry spans the full width
              padding: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 8.0), // Reduced padding for 4 columns
              margin: const EdgeInsets.only(bottom: 4), // Reduced spacing between times
              decoration: BoxDecoration(
                color: backgroundColor,
                borderRadius: BorderRadius.circular(4),
                border: isNext ? Border.all(color: nextTimeBorder, width: 1.5) : null,
              ),
              child: Text(
                time,
                style: TextStyle(
                  fontSize: 14,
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

  // --- Bus Table Widget (Uses Row for four side-by-side columns) ---
  Widget _buildBusTable(BuildContext context) {
    // Fetch times for all 4 routes
    final times1 = _getTimesForSelectedDay(busScheduleRoute1);
    final times2 = _getTimesForSelectedDay(busScheduleRoute2);
    final times3 = _getTimesForSelectedDay(busScheduleRoute3);
    final times4 = _getTimesForSelectedDay(busScheduleRoute4);

    // Find the next time for all 4 routes
    final nextTime1 = _findNextBusTime(times1);
    final nextTime2 = _findNextBusTime(times2);
    final nextTime3 = _findNextBusTime(times3);
    final nextTime4 = _findNextBusTime(times4);
    
    // Constant space between columns
    const double columnSpacing = 8.0;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white, // Ensure background is white for contrast
        border: Border.all(color: borderGreen),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: borderGreen.withOpacity(0.5), blurRadius: 8, spreadRadius: 2)],
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        // Use a Row to place the four complete time blocks side-by-side
        child: Row( 
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Route 1 Column
            Expanded(
              child: _TimeColumn(
                title: 'ATC -> West Parking', 
                times: times1, 
                nextTime: nextTime1
              ),
            ),
            const SizedBox(width: columnSpacing), 
            
            // Route 2 Column
            Expanded(
              child: _TimeColumn(
                title: 'West Parking -> ATC', 
                times: times2, 
                nextTime: nextTime2
              ),
            ),
            const SizedBox(width: columnSpacing),
            
            // Route 3 Column
            Expanded(
              child: _TimeColumn(
                title: 'W. Parking -> Water Supply', 
                times: times3, 
                nextTime: nextTime3
              ),
            ),
            const SizedBox(width: columnSpacing),
            
            // Route 4 Column
            Expanded(
              child: _TimeColumn(
                title: 'Water Supply -> W. Parking', 
                times: times4, 
                nextTime: nextTime4
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotes() {
    return const Padding(
      padding: EdgeInsets.only(top: 8.0),
      child: Text(
        'Note: This is a test project made by Arushad Faisal for his own interest. In no way shape or form is it an official application by any party.',
        style: TextStyle(fontSize: 14, color: Colors.black54),
      ),
    );
  }
}
