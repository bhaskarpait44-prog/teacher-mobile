import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../providers/auth_provider.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';
import '../utils/theme.dart';
import '../widgets/app_ui.dart';
import '../widgets/branded_loader.dart';

class LeavePage extends StatefulWidget {
  const LeavePage({super.key});

  @override
  State<LeavePage> createState() => _LeavePageState();
}

class _LeavePageState extends State<LeavePage> {
  bool _isLoading = true;
  List<dynamic> _applications = [];
  List<dynamic> _balances = [];
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchLeaveData();
  }

  Future<void> _fetchLeaveData() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;
      
      final balanceRes = await http.get(
        Uri.parse('${ApiConstants.baseUrl}/teacher/leave/balance'),
        headers: {'Authorization': 'Bearer $token'},
      );
      
      final appsRes = await http.get(
        Uri.parse('${ApiConstants.baseUrl}/teacher/leave/applications'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (balanceRes.statusCode == 200 && appsRes.statusCode == 200) {
        if (mounted) {
          setState(() {
            _balances = jsonDecode(balanceRes.body)['data']['balances'] ?? [];
            _applications = jsonDecode(appsRes.body)['data']['applications'] ?? [];
            _isLoading = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _errorMessage = 'Failed to load leave data';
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

  Future<void> _cancelApplication(int id) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final token = authProvider.token;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Leave Application'),
        content: const Text('Are you sure you want to cancel this leave application?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('No')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Yes, Cancel')),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        final response = await http.patch(
          Uri.parse('${ApiConstants.baseUrl}/teacher/leave/$id/cancel'),
          headers: {'Authorization': 'Bearer $token'},
        );

        if (response.statusCode == 200) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Application cancelled'), backgroundColor: Colors.green));
          _fetchLeaveData();
        }
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Leave Management')),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _fetchLeaveData,
          child: _isLoading
              ? const BrandedLoader(message: 'Loading Leaves...')
              : _errorMessage != null
                  ? AppErrorState(message: _errorMessage!, onRetry: _fetchLeaveData)
                  : SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildBalanceSection(),
                          const SizedBox(height: 24),
                          const AppSectionHeader(
                            title: 'My Applications',
                            icon: Icons.history_rounded,
                          ),
                          const SizedBox(height: 12),
                          _buildLeaveList(),
                        ],
                      ),
                    ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const ApplyLeavePage()),
          ).then((_) => _fetchLeaveData());
        },
        label: const Text('Apply Leave', style: TextStyle(fontWeight: FontWeight.w700)),
        icon: const Icon(Icons.add_rounded),
      ),
    );
  }

  Widget _buildBalanceSection() {
    if (_balances.isEmpty) return const SizedBox.shrink();

    const Map<String, Color> leaveColors = {
      'casual': Color(0xFF0F766E),
      'sick': Color(0xFF0284C7),
      'emergency': Color(0xFFDC2626),
      'earned': Color(0xFF059669),
      'without_pay': Color(0xFF64748B),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppSectionHeader(title: 'Leave Quotas', icon: Icons.account_balance_wallet_rounded),
        const SizedBox(height: 12),
        SizedBox(
          height: 132,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _balances.length,
            separatorBuilder: (context, index) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final b = _balances[index];
              final leaveKey = b['leave_type']?.toString().toLowerCase() ?? 'casual';
              final allowed = num.tryParse(b['total_allowed']?.toString() ?? '0') ?? 0;
              final taken = num.tryParse(b['used']?.toString() ?? '0') ?? 0;
              final remaining = num.tryParse(b['remaining']?.toString() ?? '0') ?? 0;
              final accent = leaveColors[leaveKey] ?? Theme.of(context).colorScheme.primary;
              final double usagePct = allowed > 0 ? (taken / allowed).clamp(0.0, 1.0) : 0.0;

              return AppSurfaceCard(
                margin: EdgeInsets.zero,
                padding: const EdgeInsets.all(14),
                borderRadius: 18,
                accentColor: remaining <= 0 ? AppTheme.lightDanger : accent,
                child: SizedBox(
                  width: 126,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      AppStatusPill(
                        label: leaveKey.replaceAll('_', ' ').toUpperCase(),
                        color: accent,
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '$remaining',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              color: remaining <= 0 ? AppTheme.lightDanger : accent,
                              height: 1,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'left',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: usagePct,
                              minHeight: 5,
                              backgroundColor: AppTheme.subtleSurface(context),
                              color: accent,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '$taken / $allowed used',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildLeaveList() {
    if (_applications.isEmpty) {
      return const AppSurfaceCard(
        child: AppEmptyState(
          icon: Icons.beach_access_outlined,
          title: 'No leave applications yet',
          subtitle: 'Tap Apply Leave below whenever you need time off.',
        ),
      );
    }

    return Column(
      children: _applications.map((leave) => _buildLeaveCard(leave)).toList(),
    );
  }

  Widget _buildLeaveCard(Map<String, dynamic> leave) {
    final status = leave['status']?.toString().toLowerCase();
    final colorScheme = Theme.of(context).colorScheme;
    final statusColor = getStatusColor(status, context);
    final note = leave['review_note'] ?? leave['remarks'];
    final leaveLabel = leave['leave_type'].toString().replaceAll('_', ' ').toUpperCase();

    return AppSurfaceCard(
      accentColor: statusColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('$leaveLabel LEAVE', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              AppStatusPill(label: status?.toUpperCase() ?? 'N/A', color: statusColor),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: AppTheme.subtleSurface(context),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(Icons.date_range_rounded, size: 15, color: colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  '${formatDate(leave['from_date'])}  →  ${formatDate(leave['to_date'])}',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                ),
                const Spacer(),
                if (leave['days_count'] != null)
                  Text(
                    '${leave['days_count']}d',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: colorScheme.primary),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            leave['reason']?.toString() ?? 'No reason provided',
            style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 13, height: 1.4),
          ),
          if (note != null && note.toString().trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Admin note: $note',
                style: TextStyle(color: statusColor, fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
          ],
          if (status == 'pending') ...[
            const Divider(height: 20),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _cancelApplication(leave['id']),
                icon: Icon(Icons.close_rounded, size: 16, color: colorScheme.error),
                label: Text('Cancel Application', style: TextStyle(color: colorScheme.error, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class ApplyLeavePage extends StatefulWidget {
  const ApplyLeavePage({super.key});

  @override
  State<ApplyLeavePage> createState() => _ApplyLeavePageState();
}

class _ApplyLeavePageState extends State<ApplyLeavePage> {
  final _formKey = GlobalKey<FormState>();
  String _leaveType = 'casual';
  DateTime _startDate = DateTime.now().add(const Duration(days: 1));
  DateTime _endDate = DateTime.now().add(const Duration(days: 1));
  final _reasonController = TextEditingController();
  bool _isSaving = false;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  int get _daysCount {
    return _endDate.difference(_startDate).inDays + 1;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;
      final response = await http.post(
        Uri.parse('${ApiConstants.baseUrl}/teacher/leave/apply'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'leave_type': _leaveType,
          'from_date': _startDate.toIso8601String().split('T')[0],
          'to_date': _endDate.toIso8601String().split('T')[0],
          'reason': _reasonController.text.trim(),
        }),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Application submitted successfully'), backgroundColor: Colors.green),
          );
          Navigator.pop(context);
        }
      } else {
        final data = jsonDecode(response.body);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(data['message'] ?? 'Failed to apply')));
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Apply for Leave')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _leaveType,
                  decoration: const InputDecoration(labelText: 'Leave Type'),
                  items: const [
                    DropdownMenuItem(value: 'casual', child: Text('Casual Leave')),
                    DropdownMenuItem(value: 'sick', child: Text('Sick Leave')),
                    DropdownMenuItem(value: 'earned', child: Text('Earned Leave')),
                    DropdownMenuItem(value: 'emergency', child: Text('Emergency Leave')),
                    DropdownMenuItem(value: 'without_pay', child: Text('Leave Without Pay')),
                  ],
                  onChanged: (val) => setState(() => _leaveType = val!),
                ),
                const SizedBox(height: 24),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Start Date', style: TextStyle(fontSize: 12)),
                  subtitle: Text(formatDate(_startDate.toIso8601String()), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  trailing: const Icon(Icons.calendar_today_rounded),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _startDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (picked != null) {
                      setState(() {
                        _startDate = picked;
                        if (_endDate.isBefore(_startDate)) _endDate = _startDate;
                      });
                    }
                  },
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('End Date', style: TextStyle(fontSize: 12)),
                  subtitle: Text(formatDate(_endDate.toIso8601String()), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  trailing: const Icon(Icons.calendar_today_rounded),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _endDate,
                      firstDate: _startDate,
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (picked != null) setState(() => _endDate = picked);
                  },
                ),
                const Divider(),
                const SizedBox(height: 8),
                Center(
                  child: Text(
                    'Total Days: $_daysCount',
                    style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary),
                  ),
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _reasonController,
                  decoration: const InputDecoration(labelText: 'Reason', alignLabelWithHint: true),
                  maxLines: 3,
                  validator: (val) {
                    if (val == null || val.isEmpty) return 'Please enter a reason';
                    if (val.length < 10) return 'Reason must be at least 10 characters';
                    return null;
                  },
                ),
                const SizedBox(height: 40),
                ElevatedButton(
                  onPressed: _isSaving ? null : _submit,
                  child: _isSaving ? const CircularProgressIndicator(color: Colors.white) : const Text('Submit Application'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
