import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../providers/auth_provider.dart';
import '../utils/constants.dart';
import '../widgets/branded_loader.dart';
import '../widgets/app_ui.dart';
import '../utils/helpers.dart';

class MarksEntryPage extends StatefulWidget {
  const MarksEntryPage({super.key});

  @override
  State<MarksEntryPage> createState() => _MarksEntryPageState();
}

class _MarksEntryPageState extends State<MarksEntryPage> {
  bool _isLoading = true;
  List<dynamic> _exams = [];
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchExams();
  }

  Future<void> _fetchExams() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;
      final response = await http.get(
        Uri.parse('${ApiConstants.baseUrl}/teacher/marks/exams'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (mounted) {
          final rawExams = data['data']['exams'] as List? ?? [];
          final Map<String, Map<String, dynamic>> grouped = {};
          
          for (var slot in rawExams) {
            final examName = slot['name'] ?? 'Exam';
            final examId = slot['id'];
            final key = '${examId}_$examName';
            
            if (!grouped.containsKey(key)) {
              grouped[key] = {
                'exam_id': examId,
                'exam_name': examName,
                'term_name': slot['term_name'],
                'subjects': [],
              };
            }
            grouped[key]!['subjects'].add(slot);
          }

          setState(() {
            _exams = grouped.values.toList();
            _isLoading = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _errorMessage = 'Failed to load exams';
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
      appBar: AppBar(title: const Text('Marks Entry')),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _fetchExams,
          child: _isLoading
              ? const BrandedLoader(message: 'Loading Exams...')
              : _errorMessage != null
                  ? AppErrorState(message: _errorMessage!, onRetry: _fetchExams)
                  : _buildExamList(),
        ),
      ),
    );
  }

  Widget _buildExamList() {
    if (_exams.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 80),
          AppEmptyState(
            icon: Icons.assignment_outlined,
            title: 'No active exams found',
            subtitle: 'Assigned exams ready for marks entry will appear here.',
          ),
        ],
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _exams.length,
      itemBuilder: (context, index) {
        final exam = _exams[index];
        final subjects = exam['subjects'] as List;
        final colorScheme = Theme.of(context).colorScheme;

        return AppSurfaceCard(
          padding: EdgeInsets.zero,
          accentColor: colorScheme.primary,
          child: Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: const EdgeInsets.fromLTRB(16, 6, 14, 6),
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colorScheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.assignment_rounded, color: colorScheme.primary, size: 20),
              ),
              title: Text(exam['exam_name'], style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              subtitle: Text(
                'Term: ${exam['term_name'] ?? 'N/A'} · ${subjects.length} subject${subjects.length == 1 ? '' : 's'}',
                style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant),
              ),
              children: subjects.map<Widget>((subject) {
                final statusColor = getStatusColor(subject['entry_status'], context);
                return Column(
                  children: [
                    const Divider(height: 1),
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                      title: Text('${subject['subject_name']}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                      subtitle: Text('${subject['class_name']} ${subject['section_name']}', style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant)),
                      trailing: AppStatusPill(
                        label: subject['entry_status']?.toString().toUpperCase() ?? 'PENDING',
                        color: statusColor,
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => EnterMarksDetailPage(
                              examId: exam['exam_id'],
                              subjectId: subject['subject_id'],
                              classId: subject['class_id'],
                              sectionId: subject['section_id'],
                              subjectName: subject['subject_name'],
                              className: '${subject['class_name']} ${subject['section_name']}',
                              entryStatus: subject['entry_status'],
                            ),
                          ),
                        ).then((_) => _fetchExams());
                      },
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        );
      },
    );
  }
}

class EnterMarksDetailPage extends StatefulWidget {
  final int examId;
  final int subjectId;
  final int classId;
  final int sectionId;
  final String subjectName;
  final String className;
  final String? entryStatus;

  const EnterMarksDetailPage({
    super.key,
    required this.examId,
    required this.subjectId,
    required this.classId,
    required this.sectionId,
    required this.subjectName,
    required this.className,
    this.entryStatus,
  });

  @override
  State<EnterMarksDetailPage> createState() => _EnterMarksDetailPageState();
}

class _EnterMarksDetailPageState extends State<EnterMarksDetailPage> {
  bool _isLoading = true;
  bool _isSaving = false;
  List<dynamic> _students = [];
  double _maxMarks = 100;
  final Map<int, TextEditingController> _controllers = {};
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchStudents();
  }

  @override
  void dispose() {
    for (var c in _controllers.values) {
      c.dispose();
    }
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
      final response = await http.get(
        Uri.parse('${ApiConstants.baseUrl}/teacher/marks/entry?exam_id=${widget.examId}&subject_id=${widget.subjectId}&class_id=${widget.classId}&section_id=${widget.sectionId}'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (mounted) {
          setState(() {
            _students = data['data']['students'] ?? [];
            _maxMarks = double.tryParse(data['data']['max_marks']?.toString() ?? '100') ?? 100;
            for (var student in _students) {
              _controllers[student['enrollment_id']] = TextEditingController(text: student['marks']?.toString() ?? '');
            }
            _isLoading = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _errorMessage = 'Failed to load students';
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

  Future<void> _saveMarks(bool isFinalSubmit) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final token = authProvider.token;
    // Validate marks
    for (var student in _students) {
      final id = student['enrollment_id'];
      final text = _controllers[id]!.text.trim();
      if (text.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(
            'Please enter marks for ${student['first_name']}. '
            'Enter 0 if absent.'
          )),
        );
        return;
      }
      final val = double.tryParse(text);
      if (val == null || val < 0 || val > _maxMarks) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(
            'Invalid marks for ${student['first_name']}. '
            'Must be between 0 and $_maxMarks.'
          )),
        );
        return;
      }
    }

    if (isFinalSubmit) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Confirm Submission'),
          content: const Text('This will lock marks entry for this subject. Continue?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Submit')),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    setState(() => _isSaving = true);

    try {
      
      final entries = _students.map((s) {
        final marksStr = _controllers[s['enrollment_id']]!.text.trim();
        return {
          'exam_id': widget.examId,
          'subject_id': widget.subjectId,
          'class_id': widget.classId,
          'section_id': widget.sectionId,
          'enrollment_id': s['enrollment_id'],
          'marks_obtained': marksStr.isEmpty ? null : double.tryParse(marksStr),
        };
      }).toList();

      // Step 1: Always bulk-save marks first
      final saveRes = await http.post(
        Uri.parse('${ApiConstants.baseUrl}/teacher/marks/bulk-save'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'entries': entries,
        }),
      );

      if (saveRes.statusCode != 200) {
        final data = jsonDecode(saveRes.body);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(data['message'] ?? 'Failed to save marks')));
          setState(() => _isSaving = false);
        }
        return;
      }

      if (!isFinalSubmit) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Marks saved as draft'), backgroundColor: Colors.green),
          );
          setState(() => _isSaving = false);
        }
        return;
      }

      // Step 2: If final submit, call submit endpoint
      final submitRes = await http.post(
        Uri.parse('${ApiConstants.baseUrl}/teacher/marks/submit'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'exam_id': widget.examId,
          'subject_id': widget.subjectId,
          'class_id': widget.classId,
          'section_id': widget.sectionId,
        }),
      );

      if (submitRes.statusCode == 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Marks submitted successfully'), backgroundColor: Colors.green),
        );
        Navigator.pop(context);
      }
 else {
        final data = jsonDecode(submitRes.body);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(data['message'] ?? 'Failed to submit marks')));
          setState(() => _isSaving = false);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
        setState(() => _isSaving = false);
      }
    }
  }

  Widget _buildErrorWidget() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: 16),
            Text(_errorMessage!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _fetchStudents,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isSubmitted = widget.entryStatus == 'submitted';
    return Scaffold(
      appBar: AppBar(title: Text('${widget.subjectName} ($_maxMarks)')),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _errorMessage != null
                ? _buildErrorWidget()
                : Column(
                children: [
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: _students.length,
                      separatorBuilder: (context, index) => const Divider(),
                      itemBuilder: (context, index) {
                        final student = _students[index];
                        final id = student['enrollment_id'];
                        return ListTile(
                          leading: CircleAvatar(child: Text(getInitials('${student['first_name']} ${student['last_name']}'))),
                          title: Text('${student['first_name']} ${student['last_name']}'),
                          subtitle: Text('Roll: ${student['roll_number'] ?? 'N/A'}'),
                          trailing: SizedBox(
                            width: 80,
                            child: TextField(
                              controller: _controllers[id],
                              keyboardType: TextInputType.number,
                              textAlign: TextAlign.center,
                              enabled: !isSubmitted,
                              decoration: const InputDecoration(isDense: true, border: OutlineInputBorder()),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  if (!isSubmitted)
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          ElevatedButton(
                            onPressed: _isSaving ? null : () => _saveMarks(false),
                            child: _isSaving ? const CircularProgressIndicator(color: Colors.white) : const Text('Save All Marks (Draft)'),
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton(
                            onPressed: _isSaving ? null : () => _saveMarks(true),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: Theme.of(context).colorScheme.primary),
                              minimumSize: const Size(double.infinity, 50),
                            ),
                            child: const Text('Submit for Review'),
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
