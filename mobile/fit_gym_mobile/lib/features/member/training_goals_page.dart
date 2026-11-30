import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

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
        setState(() => _error = 'Không lưu được mục tiêu, hãy thử lại');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          const FitBackHeader('Mục tiêu tập luyện'),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _loadFailed
                ? FitEmptyState(
                    icon: LucideIcons300.cloudOff,
                    message: _error!,
                    onAction: _load,
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                    children: [
                      Text(
                        'Kế hoạch tập được đề xuất theo các lựa chọn này',
                        style: FitText.body14,
                      ),
                      const SizedBox(height: 20),
                      _choiceSection(
                        'Mục tiêu',
                        [..._goals, if (!_goals.contains(_goal)) _goal],
                        _goal,
                        (value) => setState(() => _goal = value),
                      ),
                      _choiceSection(
                        'Trình độ',
                        [..._levels, if (!_levels.contains(_level)) _level],
                        _level,
                        (value) => setState(() => _level = value),
                      ),
                      _choiceSection(
                        'Số ngày tập mỗi tuần',
                        [for (var day = 1; day <= 7; day++) '$day'],
                        '$_days',
                        (value) => setState(() => _days = int.parse(value)),
                        equal: true,
                      ),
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
                      Text('Điều kiện tập luyện', style: FitText.caption13),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _conditions,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          hintText: 'Ví dụ: đau vai trái, tránh bài tạ nặng',
                        ),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          style: FitText.body14.copyWith(
                            color: FitColors.negative,
                          ),
                        ),
                      ],
                      if (_notice != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _notice!,
                          style: FitText.body14.copyWith(
                            color: FitColors.positive,
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      FitButton(
                        label: 'Lưu mục tiêu',
                        busy: _saving,
                        onPressed: _save,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Lưu xong, vào Lịch tập để đề xuất kế hoạch',
                        textAlign: TextAlign.center,
                        style: FitText.label12,
                      ),
                    ],
                  ),
          ),
        ],
      ),
    ),
  );

  Widget _choiceSection(
    String title,
    List<String> choices,
    String selected,
    ValueChanged<String> onChanged, {
    bool equal = false,
  }) {
    Widget chip(String choice) {
      final on = choice == selected;
      return InkWell(
        onTap: () => onChanged(choice),
        borderRadius: BorderRadius.circular(FitRadius.control),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          alignment: Alignment.center,
          padding: EdgeInsets.symmetric(horizontal: equal ? 0 : 14),
          decoration: BoxDecoration(
            color: on ? FitColors.t1 : FitColors.card,
            borderRadius: BorderRadius.circular(FitRadius.control),
            border: Border.all(color: on ? FitColors.t1 : FitColors.line),
          ),
          child: Text(
            choice,
            style: (equal ? FitText.number(20) : FitText.body15).copyWith(
              color: on ? Colors.white : FitColors.t1,
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: FitText.caption13),
          const SizedBox(height: 8),
          if (equal)
            Row(
              children: [
                for (final (i, c) in choices.indexed) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(child: chip(c)),
                ],
              ],
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final c in choices) chip(c)],
            ),
        ],
      ),
    );
  }
}
