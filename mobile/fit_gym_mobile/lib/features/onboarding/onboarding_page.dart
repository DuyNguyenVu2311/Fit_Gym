import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/body_figure.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import '../../core/ui/muscle_groups.dart';
import '../member/plan_preview_page.dart';
import 'onboarding_models.dart';

typedef _Choice = (String value, String label, String? sub, IconData icon);

const _choices = <String, List<_Choice>>{
  'gender': [
    ('Nam', 'Nam', null, LucideIcons300.userRound),
    ('Nữ', 'Nữ', null, LucideIcons300.userRound),
    ('Khác', 'Khác', 'Không ước tính năng lượng', LucideIcons300.userRound),
  ],
  'level': [
    (
      'Mới bắt đầu',
      'Mới bắt đầu',
      'Dưới 6 tháng tập đều',
      LucideIcons300.sprout,
    ),
    ('Trung bình', 'Trung bình', '6 tháng đến 2 năm', LucideIcons300.dumbbell),
    ('Nâng cao', 'Nâng cao', 'Trên 2 năm', LucideIcons300.trophy),
  ],
  'place': [
    (
      'PhongGym',
      'Tại phòng gym',
      'Máy tập, tạ đơn, tạ đòn, cáp',
      LucideIcons300.dumbbell,
    ),
    ('TaiNha', 'Tại nhà', 'Ít hoặc không có dụng cụ', LucideIcons300.house),
  ],
  'goal': [
    ('Giảm mỡ', 'Giảm mỡ', null, LucideIcons300.flame),
    ('Tăng cơ', 'Tăng cơ', null, LucideIcons300.dumbbell),
    ('Tăng sức bền', 'Tăng sức bền', null, LucideIcons300.activity),
    ('Duy trì thể lực', 'Duy trì thể lực', null, LucideIcons300.heart),
  ],
};

const _questions = {
  'gender': ('Giới tính của bạn?', 'Dùng để ước tính năng lượng tiêu hao'),
  'birthYear': ('Bạn sinh năm nào?', 'Dùng để ước tính năng lượng tiêu hao'),
  'height': ('Bạn cao bao nhiêu?', 'Dùng để ước tính năng lượng tiêu hao'),
  'weight': ('Cân nặng hiện tại?', 'App lưu theo ngày để bạn xem thay đổi'),
  'level': ('Kinh nghiệm tập của bạn?', 'Người mới bắt đầu tập ít hiệp hơn'),
  'place': ('Bạn thường tập ở đâu?', 'Kế hoạch chỉ chọn bài phù hợp nơi tập'),
  'equipment': (
    'Bạn có dụng cụ nào?',
    'Chọn tất cả dụng cụ dùng được. Kế hoạch chỉ xếp bài phù hợp',
  ),
  'goal': (
    'Mục tiêu chính của bạn?',
    'Quyết định số hiệp, số lần và thời gian nghỉ',
  ),
  'focusGroups': (
    'Muốn cải thiện nhóm cơ nào?',
    'Chọn tối đa 3 nhóm. Kế hoạch ưu tiên các nhóm này',
  ),
  'schedule': (
    'Bạn tập được bao nhiêu?',
    'Số buổi mỗi tuần và thời lượng mỗi buổi',
  ),
  'conditions': (
    'Có điều gì cần lưu ý khi tập?',
    'Ví dụ chấn thương cũ, đau khớp. App không tự đổi bài, chỉ nhắc bạn hỏi nhân viên',
  ),
  'targetWeight': (
    'Cân nặng bạn muốn đạt?',
    'Chỉ để theo dõi, không đổi kế hoạch',
  ),
};

/// Questionnaire. firstRun: all steps, ends on the TDEE screen; otherwise
/// saves only [steps] and pops true.
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({
    super.key,
    required this.apiClient,
    this.initial,
    this.steps = allSteps,
    this.firstRun = false,
  });

  final ApiClient apiClient;
  final OnboardingProfile? initial;
  final List<String> steps;
  final bool firstRun;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  late final Map<String, dynamic> _a = {
    for (final e in (widget.initial?.answers ?? {}).entries)
      e.key: e.value is List
          ? List<String>.of(e.value as List<String>)
          : e.value,
  };
  final _conditions = TextEditingController();
  int _i = 0;
  bool _saving = false;
  OnboardingProfile? _ready;

  String get _step => widget.steps[_i];
  bool get _last => _i == widget.steps.length - 1;
  bool get _multi => widget.steps.length > 1;

  @override
  void initState() {
    super.initState();
    _conditions.text = _a['conditions'] as String? ?? '';
    _enter();
  }

  @override
  void dispose() {
    _conditions.dispose();
    super.dispose();
  }

  // (field, min, max, default, unit)
  (String, int, int, int, String)? get _number {
    final year = DateTime.now().year;
    return switch (_step) {
      'birthYear' => ('birthYear', year - 90, year - 14, year - 25, ''),
      'height' => ('heightCm', 120, 220, 165, 'cm'),
      'weight' => ('weightKg', 30, 200, 60, 'kg'),
      'targetWeight' => (
        'targetWeightKg',
        30,
        200,
        (_a['weightKg'] as num?)?.round() ?? 60,
        'kg',
      ),
      _ => null,
    };
  }

  void _enter() {
    // At the gym every equipment type is assumed until the member unticks it.
    if (_step == 'equipment' &&
        _a['equipment'] == null &&
        _a['place'] == 'PhongGym') {
      _a['equipment'] = equipmentLabels.keys.toList();
    }
  }

  bool get _answered => switch (_step) {
    'birthYear' ||
    'height' ||
    'weight' ||
    'targetWeight' ||
    'focusGroups' ||
    'conditions' => true,
    'schedule' => _a['daysPerWeek'] != null && _a['minutesPerSession'] != null,
    _ => _a[stepFields[_step]!.single] != null,
  };

  void _next() {
    if (!_answered) return;
    final number = _number;
    if (number != null) _a[number.$1] ??= number.$4;
    if (_step == 'conditions') _a['conditions'] = _conditions.text.trim();
    if (_step == 'focusGroups') _a['focusGroups'] ??= <String>[];
    _advance();
  }

  void _skip() {
    for (final f in stepFields[_step]!) {
      _a.remove(f);
    }
    _advance();
  }

  void _advance() {
    if (_last) {
      _save();
      return;
    }
    setState(() {
      _i++;
      _enter();
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final profile = await widget.apiClient.saveOnboarding({
        for (final s in widget.steps)
          for (final f in stepFields[s]!)
            if (_a.containsKey(f)) f: _a[f],
      });
      if (!mounted) return;
      if (widget.firstRun) {
        setState(() => _ready = profile);
      } else {
        Navigator.pop(context, true);
      }
    } on ApiException catch (e) {
      _snack(e.message);
    } catch (_) {
      _snack('Không lưu được câu trả lời, hãy thử lại');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _back() {
    if (_i > 0) {
      setState(() => _i--);
    } else {
      Navigator.pop(context, false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !widget.firstRun || _ready != null,
    child: Scaffold(
      body: SafeArea(child: _ready != null ? _readyView(_ready!) : _question()),
    ),
  );

  Widget _question() {
    final (title, sub) = _questions[_step]!;
    final canBack = _i > 0 || !widget.firstRun;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 12, 0),
          child: Row(
            children: [
              SizedBox(
                width: 48,
                child: canBack
                    ? IconButton(
                        tooltip: 'Quay lại',
                        onPressed: _back,
                        icon: const Icon(LucideIcons300.chevronLeft),
                      )
                    : null,
              ),
              Expanded(
                child: Text(
                  _multi
                      ? 'Bước ${_i + 1}/${widget.steps.length}'
                      : stepTitles[_step]!,
                  textAlign: TextAlign.center,
                  style: FitText.caption13,
                ),
              ),
              SizedBox(
                width: 72,
                child: _multi && optionalSteps.contains(_step)
                    ? TextButton(
                        onPressed: _skip,
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                        ),
                        child: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('Bỏ qua'),
                        ),
                      )
                    : null,
              ),
            ],
          ),
        ),
        if (_multi)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Row(
              children: [
                for (var k = 0; k < widget.steps.length; k++)
                  Expanded(
                    child: Container(
                      height: 4,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: k <= _i ? FitColors.t1 : FitColors.plateOff,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
            children: [
              Text(title, style: FitText.title28.copyWith(fontSize: 26)),
              const SizedBox(height: 8),
              Text(sub, style: FitText.body14),
              const SizedBox(height: 24),
              _input(),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: FitButton(
            label: _last ? (widget.firstRun ? 'Hoàn tất' : 'Lưu') : 'Tiếp',
            kind: FitButtonKind.dark,
            busy: _saving,
            onPressed: _answered ? _next : null,
          ),
        ),
      ],
    );
  }

  Widget _input() {
    final number = _number;
    if (number != null) return _numberInput(number);
    return switch (_step) {
      'equipment' => _equipment(),
      'focusGroups' => _focus(),
      'schedule' => _schedule(),
      'conditions' => TextField(
        controller: _conditions,
        maxLines: 4,
        maxLength: 500,
        decoration: const InputDecoration(hintText: 'Ví dụ: đau gối trái'),
      ),
      _ => Column(
        children: [
          for (final c in _choices[_step]!)
            _option(c, _a[stepFields[_step]!.single] == c.$1),
        ],
      ),
    };
  }

  Widget _option(_Choice c, bool selected) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Material(
      color: FitColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected ? FitColors.t1 : FitColors.line,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => setState(() => _a[stepFields[_step]!.single] = c.$1),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: selected ? FitColors.t1 : FitColors.raised,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  c.$4,
                  size: 20,
                  color: selected ? Colors.white : FitColors.t2,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c.$2, style: FitText.body15),
                    if (c.$3 != null) Text(c.$3!, style: FitText.caption13),
                  ],
                ),
              ),
              if (selected) const Icon(LucideIcons300.check, size: 20),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _pick(String label, bool selected, VoidCallback? onTap, {Key? key}) =>
      Material(
        key: key,
        color: selected ? FitColors.t1 : FitColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: selected ? FitColors.t1 : FitColors.line),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                style: FitText.body14.copyWith(
                  color: selected
                      ? Colors.white
                      : onTap == null
                      ? FitColors.t3
                      : FitColors.t1,
                ),
              ),
            ),
          ),
        ),
      );

  Widget _numberInput((String, int, int, int, String) n) {
    final (field, min, max, fallback, unit) = n;
    final value = ((_a[field] as num?)?.round() ?? fallback).clamp(min, max);
    void set(int v) => setState(() => _a[field] = v.clamp(min, max));
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              tooltip: 'Giảm',
              onPressed: () => set(value - 1),
              icon: const Icon(LucideIcons300.minus),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '$value',
                  key: ValueKey('value-$_step'),
                  style: FitText.number(80),
                ),
              ),
            ),
            if (unit.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 4, top: 24),
                child: Text(unit, style: FitText.body15),
              ),
            const SizedBox(width: 12),
            IconButton(
              tooltip: 'Tăng',
              onPressed: () => set(value + 1),
              icon: const Icon(LucideIcons300.plus),
            ),
          ],
        ),
        Slider(
          value: value.toDouble(),
          min: min.toDouble(),
          max: max.toDouble(),
          divisions: max - min,
          onChanged: (v) => set(v.round()),
        ),
      ],
    );
  }

  Widget _equipment() {
    final chosen = _a['equipment'] as List<String>?;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final e in equipmentLabels.entries)
              _pick(
                e.value,
                chosen?.contains(e.key) ?? false,
                () => setState(() {
                  final list = List<String>.of(chosen ?? const []);
                  list.contains(e.key) ? list.remove(e.key) : list.add(e.key);
                  // Keep the fixed code order so saved answers are stable.
                  _a['equipment'] = [
                    for (final k in equipmentLabels.keys)
                      if (list.contains(k)) k,
                  ];
                }),
              ),
          ],
        ),
        const SizedBox(height: 16),
        _pick(
          'Không có dụng cụ',
          chosen != null && chosen.isEmpty,
          () => setState(() => _a['equipment'] = <String>[]),
        ),
        const SizedBox(height: 12),
        Text(
          'Chọn "Không có dụng cụ" sẽ bỏ các lựa chọn khác',
          style: FitText.caption13,
        ),
      ],
    );
  }

  Widget _focus() {
    final chosen = (_a['focusGroups'] as List<String>?) ?? const <String>[];
    final fills = highlight({
      for (final g in chosen) ...muscleGroupsFor(g),
    }, FitColors.plateRed);
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            BodyFigure(fills: fills, side: BodySide.front, height: 170),
            BodyFigure(fills: fills, side: BodySide.back, height: 170),
          ],
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final g in MuscleGroup.values)
              _pick(
                g.label,
                chosen.contains(g.label),
                !chosen.contains(g.label) && chosen.length >= 3
                    ? null
                    : () => setState(() {
                        final list = List<String>.of(chosen);
                        list.contains(g.label)
                            ? list.remove(g.label)
                            : list.add(g.label);
                        _a['focusGroups'] = list;
                      }),
              ),
          ],
        ),
      ],
    );
  }

  Widget _schedule() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Số buổi mỗi tuần', style: FitText.section15),
      const SizedBox(height: 10),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (var d = 1; d <= 7; d++)
            _pick(
              '$d',
              _a['daysPerWeek'] == d,
              () => setState(() => _a['daysPerWeek'] = d),
              key: ValueKey('days-$d'),
            ),
        ],
      ),
      const SizedBox(height: 24),
      Text('Thời lượng mỗi buổi', style: FitText.section15),
      const SizedBox(height: 10),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final m in const [30, 45, 60, 90])
            _pick(
              '$m phút',
              _a['minutesPerSession'] == m,
              () => setState(() => _a['minutesPerSession'] = m),
              key: ValueKey('minutes-$m'),
            ),
        ],
      ),
    ],
  );

  Widget _readyView(OnboardingProfile p) => ListView(
    padding: const EdgeInsets.fromLTRB(20, 40, 20, 32),
    children: [
      Text('Hồ sơ đã sẵn sàng', style: FitText.title28),
      const SizedBox(height: 8),
      Text(
        'Bạn sửa được từng câu trong tab Tôi → Hồ sơ tập luyện',
        style: FitText.body14,
      ),
      if (p.tdee != null) ...[
        const SizedBox(height: 20),
        FitCard(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(LucideIcons300.flame, color: FitColors.accent),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${fitNumber(p.tdee!)} kcal/ngày',
                      style: FitText.number(30),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Năng lượng tiêu hao ước tính (công thức Mifflin-St Jeor nhân hệ số vận động theo số buổi tập). '
                      'Chỉ để tham khảo, không phải tư vấn dinh dưỡng.',
                      style: FitText.caption13,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
      const SizedBox(height: 28),
      FitButton(
        label: 'Xem kế hoạch đề xuất',
        onPressed: () async {
          final nav = Navigator.of(context);
          await nav.push(
            MaterialPageRoute<bool>(
              builder: (_) => PlanPreviewPage(apiClient: widget.apiClient),
            ),
          );
          nav.pop(true);
        },
      ),
      const SizedBox(height: 8),
      FitButton(
        label: 'Để sau',
        kind: FitButtonKind.ghost,
        onPressed: () => Navigator.pop(context, true),
      ),
    ],
  );
}
