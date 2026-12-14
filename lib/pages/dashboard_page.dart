import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../providers/auth_provider.dart';
import '../providers/theme_provider.dart';
import '../providers/notice_provider.dart';
import '../providers/dashboard_provider.dart';
import '../utils/helpers.dart';
import '../utils/notification_service.dart';
import '../utils/theme.dart';
import '../widgets/app_ui.dart';
import '../widgets/branded_loader.dart';
import 'attendance_page.dart';
import 'homework_page.dart';
import 'timetable_page.dart';
import 'marks_entry_page.dart';
import 'leave_page.dart';
import 'my_classes_page.dart';
import 'login_page.dart';
import 'profile_page.dart';
import 'notice_page.dart';
import 'study_material_page.dart';
import 'qr_scanner_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int _currentIndex = 0;
  final GlobalKey<HomeworkPageState> _homeworkKey = GlobalKey<HomeworkPageState>();
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = [
      const DashboardHome(),
      const AttendancePage(),
      const TimetablePage(),
      HomeworkPage(key: _homeworkKey),
    ];
    _registerPushToken();
    _setupNotificationListener();
  }

  void _setupNotificationListener() {
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      _handleNotificationTap(message.data);
    });

    FirebaseMessaging.instance.getInitialMessage().then((message) {
      if (message != null) {
        _handleNotificationTap(message.data);
      }
    });
  }

  void _handleNotificationTap(Map<String, dynamic> data) {
    if (!mounted) return;
    if (data['type'] == 'leave_status') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const LeavePage()),
      );
    }
  }

  void _registerPushToken() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.token != null) {
        NotificationService.registerToken(authProvider.token!);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: AppTheme.borderColor(context), width: 1),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (index) => setState(() => _currentIndex = index),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard_rounded),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.how_to_reg_outlined),
              selectedIcon: Icon(Icons.how_to_reg_rounded),
              label: 'Attendance',
            ),
            NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined),
              selectedIcon: Icon(Icons.calendar_month_rounded),
              label: 'Schedule',
            ),
            NavigationDestination(
              icon: Icon(Icons.menu_book_outlined),
              selectedIcon: Icon(Icons.menu_book_rounded),
              label: 'Homework',
            ),
          ],
        ),
      ),
      floatingActionButton: _currentIndex == 3
          ? FloatingActionButton.extended(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const CreateHomeworkPage()),
                ).then((_) => _homeworkKey.currentState?.refresh());
              },
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add Homework', style: TextStyle(fontWeight: FontWeight.w700)),
            )
          : null,
    );
  }
}

class DashboardHome extends StatefulWidget {
  const DashboardHome({super.key});

  @override
  State<DashboardHome> createState() => _DashboardHomeState();
}

class _DashboardHomeState extends State<DashboardHome> {
  @override
  void initState() {
    super.initState();
    _initialFetch();
    _fetchNotices();
  }

  void _initialFetch() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final dashboardProvider = Provider.of<DashboardProvider>(context, listen: false);
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.token != null) {
        dashboardProvider.fetchDashboardData(authProvider.token!);
      }
    });
  }

  void _fetchNotices() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.token != null) {
        Provider.of<NoticeProvider>(context, listen: false).fetchNotices(authProvider.token!);
      }
    });
  }

  Future<void> _refreshData() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final dashboardProvider = Provider.of<DashboardProvider>(context, listen: false);
    if (authProvider.token != null) {
      await Future.wait([
        dashboardProvider.fetchDashboardData(authProvider.token!),
        Provider.of<NoticeProvider>(context, listen: false).fetchNotices(authProvider.token!),
      ]);
    }
  }

  void _handleLogout() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    await authProvider.logout(context);
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const LoginPage()),
        (route) => false,
      );
    }
  }

  String _greetingText() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);
    final dashboardProvider = Provider.of<DashboardProvider>(context);
    final name = authProvider.user?['name'] ?? 'Teacher';
    final colorScheme = Theme.of(context).colorScheme;

    if (dashboardProvider.errorMessage == 'Unauthorized') {
      WidgetsBinding.instance.addPostFrameCallback((_) => _handleLogout());
    }

    return Scaffold(
      appBar: AppBar(
        leadingWidth: 58,
        leading: Padding(
          padding: const EdgeInsets.only(left: 14, top: 8, bottom: 8),
          child: GestureDetector(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfilePage())),
            child: CircleAvatar(
              backgroundColor: colorScheme.primary,
              child: Text(
                getInitials(name),
                style: const TextStyle(fontSize: 13, color: Colors.white, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ),
        title: const Text('EduCore'),
        actions: [
          IconButton(
            tooltip: 'QR Check-in',
            icon: const Icon(Icons.qr_code_scanner_rounded),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const QrScannerPage())),
          ),
          Consumer<NoticeProvider>(
            builder: (context, noticeProvider, _) {
              return Stack(
                alignment: Alignment.center,
                children: [
                  IconButton(
                    tooltip: 'Notices',
                    icon: const Icon(Icons.notifications_none_rounded),
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NoticePage())),
                  ),
                  if (noticeProvider.unreadCount > 0)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: colorScheme.error,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                        child: Text(
                          '${noticeProvider.unreadCount}',
                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          IconButton(
            tooltip: 'Switch Theme',
            icon: Icon(
              themeProvider.mode == ThemeMode.light
                  ? Icons.dark_mode_outlined
                  : Icons.light_mode_outlined,
            ),
            onPressed: () => themeProvider.toggleTheme(),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        child: dashboardProvider.isLoading
            ? const BrandedLoader(message: 'Loading your workspace...')
            : dashboardProvider.errorMessage != null
                ? AppErrorState(
                    message: dashboardProvider.errorMessage!,
                    onRetry: _refreshData,
                  )
                : _buildDashboardContent(dashboardProvider.dashboardData),
      ),
    );
  }

  Widget _buildDashboardContent(Map<String, dynamic>? dashboardData) {
    final teacher = dashboardData?['teacher'];
    final glance = dashboardData?['today_at_a_glance'];
    final schedule = dashboardData?['today_schedule'] as List?;
    final myClasses = dashboardData?['my_class'] as List? ?? [];
    final subjectClasses = dashboardData?['subject_classes'] as List? ?? [];
    final upcomingExams = dashboardData?['upcoming_exams'] as List?;
    final bool isHoliday = dashboardData?['is_holiday'] ?? false;
    final String holidayName = dashboardData?['holiday_name'] ?? 'Declared Holiday';

    final seen = <String>{};
    final uniqueClasses = [...myClasses, ...subjectClasses].where((c) {
      final key = '${c['class_id']}-${c['section_id']}';
      if (seen.contains(key)) return false;
      seen.add(key);
      return true;
    }).toList();

    dynamic currentSlot;
    if (!isHoliday && schedule != null) {
      for (final s in schedule) {
        if (s['status'] == 'current') {
          currentSlot = s;
          break;
        }
      }
    }

    return RefreshIndicator(
      onRefresh: _refreshData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeroWelcome(
              teacher?['name'] ?? 'Teacher',
              schedule?.length ?? 0,
              currentSlot,
              isHoliday,
              holidayName,
            ),
            const SizedBox(height: 18),
            _buildStatGrid(glance, uniqueClasses),
            const SizedBox(height: 20),
            _buildQuickToolsRow(),
            const SizedBox(height: 26),
            AppSectionHeader(
              title: "Today's Schedule",
              icon: Icons.schedule_rounded,
              actionLabel: 'Full Routine',
              onAction: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TimetablePage())),
            ),
            const SizedBox(height: 12),
            _buildScheduleList(schedule, isHoliday, holidayName),
            if (upcomingExams != null && upcomingExams.isNotEmpty) ...[
              const SizedBox(height: 24),
              AppSectionHeader(
                title: 'Upcoming Exams & Duties',
                icon: Icons.assignment_turned_in_rounded,
                actionLabel: 'View All',
                onAction: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TimetablePage())),
              ),
              const SizedBox(height: 12),
              _buildExamsList(upcomingExams),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHeroWelcome(
    String name,
    int periodCount,
    dynamic currentSlot,
    bool isHoliday,
    String holidayName,
  ) {
    final dateText = DateFormat('EEE, d MMM yyyy').format(DateTime.now());
    return AppHeroBanner(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.calendar_today_rounded, size: 12, color: Colors.white),
                    const SizedBox(width: 6),
                    Text(
                      dateText,
                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              if (currentSlot != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(color: Color(0xFFDC2626), shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'LIVE: ${currentSlot['subject_name']}',
                        style: const TextStyle(
                          color: AppTheme.lightPrimaryDark,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            '${_greetingText()},',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 14, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 2),
          Text(
            name,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 23,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(
                  isHoliday ? Icons.beach_access_rounded : Icons.event_note_rounded,
                  size: 16,
                  color: Colors.white,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isHoliday
                        ? 'Holiday today: $holidayName'
                        : '$periodCount class${periodCount == 1 ? '' : 'es'} scheduled for today',
                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatGrid(Map<String, dynamic>? glance, List classesList) {
    final attendance = glance?['attendance_status'];
    final marked = int.tryParse(attendance?['marked']?.toString() ?? '0') ?? 0;
    final total = int.tryParse(attendance?['total']?.toString() ?? '0') ?? 0;
    final pendingData = glance?['pending_marks'];
    final pending = (pendingData is Map) ? (pendingData['pending_exams'] ?? 0) : (pendingData ?? 0);

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.48,
      children: [
        _buildStatCard(
          label: 'My Classes',
          value: '${classesList.length}',
          sub: 'Assigned sections',
          icon: Icons.class_rounded,
          color: const Color(0xFF0284C7),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MyClassesPage())),
        ),
        _buildStatCard(
          label: 'Attendance',
          value: '$marked/$total',
          sub: total > 0 ? '${((marked / total) * 100).round()}% completed' : 'No sections yet',
          icon: Icons.how_to_reg_rounded,
          color: const Color(0xFF059669),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AttendancePage())),
        ),
        _buildStatCard(
          label: 'Marks Entry',
          value: '$pending',
          sub: 'Pending exams',
          icon: Icons.assignment_rounded,
          color: const Color(0xFFD97706),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MarksEntryPage())),
        ),
        _buildStatCard(
          label: 'Leave Quota',
          value: 'Leaves',
          sub: 'Balance & requests',
          icon: Icons.beach_access_rounded,
          color: const Color(0xFF7C3AED),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LeavePage())),
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required String label,
    required String value,
    required String sub,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return AppSurfaceCard(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 19),
              ),
              Icon(Icons.arrow_forward_ios_rounded, size: 12, color: colorScheme.onSurfaceVariant),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, height: 1.1),
              ),
              const SizedBox(height: 2),
              Text(
                '$label · $sub',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: colorScheme.onSurfaceVariant, fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickToolsRow() {
    return Consumer<NoticeProvider>(
      builder: (context, noticeProvider, _) {
        final unread = noticeProvider.unreadCount;
        return Row(
          children: [
            _quickToolTile(
              label: 'Materials',
              icon: Icons.library_books_rounded,
              color: const Color(0xFF0F766E),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StudyMaterialPage())),
            ),
            const SizedBox(width: 10),
            _quickToolTile(
              label: 'Marks',
              icon: Icons.grading_rounded,
              color: const Color(0xFFD97706),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MarksEntryPage())),
            ),
            const SizedBox(width: 10),
            _quickToolTile(
              label: 'Notices',
              icon: Icons.campaign_rounded,
              color: const Color(0xFF0284C7),
              badge: unread > 0 ? '$unread' : null,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NoticePage())),
            ),
            const SizedBox(width: 10),
            _quickToolTile(
              label: 'Profile',
              icon: Icons.person_rounded,
              color: const Color(0xFF6366F1),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfilePage())),
            ),
          ],
        );
      },
    );
  }

  Widget _quickToolTile({
    required String label,
    required IconData icon,
    required Color color,
    String? badge,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: AppSurfaceCard(
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        borderRadius: 16,
        onTap: onTap,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 20, color: color),
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            if (badge != null)
              Positioned(
                top: -4,
                right: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: AppTheme.lightDanger,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    badge,
                    style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildScheduleList(List? schedule, bool isHoliday, String holidayName) {
    if (isHoliday) {
      return AppSurfaceCard(
        accentColor: Theme.of(context).colorScheme.primary,
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(Icons.beach_access_rounded, color: Theme.of(context).colorScheme.primary, size: 26),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('School Closed Today', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(
                    holidayName,
                    style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (schedule == null || schedule.isEmpty) {
      return const AppSurfaceCard(
        child: AppEmptyState(
          icon: Icons.event_available_rounded,
          title: 'No classes scheduled today',
          subtitle: 'Check your weekly routine for upcoming sessions.',
        ),
      );
    }

    return Column(
      children: schedule.map((item) {
        final isCurrent = item['status'] == 'current';
        final colorScheme = Theme.of(context).colorScheme;
        final subjectColor = AppTheme.subjectColorFor(item['subject_id'] ?? item['subject_name']);

        return AppSurfaceCard(
          padding: const EdgeInsets.all(14),
          accentColor: isCurrent ? colorScheme.primary : subjectColor,
          borderColor: isCurrent ? colorScheme.primary.withValues(alpha: 0.5) : null,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TimetablePage())),
          child: Row(
            children: [
              Container(
                width: 66,
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                decoration: BoxDecoration(
                  color: isCurrent ? colorScheme.primary : AppTheme.subtleSurface(context),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Text(
                      formatTime12hr(item['start_time']).split(' ')[0],
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: isCurrent ? Colors.white : colorScheme.onSurface,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      formatTime12hr(item['start_time']).split(' ').last,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: isCurrent ? Colors.white70 : colorScheme.onSurfaceVariant,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${item['subject_name']}',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${item['class_name']} ${item['section_name']} • ${item['period_name'] ?? 'Period'}',
                      style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 12, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
              if (isCurrent)
                AppStatusPill(label: 'LIVE', color: colorScheme.error)
              else
                Icon(Icons.chevron_right_rounded, color: colorScheme.onSurfaceVariant),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildExamsList(List exams) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      children: exams.map((exam) {
        final isDuty = exam['duty_type'] == 'invigilator';
        final color = isDuty ? AppTheme.lightWarning : colorScheme.primary;

        return AppSurfaceCard(
          padding: const EdgeInsets.all(14),
          accentColor: color,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TimetablePage())),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(isDuty ? Icons.security_rounded : Icons.assignment_rounded, color: color, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${exam['exam_name']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                    const SizedBox(height: 2),
                    Text(
                      '${exam['subject_name']} • ${exam['class_name']}',
                      style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatDate(exam['exam_date']).split(' ').take(2).join(' '),
                    style: TextStyle(color: colorScheme.primary, fontWeight: FontWeight.w800, fontSize: 12),
                  ),
                  Text(
                    formatTime12hr(exam['start_time']),
                    style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 11),
                  ),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
