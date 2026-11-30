import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import 'training_models.dart';

class TrainingGoalsPage extends StatefulWidget {
  const TrainingGoalsPage({super.key, required this.apiClient});
  final ApiClient apiClient;

  @override
  State<TrainingGoalsPage> createState() => _TrainingGoalsPageState();
}

class _TrainingGoalsPageState extends State<TrainingGoalsPage> {
  static const _goals = [
    'Giảm mỡ',
    'Tăng cơ',
    'Tăng sức bền',
    'Duy trì thể lực',
  ];
  static const _levels = ['Mới bắt đầu', 'Trung bình', 'Nâng cao'];
  static const _minutes = [30, 45, 60, 90];
  final _conditions = TextEditingController();
  String _goal = _goals.first;
  String _level = _levels.first;
  int _days = 3;
  int _duration = 60;
  bool _loading = true;
  bool _loadFailed = false;
  bool _saving = false;
  String? _error;
  String? _notice;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _conditions.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _loadFailed = false;
    });
    try {
      final profile = await widget.apiClient.loadTrainingProfile();
      if (!mounted) return;
      if (profile != null) {
        _goal = profile.goal;
        _level = profile.level;
        _days = profile.daysPerWeek;
        _duration = profile.minutesPerSession;
        _conditions.text = profile.conditions ?? '';
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message;
          _loadFailed = true;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Không thể tải mục tiêu tập luyện.';
          _loadFailed = true;
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
      _notice = null;
    });
    try {
      await widget.apiClient.saveTrainingProfile(
        TrainingProfileInput(
          goal: _goal,
          level: _level,
          daysPerWeek: _days,
          minutesPerSession: _duration,
          conditions: _conditions.text.trim(),
        ),
      );
      if (mounted) setState(() => _notice = 'Đã lưu mục tiêu tập luyện');
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không thể lưu mục tiêu. Vui lòng thử lại.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _loadFailed
        ? FitEmptyState(
            icon: Icons.cloud_off_outlined,
            message: _error!,
            onAction: _load,
          )
        : ListView(
            padding: const EdgeInsets.fromLTRB(20, 70, 20, 26),
            children: [
              const FitBackButton(),
              const SizedBox(height: 6),
              Text('Mục tiêu tập luyện', style: FitText.title28),
              const SizedBox(height: 20),
              _choiceSection(
                'Mục tiêu',
                [..._goals, if (!_goals.contains(_goal)) _goal],
                _goal,
                (value) => setState(() => _goal = value),
              ),
              const SizedBox(height: 18),
              _choiceSection(
                'Trình độ',
                [..._levels, if (!_levels.contains(_level)) _level],
                _level,
                (value) => setState(() => _level = value),
              ),
              const SizedBox(height: 18),
              _choiceSection(
                'Số ngày tập mỗi tuần',
                [for (var day = 1; day <= 7; day++) '$day'],
                '$_days',
                (value) => setState(() => _days = int.parse(value)),
              ),
              const SizedBox(height: 18),
              _choiceSection(
                'Thời lượng mỗi buổi',
                [
                  ..._minutes.map((value) => '$value phút'),
                  if (!_minutes.contains(_duration)) '$_duration phút',
                ],
                '$_duration phút',
                (value) => setState(
                  () => _duration = int.parse(value.split(' ').first),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Điều kiện tập luyện',
                style: TextStyle(fontSize: 13, color: FitColors.t2),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _conditions,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Ví dụ: đau vai trái, tránh bài tạ nặng',
                ),
              ),
              if (_error != null)
                Text(
                  _error!,
                  style: const TextStyle(color: FitColors.negative),
                ),
              if (_notice != null)
                Text(
                  _notice!,
                  style: const TextStyle(color: FitColors.positive),
                ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Đang lưu...' : 'Lưu mục tiêu'),
              ),
              const SizedBox(height: 12),
              const Text(
                'Lưu xong, vào Lịch tập để đề xuất kế hoạch',
                textAlign: TextAlign.center,
                style: TextStyle(color: FitColors.t3, fontSize: 13),
              ),
            ],
          ),
  );

  Widget _choiceSection(
    String title,
    List<String> choices,
    String selected,
    ValueChanged<String> onChanged,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: const TextStyle(fontSize: 13, color: FitColors.t2)),
      const SizedBox(height: 10),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: choices
            .map(
              (choice) => InkWell(
                onTap: () => onChanged(choice),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  constraints: BoxConstraints(
                    minHeight: title == 'Số ngày tập mỗi tuần' ? 44 : 40,
                  ),
                  padding: EdgeInsets.symmetric(
                    horizontal: title == 'Số ngày tập mỗi tuần' ? 16 : 15,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: choice == selected
                        ? FitColors.raised
                        : FitColors.card,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: choice == selected
                          ? FitColors.accent
                          : FitColors.line,
                    ),
                  ),
                  child: Text(
                    choice,
                    style: TextStyle(
                      fontSize: 15,
                      color: choice == selected ? FitColors.t1 : FitColors.t2,
                    ),
                  ),
                ),
              ),
            )
            .toList(),
      ),
    ],
  );
}
