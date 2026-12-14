import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../pages/my_classes_page.dart';
import '../pages/attendance_page.dart';
import '../pages/notice_page.dart';
import '../pages/homework_page.dart';
import '../pages/timetable_page.dart';
import '../pages/marks_entry_page.dart';
import '../pages/leave_page.dart';
import '../pages/study_material_page.dart';
import '../pages/profile_page.dart';
import '../pages/login_page.dart';
import '../utils/helpers.dart';
import '../utils/theme.dart';

class AppDrawer extends StatelessWidget {
  final String currentRoute;
  const AppDrawer({super.key, this.currentRoute = 'Dashboard'});

  void _handleLogout(BuildContext context) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    await authProvider.logout(context);
    if (context.mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const LoginPage()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.user;
    final name = user?['name'] ?? 'Teacher';
    final email = user?['email'] ?? 'EduCore Teacher Portal';
    final colorScheme = Theme.of(context).colorScheme;

    return Drawer(
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 24, 20, 22),
            decoration: BoxDecoration(gradient: AppTheme.heroGradient(context)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: Colors.white,
                  child: Text(
                    getInitials(name),
                    style: TextStyle(
                      fontSize: 20,
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  email,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              children: [
                _buildDrawerItem(context, Icons.dashboard_rounded, 'Dashboard', currentRoute == 'Dashboard', () {
                  Navigator.pop(context);
                }),
                _buildDrawerItem(context, Icons.class_rounded, 'My Classes', currentRoute == 'My Classes', () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const MyClassesPage()));
                }),
                _buildDrawerItem(context, Icons.how_to_reg_rounded, 'Attendance', currentRoute == 'Attendance', () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const AttendancePage()));
                }),
                _buildDrawerItem(context, Icons.calendar_month_rounded, 'Timetable', currentRoute == 'Timetable', () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const TimetablePage()));
                }),
                _buildDrawerItem(context, Icons.menu_book_rounded, 'Homework', currentRoute == 'Homework', () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const HomeworkPage()));
                }),
                _buildDrawerItem(context, Icons.assignment_rounded, 'Marks Entry', currentRoute == 'Marks Entry', () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const MarksEntryPage()));
                }),
                _buildDrawerItem(context, Icons.library_books_rounded, 'Study Materials', currentRoute == 'Study Materials', () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const StudyMaterialPage()));
                }),
                _buildDrawerItem(context, Icons.notifications_rounded, 'Notices', currentRoute == 'Notices', () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const NoticePage()));
                }),
                _buildDrawerItem(context, Icons.beach_access_rounded, 'Leaves', currentRoute == 'Leaves', () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const LeavePage()));
                }),
                _buildDrawerItem(context, Icons.person_outline_rounded, 'Profile', currentRoute == 'Profile', () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfilePage()));
                }),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
            child: ListTile(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              leading: Icon(Icons.logout_rounded, color: colorScheme.error),
              title: Text(
                'Sign Out',
                style: TextStyle(fontWeight: FontWeight.w700, color: colorScheme.error),
              ),
              onTap: () => _handleLogout(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawerItem(
    BuildContext context,
    IconData icon,
    String title,
    bool selected,
    VoidCallback onTap,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        tileColor: selected ? colorScheme.primary.withValues(alpha: 0.12) : null,
        leading: Icon(icon, size: 21, color: selected ? colorScheme.primary : colorScheme.onSurfaceVariant),
        title: Text(
          title,
          style: TextStyle(
            fontSize: 14,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? colorScheme.primary : colorScheme.onSurface,
          ),
        ),
        onTap: onTap,
        selected: selected,
      ),
    );
  }
}
