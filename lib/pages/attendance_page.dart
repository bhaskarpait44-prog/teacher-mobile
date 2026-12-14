import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../providers/auth_provider.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';
import '../widgets/branded_loader.dart';
import '../widgets/app_ui.dart';
import '../utils/theme.dart';

class AttendancePage extends StatefulWidget {

  const AttendancePage({super.key});

  @override
  State<AttendancePage> createState() => _AttendancePageState();
}

class _AttendancePageState extends State<AttendancePage> {
  bool _isLoading = true;
  List<dynamic> _classes = [];
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchAttendanceStatus();
  }

  Future<void> _fetchAttendanceStatus() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;
      final response = await http.get(
        Uri.parse('${ApiConstants.baseUrl}/teacher/attendance/status'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (mounted) {
          setState(() {
            _classes = data['data']['classes'] ?? [];
            _isLoading = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _errorMessage = 'Failed to load attendance status';
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'An error occurred: $e';
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Attendance'),
        actions: [
          IconButton(
            icon: const Icon(Icons.history_rounded),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AttendanceReportsPage()),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _fetchAttendanceStatus,
          child: _isLoading
              ? const BrandedLoader(message: 'Loading Attendance...')
              : _errorMessage != null
                  ? _buildErrorWidget()
                  : _buildClassList(),
        ),
      ),
    );
  }

  Widget _buildErrorWidget() {
    return AppErrorState(message: _errorMessage!, onRetry: _fetchAttendanceStatus);
  }

  Widget _buildClassList() {
    if (_classes.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 80),
          AppEmptyState(
            icon: Icons.how_to_reg_rounded,
            title: 'No classes assigned to you',
            subtitle: 'Assigned classes for attendance will appear here.',
          ),
        ],
      );
    }

    final totalSections = _classes.length;
    final markedSections = _classes.where((item) {
      final total = int.tryParse(item['total_students']?.toString() ?? '0') ?? 0;
      final marked = int.tryParse(item['marked_students']?.toString() ?? '0') ?? 0;
      return total > 0 && marked >= total;
    }).length;

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      itemCount: _classes.length + 1,
      itemBuilder: (context, idx) {
        if (idx == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: AppHeroBanner(
              padding: const EdgeInsets.all(18),
              borderRadius: 20,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          formatDate(DateTime.now().toIso8601String()),
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.82), fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$markedSections of $totalSections Sections Marked',
                          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          markedSections == totalSections && totalSections > 0
                              ? 'All attendance submitted for today'
                              : 'Tap any section below to mark or update',
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.fact_check_rounded, color: Colors.white, size: 28),
                  ),
                ],
              ),
            ),
          );
        }

        final item = _classes[idx - 1];
        final total = int.tryParse(item['total_students']?.toString() ?? '0') ?? 0;
        final marked = int.tryParse(item['marked_students']?.toString() ?? '0') ?? 0;
        final bool isFullyMarked = marked >= total && total > 0;
        final bool isCT = item['is_class_teacher'] == true;
        final bool isInvig = item['is_invigilator_today'] == true;
        final statusColor = isFullyMarked ? AppTheme.lightSuccess : AppTheme.lightWarning;
        final colorScheme = Theme.of(context).colorScheme;
        final double progress = total > 0 ? (marked / total).clamp(0.0, 1.0) : 0.0;

        return AppSurfaceCard(
          accentColor: statusColor,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => MarkAttendancePage(
                  classId: item['class_id'],
                  sectionId: item['section_id'],
                  className: item['class_name'],
                  sectionName: item['section_name'],
                  isClassTeacher: isCT,
                  isInvigilator: isInvig,
                ),
              ),
            ).then((_) => _fetchAttendanceStatus());
          },
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  isFullyMarked ? Icons.check_circle_rounded : Icons.groups_rounded,
                  color: statusColor,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${item['class_name']} ${item['section_name']}',
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                          ),
                        ),
                        if (isCT)
                          AppStatusPill(label: 'CLASS TEACHER', color: colorScheme.primary)
                        else if (isInvig)
                          const AppStatusPill(label: 'INVIGILATOR', color: AppTheme.lightWarning),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '$marked / $total students marked',
                          style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant, fontWeight: FontWeight.w500),
                        ),
                        Text(
                          total > 0 ? '${(progress * 100).round()}%' : '0%',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: statusColor),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 6,
                        backgroundColor: AppTheme.subtleSurface(context),
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right_rounded, color: colorScheme.onSurfaceVariant),
            ],
          ),
        );
      },
    );
  }
}

class MarkAttendancePage extends StatefulWidget {
  final int classId;
  final int sectionId;
  final String className;
  final String sectionName;
  final bool isClassTeacher;
  final bool isInvigilator;

  const MarkAttendancePage({
    super.key,
    required this.classId,
    required this.sectionId,
    required this.className,
    required this.sectionName,
    required this.isClassTeacher,
    this.isInvigilator = false,
  });

  @override
  State<MarkAttendancePage> createState() => _MarkAttendancePageState();
}

class _MarkAttendancePageState extends State<MarkAttendancePage> {
  bool _isLoading = true;
  bool _isSaving = false;
  List<dynamic> _students = [];
  final Map<int, String> _attendance = {};
  DateTime _selectedDate = DateTime.now();
  String? _errorMessage;
  bool _requiresReason = false;
  bool _alreadyMarked = false;
  bool _isHoliday = false;
  bool _isNonWorkingDay = false;
  bool _isOnLeave = false;
  String? _holidayName;
  String _searchQuery = '';
  final _reasonController = TextEditingController();
  final _searchController = TextEditingController();

  static const List<String> _quickReasons = [
    'Wrong status marked earlier',
    'Student arrived late to class',
    'Correction after checking register',
    'Medical or office correction',
  ];

  bool get _canMark => widget.isClassTeacher || widget.isInvigilator;
  bool get _markingBlocked => _isHoliday || _isNonWorkingDay || _isOnLeave;

  String _formatLocalYmd(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  void initState() {
    super.initState();
    _fetchStudents();
  }

  @override
  void dispose() {
    _reasonController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchStudents() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;
      final dateStr = _formatLocalYmd(_selectedDate);

      final response = await http.get(
        Uri.parse('${ApiConstants.baseUrl}/teacher/attendance/students?class_id=${widget.classId}&section_id=${widget.sectionId}&date=$dateStr'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (mounted) {
          setState(() {
            _students = data['data']['students'] ?? [];
            _requiresReason = data['data']['requires_reason'] ?? false;
            _alreadyMarked = data['data']['already_marked'] == true;
            _isHoliday = data['data']['is_holiday'] ?? false;
            _isNonWorkingDay = data['data']['is_non_working_day'] ?? false;
            _isOnLeave = data['data']['is_on_leave'] ?? false;
            _holidayName = data['data']['holiday']?['name'];
            _reasonController.clear();

            _attendance.clear();
            for (var student in _students) {
              _attendance[student['enrollment_id']] = student['status'] ?? 'present';
            }
            _isLoading = false;
          });
        }
      } else {
        final errData = jsonDecode(response.body);
        if (mounted) {
          setState(() {
            if (response.statusCode == 403) {
              _errorMessage = errData['message'] ?? 'Only the assigned class teacher or today\'s invigilator is eligible.';
            } else {
              _errorMessage = errData['message'] ?? 'Failed to load students';
            }
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'An error occurred: $e';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _showSuccessAnimation() async {
    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      transitionDuration: const Duration(milliseconds: 400),
      pageBuilder: (context, anim1, anim2) {
        return Center(
          child: ScaleTransition(
            scale: CurvedAnimation(parent: anim1, curve: Curves.elasticOut),
            child: Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.green.withValues(alpha: 0.3),
                    blurRadius: 20,
                    spreadRadius: 5,
                  )
                ],
              ),
              child: const Icon(
                Icons.check_rounded,
                color: Colors.green,
                size: 80,
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _onSubmitPressed() async {
    if (!_canMark) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Only the class teacher or today\'s invigilator can mark attendance.'), backgroundColor: Colors.red),
      );
      return;
    }

    if (_markingBlocked) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Attendance cannot be marked on a holiday, non-working day, or approved leave.'), backgroundColor: Colors.red),
      );
      return;
    }

    if (_requiresReason) {
      final confirmed = await _showReasonDialog();
      if (!confirmed) return;
    }

    await _submitAttendance();
  }

  Future<bool> _showReasonDialog() async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: !_isSaving,
      builder: (dialogContext) {
        final colorScheme = Theme.of(dialogContext).colorScheme;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final currentText = _reasonController.text.trim();
            final remaining = 10 - currentText.length;
            final isReady = remaining <= 0;

            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Text(
                _alreadyMarked ? 'Why are you updating attendance?' : 'Why are you marking past attendance?',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _alreadyMarked
                          ? 'Attendance for this date is already saved. Tap a quick reason below or type a short note to keep a record.'
                          : 'You are marking attendance for a past date. Tap a quick reason below or type a short note before saving.',
                      style: TextStyle(fontSize: 13, color: colorScheme.onSurfaceVariant, height: 1.4),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Quick reasons (tap one):',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: colorScheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _quickReasons.map((preset) {
                        final selected = currentText == preset;
                        return ChoiceChip(
                          label: Text(preset, style: const TextStyle(fontSize: 12)),
                          selected: selected,
                          onSelected: (_) {
                            _reasonController.text = preset;
                            setDialogState(() {});
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _reasonController,
                      maxLines: 3,
                      autofocus: true,
                      onChanged: (_) => setDialogState(() {}),
                      decoration: InputDecoration(
                        labelText: 'Reason note',
                        hintText: 'Example: Student arrived late, or marked absent by mistake...',
                        helperText: isReady
                            ? 'Looks good — ready to save'
                            : 'Please type $remaining more letter${remaining == 1 ? '' : 's'}',
                        helperStyle: TextStyle(
                          color: isReady ? AppTheme.lightSuccess : AppTheme.lightWarning,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: isReady ? () => Navigator.of(dialogContext).pop(true) : null,
                  child: Text(_alreadyMarked ? 'Save & Update' : 'Save Attendance'),
                ),
              ],
            );
          },
        );
      },
    );
    return result == true;
  }

  Future<void> _submitAttendance() async {
    if (!_canMark) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Only the class teacher or today\'s invigilator can mark attendance.'), backgroundColor: Colors.red),
      );
      return;
    }

    if (_markingBlocked) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Attendance cannot be marked on a holiday, non-working day, or approved leave.'), backgroundColor: Colors.red),
      );
      return;
    }

    if (_requiresReason && _reasonController.text.trim().length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reason must be at least 10 characters when editing or marking past attendance.')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;

      final records = _attendance.entries.map((e) => {
        'enrollment_id': e.key,
        'status': e.value,
      }).toList();

      final response = await http.post(
        Uri.parse('${ApiConstants.baseUrl}/teacher/attendance/bulk-mark'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'class_id': widget.classId,
          'section_id': widget.sectionId,
          'date': _formatLocalYmd(_selectedDate),
          'records': records,
          'reason': _reasonController.text.trim(),
        }),
      );

      if (response.statusCode == 200) {
        if (mounted) {
          // Show success animation
          _showSuccessAnimation();

          // Wait for animation and close
          await Future.delayed(const Duration(seconds: 2));
          if (mounted) {
            Navigator.of(context, rootNavigator: true).pop(); // Close dialog
            Navigator.pop(context); // Go back to attendance status
          }
        }
      } else {
        final data = jsonDecode(response.body);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(data['message'] ?? 'Failed to submit attendance'), backgroundColor: Colors.red),
          );
          setState(() => _isSaving = false);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final filteredStudents = _searchQuery.trim().isEmpty
        ? _students
        : _students.where((s) {
            final q = _searchQuery.trim().toLowerCase();
            final name = '${s['first_name'] ?? ''} ${s['last_name'] ?? ''}'.toLowerCase();
            final roll = '${s['roll_number'] ?? ''}'.toLowerCase();
            return name.contains(q) || roll.contains(q);
          }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.className} - ${widget.sectionName}'),
        actions: [
          if (_canMark)
            IconButton(
              icon: const Icon(Icons.calendar_month_rounded),
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _selectedDate,
                  firstDate: DateTime.now().subtract(const Duration(days: 365)),
                  lastDate: DateTime.now(),
                );
                if (picked != null) {
                  setState(() => _selectedDate = picked);
                  _fetchStudents();
                }
              },
            ),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const BrandedLoader(message: 'Loading Students...')
            : !_canMark
                ? _buildUnauthorizedView()
                : _errorMessage != null
                    ? AppErrorState(message: _errorMessage!, onRetry: _fetchStudents)
                    : Column(
                        children: [
                          _buildHeader(),
                          if (_isHoliday || _isNonWorkingDay || _isOnLeave)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                              color: colorScheme.error.withValues(alpha: 0.1),
                              child: Row(
                                children: [
                                  Icon(Icons.block_rounded, color: colorScheme.error, size: 18),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _isHoliday
                                          ? 'Holiday: ${_holidayName ?? 'School Holiday'} (marking disabled)'
                                          : _isNonWorkingDay
                                              ? 'Non-working day (marking disabled)'
                                              : 'You have an approved leave on this date',
                                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: colorScheme.error),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                            child: TextField(
                              controller: _searchController,
                              onChanged: (val) => setState(() => _searchQuery = val),
                              decoration: InputDecoration(
                                hintText: 'Search student name or roll no…',
                                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                                suffixIcon: _searchQuery.isNotEmpty
                                    ? IconButton(
                                        icon: const Icon(Icons.close_rounded, size: 18),
                                        onPressed: () {
                                          _searchController.clear();
                                          setState(() => _searchQuery = '');
                                        },
                                      )
                                    : null,
                                isDense: true,
                              ),
                            ),
                          ),
                          Expanded(
                            child: filteredStudents.isEmpty
                                ? const AppEmptyState(
                                    icon: Icons.search_off_rounded,
                                    title: 'No matching students',
                                    subtitle: 'Try a different name or roll number.',
                                  )
                                : ListView.builder(
                                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                                    itemCount: filteredStudents.length,
                                    itemBuilder: (context, index) {
                                      final student = filteredStudents[index];
                                      final enrollmentId = student['enrollment_id'];
                                      final status = _attendance[enrollmentId];
                                      final statusColor = getStatusColor(status, context);
                                      final fullName = '${student['first_name']} ${student['last_name']}';

                                      return AppSurfaceCard(
                                        margin: const EdgeInsets.only(bottom: 10),
                                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                        accentColor: statusColor,
                                        child: Row(
                                          children: [
                                            CircleAvatar(
                                              radius: 20,
                                              backgroundColor: colorScheme.primary.withValues(alpha: 0.12),
                                              child: Text(
                                                getInitials(fullName),
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w800,
                                                  color: colorScheme.primary,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    fullName,
                                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                                                  ),
                                                  Text(
                                                    'Roll: ${student['roll_number'] ?? 'N/A'}',
                                                    style: TextStyle(fontSize: 11, color: colorScheme.onSurfaceVariant),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            _buildStatusChip(enrollmentId, status),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                          ),
                        ],
                      ),
      ),
      bottomNavigationBar: _isLoading || _errorMessage != null || !_canMark ? null : _buildBottomBar(),
    );
  }

  Widget _buildUnauthorizedView() {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.info_outline_rounded, size: 64, color: colorScheme.primary),
            const SizedBox(height: 16),
            const Text(
              'Only the assigned class teacher or today\'s invigilator is eligible to mark or edit attendance.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final presentCount = _attendance.values.where((v) => v == 'present').length;
    final absentCount = _attendance.values.where((v) => v == 'absent').length;
    final lateCount = _attendance.values.where((v) => v == 'late').length;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        border: Border(bottom: BorderSide(color: AppTheme.borderColor(context))),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    formatDate(_formatLocalYmd(_selectedDate)),
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                  Text('${_students.length} Students', style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
              if (_canMark && !_markingBlocked)
                Row(
                  children: [
                    OutlinedButton(
                      onPressed: () {
                        setState(() {
                          for (var student in _students) {
                            _attendance[student['enrollment_id']] = 'present';
                          }
                        });
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.lightSuccess,
                        side: BorderSide(color: AppTheme.lightSuccess.withValues(alpha: 0.4)),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        minimumSize: Size.zero,
                      ),
                      child: const Text('All P', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () {
                        setState(() {
                          for (var student in _students) {
                            _attendance[student['enrollment_id']] = 'absent';
                          }
                        });
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.lightDanger,
                        side: BorderSide(color: AppTheme.lightDanger.withValues(alpha: 0.4)),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        minimumSize: Size.zero,
                      ),
                      child: const Text('All A', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              AppStatusPill(label: 'PRESENT: $presentCount', color: AppTheme.lightSuccess),
              const SizedBox(width: 8),
              AppStatusPill(label: 'ABSENT: $absentCount', color: AppTheme.lightDanger),
              const SizedBox(width: 8),
              AppStatusPill(label: 'LATE: $lateCount', color: AppTheme.lightWarning),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusChip(int enrollmentId, String? status) {
    if (!_canMark || _markingBlocked) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: getStatusColor(status, context).withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          status?.toUpperCase() ?? 'N/A',
          style: TextStyle(color: getStatusColor(status, context), fontWeight: FontWeight.bold, fontSize: 11),
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildStatusButton(enrollmentId, 'present', status == 'present'),
        const SizedBox(width: 4),
        _buildStatusButton(enrollmentId, 'absent', status == 'absent'),
        const SizedBox(width: 4),
        _buildStatusButton(enrollmentId, 'late', status == 'late'),
        const SizedBox(width: 4),
        _buildStatusButton(enrollmentId, 'half_day', status == 'half_day'),
      ],
    );
  }

  Widget _buildStatusButton(int enrollmentId, String status, bool isSelected) {
    final color = getStatusColor(status, context);
    final label = status == 'half_day' ? 'HD' : status[0].toUpperCase();

    return InkWell(
      onTap: () => setState(() => _attendance[enrollmentId] = status),
      borderRadius: BorderRadius.circular(8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: isSelected ? color : color.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? color : color.withValues(alpha: 0.2),
            width: 1.5,
          ),
        ),
        child: Center(
          child: isSelected
              ? const Icon(Icons.check_rounded, color: Colors.white, size: 18)
              : Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    if (!_canMark) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        border: Border(top: BorderSide(color: AppTheme.borderColor(context))),
      ),
      child: SafeArea(
        child: ElevatedButton(
          onPressed: (_isSaving || _markingBlocked) ? null : _onSubmitPressed,
          child: _isSaving
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                )
              : Text(
                  _markingBlocked
                      ? 'Attendance Locked for Date'
                      : (_alreadyMarked ? 'Update Attendance' : 'Save Attendance'),
                ),
        ),
      ),
    );
  }
}

class AttendanceReportsPage extends StatefulWidget {
  const AttendanceReportsPage({super.key});

  @override
  State<AttendanceReportsPage> createState() => _AttendanceReportsPageState();
}

class _AttendanceReportsPageState extends State<AttendanceReportsPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int? _selectedClassId;
  int? _selectedSectionId;
  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;
  List<dynamic> _classes = [];
  bool _isLoadingClasses = true;
  bool _isLoadingData = false;
  
  List<dynamic> _registerData = [];
  List<dynamic> _summaryData = [];
  List<dynamic> _thresholdData = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        _fetchActiveTabData();
      }
    });
    _fetchClasses();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _fetchClasses() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;
      final response = await http.get(
        Uri.parse('${ApiConstants.baseUrl}/teacher/my-classes'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (mounted) {
          setState(() {
            final myClass = data['data']?['my_class'] ?? [];
            final subjectClasses = data['data']?['subject_classes'] ?? [];
            final seen = <String>{};
            final merged = <dynamic>[];
            for (final c in [...myClass, ...subjectClasses]) {
              final key = '${c['class_id']}-${c['section_id']}';
              if (!seen.contains(key)) {
                seen.add(key);
                merged.add(c);
              }
            }
            _classes = merged;

            if (_classes.isNotEmpty) {
              _selectedClassId = _classes[0]['class_id'];
              _selectedSectionId = _classes[0]['section_id'];
              _fetchActiveTabData();
            }
            _isLoadingClasses = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load classes: $e'), backgroundColor: Colors.red),
        );
        setState(() => _isLoadingClasses = false);
      }
    }
  }

  void _fetchActiveTabData() {
    switch (_tabController.index) {
      case 0:
        _fetchRegister();
        break;
      case 1:
        _fetchSummary();
        break;
      case 2:
        _fetchThreshold();
        break;
    }
  }

  (String, String) _monthDateRange() {
    final from = '$_selectedYear-${_selectedMonth.toString().padLeft(2, '0')}-01';
    final now = DateTime.now();
    final daysInMonth = DateUtils.getDaysInMonth(_selectedYear, _selectedMonth);
    final isCurrentMonth = _selectedYear == now.year && _selectedMonth == now.month;
    final endDay = isCurrentMonth ? now.day : daysInMonth;
    final to = '$_selectedYear-${_selectedMonth.toString().padLeft(2, '0')}-${endDay.toString().padLeft(2, '0')}';
    return (from, to);
  }

  Future<void> _fetchRegister() async {
    if (_selectedClassId == null) return;
    setState(() => _isLoadingData = true);
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final response = await http.get(
        Uri.parse('${ApiConstants.baseUrl}/teacher/attendance/register?class_id=$_selectedClassId&section_id=$_selectedSectionId&month=$_selectedMonth&year=$_selectedYear'),
        headers: {'Authorization': 'Bearer ${authProvider.token}'},
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final payload = data['data'];
        if (mounted) {
          setState(() {
            _registerData = payload is Map ? (payload['students'] ?? []) : (payload ?? []);
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load register: $e'), backgroundColor: Colors.red),
        );
      }
    }
    if (mounted) setState(() => _isLoadingData = false);
  }

  Future<void> _fetchSummary() async {
    if (_selectedClassId == null) return;
    setState(() => _isLoadingData = true);
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final (from, to) = _monthDateRange();
      final response = await http.get(
        Uri.parse('${ApiConstants.baseUrl}/teacher/attendance/reports/summary?class_id=$_selectedClassId&section_id=$_selectedSectionId&from=$from&to=$to'),
        headers: {'Authorization': 'Bearer ${authProvider.token}'},
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final payload = data['data'];
        if (mounted) {
          setState(() {
            _summaryData = payload is Map ? (payload['students'] ?? []) : (payload ?? []);
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load summary: $e'), backgroundColor: Colors.red),
        );
      }
    }
    if (mounted) setState(() => _isLoadingData = false);
  }

  Future<void> _fetchThreshold() async {
    if (_selectedClassId == null) return;
    setState(() => _isLoadingData = true);
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final (from, to) = _monthDateRange();
      final response = await http.get(
        Uri.parse('${ApiConstants.baseUrl}/teacher/attendance/reports/below-threshold?class_id=$_selectedClassId&section_id=$_selectedSectionId&from=$from&to=$to'),
        headers: {'Authorization': 'Bearer ${authProvider.token}'},
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final payload = data['data'];
        if (mounted) {
          setState(() {
            _thresholdData = payload is Map ? (payload['students'] ?? []) : (payload ?? []);
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load threshold data: $e'), backgroundColor: Colors.red),
        );
      }
    }
    if (mounted) setState(() => _isLoadingData = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Attendance Reports'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Register'),
            Tab(text: 'Summary'),
            Tab(text: 'Below 75%'),
          ],
        ),
      ),
      body: SafeArea(
        child: _isLoadingClasses
            ? const BrandedLoader(message: 'Loading Reports...')
            : _classes.isEmpty
                ? const AppEmptyState(
                    icon: Icons.assessment_outlined,
                    title: 'No classes assigned',
                    subtitle: 'Attendance reports appear once classes are assigned.',
                  )
                : TabBarView(
                    controller: _tabController,
                    children: [
                      _buildRegisterTab(),
                      _buildSummaryTab(),
                      _buildThresholdTab(),
                    ],
                  ),
      ),
    );
  }

  Widget _buildClassSelector() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: DropdownButtonFormField<String>(
        initialValue: _selectedClassId != null ? '$_selectedClassId-$_selectedSectionId' : null,
        decoration: const InputDecoration(labelText: 'Select Class', isDense: true),
        items: _classes.map((c) {
          return DropdownMenuItem(
            value: '${c['class_id']}-${c['section_id']}',
            child: Text('${c['class_name']} ${c['section_name']}'),
          );
        }).toList(),
        onChanged: (val) {
          if (val != null) {
            final parts = val.split('-');
            setState(() {
              _selectedClassId = int.parse(parts[0]);
              _selectedSectionId = int.parse(parts[1]);
              _fetchActiveTabData();
            });
          }
        },
      ),
    );
  }

  Widget _buildRegisterTab() {
    return Column(
      children: [
        _buildClassSelector(),
        _buildMonthYearPicker(),
        Expanded(
          child: _isLoadingData
              ? const BrandedLoader(message: 'Loading Register...')
              : _registerData.isEmpty
                  ? const AppEmptyState(
                      icon: Icons.grid_off_rounded,
                      title: 'No register data',
                      subtitle: 'No enrolled students or attendance records for this month.',
                    )
                  : _buildRegisterGrid(),
        ),
      ],
    );
  }

  Widget _buildMonthYearPicker() {
    final currentYear = DateTime.now().year;
    final years = [currentYear - 1, currentYear, currentYear + 1];
    if (!years.contains(_selectedYear)) years.add(_selectedYear);
    years.sort();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
      child: Row(
        children: [
          Expanded(
            child: DropdownButtonFormField<int>(
              initialValue: _selectedMonth,
              decoration: const InputDecoration(labelText: 'Month', isDense: true),
              items: List.generate(12, (i) => DropdownMenuItem(value: i + 1, child: Text(getMonthName(i + 1)))),
              onChanged: (val) {
                if (val != null) {
                  setState(() => _selectedMonth = val);
                  _fetchActiveTabData();
                }
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: DropdownButtonFormField<int>(
              initialValue: _selectedYear,
              decoration: const InputDecoration(labelText: 'Year', isDense: true),
              items: years.map((y) => DropdownMenuItem(value: y, child: Text('$y'))).toList(),
              onChanged: (val) {
                if (val != null) {
                  setState(() => _selectedYear = val);
                  _fetchActiveTabData();
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  String getMonthName(int m) {
    return const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][m - 1];
  }

  Widget _buildRegisterGrid() {
    final daysCount = DateUtils.getDaysInMonth(_selectedYear, _selectedMonth);
    final monthPrefix = '$_selectedYear-${_selectedMonth.toString().padLeft(2, '0')}';

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SingleChildScrollView(
        child: DataTable(
          columnSpacing: 18,
          columns: [
            const DataColumn(label: Text('Student', style: TextStyle(fontWeight: FontWeight.w800))),
            const DataColumn(label: Text('%', style: TextStyle(fontWeight: FontWeight.w800))),
            ...List.generate(daysCount, (i) => DataColumn(label: Text('${i + 1}', style: const TextStyle(fontSize: 10)))),
          ],
          rows: _registerData.map<DataRow>((student) {
            final fullName = student['name']?.toString() ??
                '${student['first_name'] ?? ''} ${student['last_name'] ?? ''}'.trim();
            final recordsList = (student['records'] is List) ? student['records'] as List : const [];
            final Map<String, String> byDate = {};
            for (final rec in recordsList) {
              if (rec is Map && rec['date'] != null && rec['status'] != null) {
                byDate[rec['date'].toString().substring(0, 10)] = rec['status'].toString();
              }
            }
            final pct = (student['percentage'] as num?)?.toDouble() ?? 0.0;

            return DataRow(
              cells: [
                DataCell(Text(fullName.isEmpty ? 'Student' : fullName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12))),
                DataCell(
                  Text(
                    '${pct.toStringAsFixed(0)}%',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                      color: pct < 75 ? AppTheme.lightDanger : AppTheme.lightSuccess,
                    ),
                  ),
                ),
                ...List.generate(daysCount, (i) {
                  final dateKey = '$monthPrefix-${(i + 1).toString().padLeft(2, '0')}';
                  final status = byDate[dateKey];
                  final label = status == 'present'
                      ? 'P'
                      : status == 'absent'
                          ? 'A'
                          : status == 'late'
                              ? 'L'
                              : status == 'half_day'
                                  ? 'H'
                                  : status == 'holiday'
                                      ? 'HO'
                                      : '·';
                  final color = status == null ? Colors.grey : getStatusColor(status, context);
                  return DataCell(
                    Center(
                      child: Text(
                        label,
                        style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 11),
                      ),
                    ),
                  );
                }),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildSummaryTab() {
    return Column(
      children: [
        _buildClassSelector(),
        _buildMonthYearPicker(),
        Expanded(
          child: _isLoadingData
              ? const BrandedLoader(message: 'Loading Summary...')
              : _summaryData.isEmpty
                  ? const AppEmptyState(
                      icon: Icons.bar_chart_rounded,
                      title: 'No summary data',
                      subtitle: 'Select another class or month.',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                      itemCount: _summaryData.length,
                      itemBuilder: (context, index) {
                        final s = _summaryData[index];
                        final perc = (s['percentage'] as num?)?.toDouble() ?? 0.0;
                        final fullName = s['name']?.toString() ??
                            '${s['first_name'] ?? ''} ${s['last_name'] ?? ''}'.trim();
                        final color = perc < 75 ? AppTheme.lightDanger : AppTheme.lightSuccess;

                        return AppSurfaceCard(
                          accentColor: color,
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(fullName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                                    const SizedBox(height: 4),
                                    Text(
                                      'P: ${s['present'] ?? 0}  •  A: ${s['absent'] ?? 0}  •  L: ${s['late'] ?? 0}  •  HD: ${s['half_day'] ?? 0}',
                                      style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(
                                width: 66,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      '${perc.toStringAsFixed(1)}%',
                                      style: TextStyle(fontWeight: FontWeight.w800, color: color, fontSize: 13),
                                    ),
                                    const SizedBox(height: 4),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(4),
                                      child: LinearProgressIndicator(
                                        value: (perc / 100).clamp(0.0, 1.0),
                                        minHeight: 5,
                                        backgroundColor: AppTheme.subtleSurface(context),
                                        color: color,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }

  Widget _buildThresholdTab() {
    return Column(
      children: [
        _buildClassSelector(),
        _buildMonthYearPicker(),
        Expanded(
          child: _isLoadingData
              ? const BrandedLoader(message: 'Checking Threshold...')
              : _thresholdData.isEmpty
                  ? const AppEmptyState(
                      icon: Icons.verified_rounded,
                      title: 'Everyone is above 75%',
                      subtitle: 'No students are below the attendance threshold for this period.',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                      itemCount: _thresholdData.length,
                      itemBuilder: (context, index) {
                        final t = _thresholdData[index];
                        final perc = (t['percentage'] as num?)?.toDouble() ?? 0.0;
                        final fullName = t['name']?.toString() ??
                            '${t['first_name'] ?? ''} ${t['last_name'] ?? ''}'.trim();

                        return AppSurfaceCard(
                          accentColor: AppTheme.lightDanger,
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppTheme.lightDanger.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(Icons.warning_amber_rounded, color: AppTheme.lightDanger, size: 22),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(fullName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                                    Text(
                                      'Roll: ${t['roll_number'] ?? 'N/A'}  •  Working days: ${t['total_days'] ?? 0}',
                                      style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
                                    ),
                                  ],
                                ),
                              ),
                              AppStatusPill(
                                label: '${perc.toStringAsFixed(1)}%',
                                color: AppTheme.lightDanger,
                              ),
                            ],
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }
}
