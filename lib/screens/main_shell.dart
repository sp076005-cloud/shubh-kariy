import 'package:material_ui/material_ui.dart';

import '../services/app_state.dart';
import '../theme/app_theme.dart';
import 'chat_screen.dart';
import 'create_seva_screen.dart';
import 'home_feed_screen.dart';
import 'profile_screen.dart';
import 'reels_screen.dart';

class MainShell extends StatefulWidget {
  final AppState state;
  const MainShell({super.key, required this.state});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  String? _presetOccasion;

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

  void _jumpToBook(String? occasion) {
    setState(() {
      _presetOccasion = occasion;
      _index = 2;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final unread = s.totalUnread;

    final pages = [
      HomeFeedScreen(
        state: s,
        onOpenChats: () => setState(() => _index = 3),
        onOpenCreate: () => setState(() => _index = 2),
        onBookSeva: _jumpToBook,
      ),
      ReelsScreen(
        state: s,
        onBookSeva: _jumpToBook,
      ),
      CreateSevaScreen(
        state: s,
        initialOccasion: _presetOccasion,
        onOrderCreated: (thread) {
          setState(() => _index = 3);
          _openThread(thread.id);
        },
        onPostPublished: () => setState(() => _index = 0),
      ),
      ChatInboxScreen(
        state: s,
        onOpenThread: _openThread,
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
        backgroundColor: _index == 1 ? Colors.black : null,
        selectedItemColor: _index == 1 ? Colors.white : AppTheme.emerald,
        unselectedItemColor: _index == 1 ? Colors.white60 : Colors.grey.shade600,
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined, size: 27),
            activeIcon: Icon(Icons.home_rounded, size: 27),
            label: 'Home',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.movie_outlined, size: 26),
            activeIcon: Icon(Icons.movie_rounded, size: 26),
            label: 'Reels',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.add_box_outlined, size: 28),
            activeIcon: Icon(Icons.add_box_rounded, size: 28),
            label: 'Create',
          ),
          BottomNavigationBarItem(
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.chat_bubble_outline_rounded, size: 25),
                if (unread > 0)
                  Positioned(
                    right: -5,
                    top: -4,
                    child: Container(
                      padding: const EdgeInsets.all(3.5),
                      decoration: const BoxDecoration(
                        color: AppTheme.coral,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$unread',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            activeIcon: const Icon(Icons.chat_bubble_rounded, size: 25),
            label: 'Chats',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.person_outline_rounded, size: 27),
            activeIcon: Icon(Icons.person_rounded, size: 27),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
