import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'club_event_model.dart';

class ClubEventsPage extends StatefulWidget {
  const ClubEventsPage({super.key});

  @override
  State<ClubEventsPage> createState() => _ClubEventsPageState();
}

class _ClubEventsPageState extends State<ClubEventsPage> {
  final TextEditingController _searchController =
      TextEditingController();

  String _searchQuery = '';

  // Temporary sample data for UI testing.
  // Replace this with events retrieved from your backend later.

  final List<ClubEvent> _events = [
    ClubEvent(
      eventName: 'Tech Symposium 2027',
      organisingClub: 'EEE Association',
      eventDate: DateTime(2027, 1, 15),
      registerUrl: 'https://example.com/register',
    ),
    ClubEvent(
      eventName: 'Coding Hackathon',
      organisingClub: 'Coding Club',
      eventDate: DateTime(2027, 1, 20),
      registerUrl: 'https://example.com/register',
    ),
    ClubEvent(
      eventName: 'Cultural Fest 2027',
      organisingClub: 'Arts Club',
      eventDate: DateTime(2027, 1, 25),
      registerUrl: 'https://example.com/register',
    ),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String formatDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr',
      'May', 'Jun', 'Jul', 'Aug',
      'Sep', 'Oct', 'Nov', 'Dec'
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  List<ClubEvent> get filteredEvents {
    final today = DateTime.now();

    final upcoming = _events.where((event) {
      return !event.eventDate.isBefore(
        DateTime(today.year, today.month, today.day),
      );
    }).where((event) {
      return event.eventName
              .toLowerCase()
              .contains(_searchQuery) ||
          event.organisingClub
              .toLowerCase()
              .contains(_searchQuery);
    }).toList();

    upcoming.sort(
      (a, b) => a.eventDate.compareTo(b.eventDate),
    );

    return upcoming;
  }

  Future<void> registerForEvent(String url) async {
    final uri = Uri.tryParse(url);

    if (uri == null ||
        !uri.hasScheme ||
        !['http', 'https'].contains(uri.scheme) ||
        uri.host.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Invalid registration link'),
        ),
      );
      return;
    }

    try {
      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to open registration link'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Something went wrong'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final events = filteredEvents;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'CEG One',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFF173B70),
          ),
        ),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(
              Icons.notifications_outlined,
              color: Colors.black87,
            ),
          ),
        ],
      ),

      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // PAGE HEADING

            const Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Text(
                'Explore Club Events',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF172B4D),
                ),
              ),
            ),

            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Discover events happening around your campus.',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey,
                ),
              ),
            ),

            const SizedBox(height: 20),

            // SEARCH BAR

            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value.toLowerCase().trim();
                  });
                },
                decoration: InputDecoration(
                  hintText: 'Search events or clubs...',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 24),

            // UPCOMING EVENTS HEADING

            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
              ),
              child: Row(
                mainAxisAlignment:
                    MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Upcoming Events',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${events.length} Events',
                    style: const TextStyle(
                      color: Color(0xFF2563EB),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // EVENT LIST

            Expanded(
              child: events.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.event_busy,
                            size: 55,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'No upcoming events found',
                            style: TextStyle(
                              color: Colors.grey,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                      ),
                      itemCount: events.length,
                      itemBuilder: (context, index) {
                        final event = events[index];

                        return Card(
                          color: Colors.white,
                          elevation: 2,
                          margin: const EdgeInsets.only(
                            bottom: 16,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(16),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [

                                // EVENT POSTER

                                SizedBox(
                                  height: 170,
                                  width: double.infinity,
                                  child: _buildPoster(event),
                                ),

                                const SizedBox(height: 14),

                                // EVENT NAME

                                Text(
                                  event.eventName,
                                  style: const TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),

                                const SizedBox(height: 10),

                                // ORGANISING CLUB

                                Row(
                                  children: [
                                    const Icon(
                                      Icons.groups_outlined,
                                      size: 19,
                                      color: Color(0xFF2563EB),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        event.organisingClub,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          color: Colors.black54,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 8),

                                // EVENT DATE

                                Row(
                                  children: [
                                    const Icon(
                                      Icons.calendar_month,
                                      size: 19,
                                      color: Color(0xFF2563EB),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      formatDate(event.eventDate),
                                      style: const TextStyle(
                                        fontSize: 14,
                                        color: Colors.black54,
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 16),

                                // REGISTRATION BUTTON

                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton(
                                    onPressed: () {
                                      registerForEvent(
                                        event.registerUrl,
                                      );
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor:
                                          const Color(0xFF173B70),
                                      foregroundColor: Colors.white,
                                      padding:
                                          const EdgeInsets.symmetric(
                                        vertical: 13,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(10),
                                      ),
                                    ),
                                    child: const Text(
                                      'Register Now',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // DISPLAY POSTER IMAGE

  Widget _buildPoster(ClubEvent event) {
    try {
      if (event.posterBase64 != null &&
          event.posterBase64!.isNotEmpty) {
        var encoded = event.posterBase64!.trim();

        if (encoded.startsWith('data:') &&
            encoded.contains(',')) {
          encoded = encoded.split(',').last;
        }

        return Image.memory(
          base64Decode(encoded),
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _posterPlaceholder(),
        );
      }

      if (event.posterPath != null &&
          event.posterPath!.isNotEmpty) {
        final path = event.posterPath!;

        if (path.startsWith('http://') ||
            path.startsWith('https://')) {
          return Image.network(
            path,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) =>
                _posterPlaceholder(),
          );
        }

        return Image.file(
          File(path),
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) =>
              _posterPlaceholder(),
        );
      }
    } catch (e) {
      debugPrint('Poster loading error: $e');
    }

    return _posterPlaceholder();
  }

  Widget _posterPlaceholder() {
    return Container(
      color: const Color(0xFFE8EEF8),
      alignment: Alignment.center,
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.image_outlined,
            size: 45,
            color: Color(0xFF54739E),
          ),
          SizedBox(height: 8),
          Text(
            'Event Poster',
            style: TextStyle(
              color: Color(0xFF54739E),
            ),
          ),
        ],
      ),
    );
  }
}