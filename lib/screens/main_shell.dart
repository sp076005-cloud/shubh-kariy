import 'package:material_ui/material_ui.dart';

import '../services/app_state.dart';
import '../theme/app_theme.dart';
import 'chat_screen.dart';
import 'create_seva_screen.dart';
import 'home_feed_screen.dart';
import 'profile_screen.dart';
import 'reels_screen.dart';
import 'search_explore_screen.dart';

class MainShell extends StatefulWidget {
  final AppState state;
  const MainShell({super.key, required this.state});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  String? _presetOccasion;
  String? _presetLocation;
  String? _presetHelperId;

  void _openInbox() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatInboxScreen(
          state: widget.state,
          onOpenThread: _openThread,
        ),
      ),
    );
  }

  void _openThread(String threadId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatThreadScreen(
          state: widget.state,
          threadId: threadId,
        ),
      ),
    );
  }

  void _jumpToBook({
    String? occasion,
    String? location,
    String? helperId,
  }) {
    setState(() {
      _presetOccasion = occasion;
      _presetLocation = location;
      _presetHelperId = helperId;
      _index = 2;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;

    final pages = [
      HomeFeedScreen(
        state: s,
        onOpenChats: _openInbox,
        onOpenCreate: () => setState(() => _index = 2),
        onBookSeva: (occ) => _jumpToBook(occasion: occ),
      ),
      SearchExploreScreen(
        state: s,
        onOpenChats: _openInbox,
        onOpenReels: () => setState(() => _index = 3),
        onBookWithPreset: ({occasion, location, helperId}) => _jumpToBook(
          occasion: occasion,
          location: location,
          helperId: helperId,
        ),
        onOpenThread: (thread) => _openThread(thread.id),
      ),
      CreateSevaScreen(
        state: s,
        initialOccasion: _presetOccasion,
        initialLocation: _presetLocation,
        initialHelperId: _presetHelperId,
        onOrderCreated: (thread) => _openThread(thread.id),
        onPostPublished: () => setState(() => _index = 0),
      ),
      ReelsScreen(
        state: s,
        onBookSeva: (occ) => _jumpToBook(occasion: occ),
      ),
      ProfileScreen(state: s),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        backgroundColor: _index == 3 ? Colors.black : null,
        selectedItemColor: _index == 3 ? Colors.white : AppTheme.emerald,
        unselectedItemColor: _index == 3 ? Colors.white60 : Colors.grey.shade600,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined, size: 27),
            activeIcon: Icon(Icons.home_rounded, size: 27),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.search_rounded, size: 27),
            activeIcon: Icon(Icons.search_rounded, size: 28),
            label: 'Explore',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.add_box_outlined, size: 28),
            activeIcon: Icon(Icons.add_box_rounded, size: 28),
            label: 'Create',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.movie_outlined, size: 26),
            activeIcon: Icon(Icons.movie_rounded, size: 26),
            label: 'Reels',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline_rounded, size: 27),
            activeIcon: Icon(Icons.person_rounded, size: 27),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
