
import 'package:flutter/material.dart';

import '../../../academic_hub/presentation/pages/academic_hub_page.dart';
import '../../../amenities_print/presentation/pages/amenities_print_page.dart';
import '../../../announcement/data/announcement_api.dart';
import '../../../announcement/presentation/pages/announcements_page.dart';
import '../../../club_events/presentation/pages/club_events_page.dart';
import '../../../ev_tracker/presentation/pages/ev_tracker_page.dart';
import '../../../lost_found/presentation/pages/lost_found.dart';
import '../../../marketplace/presentation/pages/market_place_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, this.announcementApi});

  final AnnouncementApi? announcementApi;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int selectedIndex = 0;

 late final List<Widget> pages;

@override
void initState() {
  super.initState();

  pages = [
    HomeDashboard(announcementApi: widget.announcementApi),
    const CalendarTab(),
    const SearchTab(),
    const ProfileTab(),
  ];
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: selectedIndex,
        children: pages,
      ),

      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            selectedIndex = index;
          });
        },

        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),

          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Calendar',
          ),

          NavigationDestination(
            icon: Icon(Icons.search_outlined),
            selectedIcon: Icon(Icons.search),
            label: 'Search',
          ),

          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

// HOME DASHBOARD

class HomeDashboard extends StatelessWidget {
  const HomeDashboard({super.key, this.announcementApi});

  final AnnouncementApi? announcementApi;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(18),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // APP HEADER

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'CEG ONE',
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                IconButton(
                  onPressed: () {},
                  icon: const Icon(Icons.notifications_none),
                ),
              ],
            ),

            const SizedBox(height: 20),
          

            const SizedBox(height: 30),

            const Text(
              'Explore Campus',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 18),

            // FEATURE GRID

            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: 1.05,

                children: [

                  FeatureCard(
                    title: 'Announcements',
                    subtitle: 'College updates',
                    icon: Icons.campaign_outlined,
                    color: Colors.blue,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              AnnouncementsPage(api: announcementApi),
                        ),
                      );
                    },
                  ),

                  FeatureCard(
                    title: 'Club Events',
                    subtitle: 'Events and activities',
                    icon: Icons.event_outlined,
                    color: Colors.orange,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              const ClubEventsPage(),
                        ),
                      );
                    },
                  ),

                  FeatureCard(
                    title: 'Academic Hub',
                    subtitle: 'Notes and resources',
                    icon: Icons.school_outlined,
                    color: Colors.purple,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              const AcademicHubPage(),
                        ),
                      );
                    },
                  ),

                  FeatureCard(
                    title: 'Print Amenities',
                    subtitle: 'Upload and print PDFs',
                    icon: Icons.print_outlined,
                    color: Colors.teal,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              const AmenitiesPrintPage(),
                        ),
                      );
                    },
                  ),

                  FeatureCard(
                    title: 'EV Tracker',
                    subtitle: 'Track campus EVs',
                    icon: Icons.electric_car_outlined,
                    color: Colors.green,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              const EvTrackerPage(),
                        ),
                      );
                    },
                  ),

                  FeatureCard(
                    title: 'Lost & Found',
                    subtitle: 'Find lost belongings',
                    icon: Icons.find_in_page_outlined,
                    color: Colors.red,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              const LostFoundPage(),
                        ),
                      );
                    },
                  ),

                  FeatureCard(
                    title: 'Marketplace',
                    subtitle: 'Buy and sell things',
                    icon: Icons.shopping_bag_outlined,
                    color: Colors.indigo,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              const MarketPlacePage(),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// REUSABLE FEATURE CARD

class FeatureCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const FeatureCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),

      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,

        child: Padding(
          padding: const EdgeInsets.all(14),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,

            children: [
              Icon(
                icon,
                size: 36,
                color: color,
              ),

              const SizedBox(height: 15),

              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 5),

              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 11,
                  color: Colors.grey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// TEMPORARY BOTTOM NAVIGATION PAGES

class CalendarTab extends StatelessWidget {
  const CalendarTab({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text(
        'Campus Calendar',
        style: TextStyle(fontSize: 24),
      ),
    );
  }
}

class SearchTab extends StatelessWidget {
  const SearchTab({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(20),
        child: TextField(
          decoration: InputDecoration(
            hintText: 'Search CEG ONE...',
            prefixIcon: Icon(Icons.search),
            border: OutlineInputBorder(),
          ),
        ),
      ),
    );
  }
}

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text(
        'Student Profile',
        style: TextStyle(fontSize: 24),
      ),
    );
  }
}
