import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/fit_effects.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import 'nutrition_models.dart';

class NutritionPage extends StatefulWidget {
  const NutritionPage({super.key, required this.apiClient});

  final ApiClient apiClient;

  @override
  State<NutritionPage> createState() => _NutritionPageState();
}

class _GoalOption {
  const _GoalOption({
    required this.code,
    required this.value,
    required this.description,
  });

  final String code;
  final String value;
  final String description;
}

class _ActivityOption {
  const _ActivityOption({
    required this.factor,
    required this.label,
    required this.detail,
  });

  final double factor;
  final String label;
  final String detail;
}

class _NutritionPageState extends State<NutritionPage> {
  static const _goalOptions = <_GoalOption>[
    _GoalOption(
      code: 'giam-can',
      value: 'Giảm cân',
      description: 'Giảm mỡ theo mức 0,5–1% cân nặng mỗi tuần',
    ),
    _GoalOption(
      code: 'tang-can',
      value: 'Tăng cân',
      description: 'Dư năng lượng 10–20% để tăng khối lượng',
    ),
    _GoalOption(
      code: 'duy-tri',
      value: 'Duy trì',
      description: 'Giữ cân nặng ổn định theo nhu cầu năng lượng ngày',
    ),
    _GoalOption(
      code: 'tang-co-giam-mo',
      value: 'Tăng cơ giảm mỡ',
      description: 'Ưu tiên lượng đạm cao và kiểm soát năng lượng',
    ),
  ];

  static const _activityOptions = <_ActivityOption>[
    _ActivityOption(
      factor: 1.2,
      label: 'Ít vận động',
      detail: 'Ngồi nhiều, ít tập luyện',
    ),
    _ActivityOption(
      factor: 1.375,
      label: 'Vận động nhẹ',
      detail: 'Tập 1–3 buổi mỗi tuần',
    ),
    _ActivityOption(
      factor: 1.55,
      label: 'Vận động vừa',
      detail: 'Tập 3–5 buổi mỗi tuần',
    ),
    _ActivityOption(
      factor: 1.725,
      label: 'Vận động nhiều',
      detail: 'Tập 6–7 buổi mỗi tuần',
    ),
    _ActivityOption(
      factor: 1.9,
      label: 'Vận động nặng',
      detail: 'Tập cường độ cao hoặc lao động thể lực',
    ),
  ];

  final TextEditingController _budgetController = TextEditingController();

  NutritionProfileModel? _profile;
  NutritionWeekModel? _week;
  List<NutritionSafetyAlertModel> _warnings = const [];
  List<NutritionPriceModel> _prices = const [];

  bool _loading = true;
  String? _loadError;
  String? _weekError;
  String? _warningsError;
  String? _pricesError;

  bool _editingProfile = false;
  bool _savingProfile = false;
  String? _saveError;

  bool _creatingWeek = false;
  String? _createWeekError;
  int? _updatingMealId;
  DateTime? _selectedDay;

  String _selectedGoal = 'Duy trì';
  double _selectedActivity = 1.55;
  bool _kidneyDisease = false;
  bool _pregnant = false;
  bool _breastfeeding = false;
  bool _otherCondition = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _budgetController.dispose();
    super.dispose();
  }

  bool get _hasSavedProfile {
    final p = _profile;
    return p != null && p.enabled && p.goal != null;
  }

  DateTime _currentWeekStart() {
    final today = DateUtils.dateOnly(DateTime.now());
    return today.subtract(Duration(days: today.weekday - 1));
  }

  void _syncFormFromProfile(NutritionProfileModel? profile) {
    if (profile == null) return;
    if (profile.goal != null &&
        _goalOptions.any((g) => g.value == profile.goal)) {
      _selectedGoal = profile.goal!;
    }
    if (profile.activityFactor != null) {
      _selectedActivity = _nearestActivity(profile.activityFactor!);
    }
    if (profile.dailyBudgetVnd != null && profile.dailyBudgetVnd! > 0) {
      _budgetController.text = profile.dailyBudgetVnd!.round().toString();
    }
    _kidneyDisease = profile.kidneyDisease;
    _pregnant = profile.pregnant;
    _breastfeeding = profile.breastfeeding;
    _otherCondition = profile.otherCondition;
  }

  double _nearestActivity(double value) {
    var best = _activityOptions.first.factor;
    var bestDiff = (value - best).abs();
    for (final option in _activityOptions.skip(1)) {
      final diff = (value - option.factor).abs();
      if (diff < bestDiff) {
        best = option.factor;
        bestDiff = diff;
      }
    }
    return best;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final profile = await widget.apiClient.nutritionProfile();
      if (!mounted) return;
      _syncFormFromProfile(profile);
      final hasProfile = profile.enabled && profile.goal != null;
      setState(() {
        _profile = profile;
        _editingProfile = !hasProfile;
        _saveError = null;
      });
      if (hasProfile) {
        await _loadDetails();
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.statusCode == 404) {
        setState(() {
          _profile = null;
          _editingProfile = true;
          _loadError = null;
        });
      } else {
        setState(() => _loadError = error.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _loadError = 'Không tải được dữ liệu dinh dưỡng');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadDetails() async {
    await Future.wait<void>([_loadWeek(), _loadWarnings(), _loadPrices()]);
  }

  Future<void> _loadWeek() async {
    try {
      final week = await widget.apiClient.nutritionWeek();
      if (!mounted) return;
      setState(() {
        _week = week;
        _weekError = null;
        if (_selectedDay != null &&
            !week.meals.any((m) => DateUtils.isSameDay(m.date, _selectedDay))) {
          _selectedDay = null;
        }
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _weekError = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _weekError = 'Không tải được thực đơn tuần');
      }
    }
  }

  Future<void> _loadWarnings() async {
    try {
      final warnings = await widget.apiClient.nutritionWarnings();
      if (mounted) {
        setState(() {
          _warnings = warnings;
          _warningsError = null;
        });
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _warningsError = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _warningsError = 'Không tải được cảnh báo an toàn');
      }
    }
  }

  Future<void> _loadPrices() async {
    try {
      final prices = await widget.apiClient.nutritionPrices();
      if (mounted) {
        setState(() {
          _prices = prices;
          _pricesError = null;
        });
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _pricesError = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _pricesError = 'Không tải được danh sách giá thực phẩm');
      }
    }
  }

  Future<void> _saveProfile() async {
    if (_savingProfile) return;
    final budgetText = _budgetController.text.replaceAll(RegExp(r'[^0-9]'), '');
    final budget = double.tryParse(budgetText);
    if (budget == null || budget <= 0) {
      setState(() => _saveError = 'Nhập ngân sách mỗi ngày lớn hơn 0 đồng');
      return;
    }
    setState(() {
      _savingProfile = true;
      _saveError = null;
    });
    try {
      final saved = await widget.apiClient.saveNutritionProfile(
        NutritionProfileUpdateModel(
          goal: _selectedGoal,
          activityFactor: _selectedActivity,
          dailyBudgetVnd: budget,
          kidneyDisease: _kidneyDisease,
          pregnant: _pregnant,
          breastfeeding: _breastfeeding,
          otherCondition: _otherCondition,
        ),
      );
      if (!mounted) return;
      _syncFormFromProfile(saved);
      setState(() {
        _profile = saved;
        _editingProfile = false;
        _createWeekError = null;
      });
      await _loadDetails();
    } on ApiException catch (error) {
      if (mounted) setState(() => _saveError = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _saveError = 'Không lưu được hồ sơ dinh dưỡng');
      }
    } finally {
      if (mounted) setState(() => _savingProfile = false);
    }
  }

  Future<void> _createWeek() async {
    if (_creatingWeek) return;
    setState(() {
      _creatingWeek = true;
      _createWeekError = null;
    });
    try {
      final start = _week?.start ?? _currentWeekStart();
      final created = await widget.apiClient.createNutritionWeek(start);
      if (!mounted) return;
      setState(() {
        _week = created;
        _weekError = null;
        _selectedDay = null;
      });
      await _loadWarnings();
    } on ApiException catch (error) {
      if (mounted) setState(() => _createWeekError = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _createWeekError = 'Không tạo được thực đơn tuần');
      }
    } finally {
      if (mounted) setState(() => _creatingWeek = false);
    }
  }

  Future<void> _updateMealStatus(NutritionMealModel meal, String status) async {
    if (_updatingMealId != null) return;
    setState(() => _updatingMealId = meal.id);
    try {
      await widget.apiClient.updateNutritionMeal(
        meal.id,
        NutritionMealStatusUpdateModel(status),
      );
      if (!mounted) return;
      final currentWeek = _week;
      if (currentWeek != null) {
        final updatedMeals = [
          for (final item in currentWeek.meals)
            item.id == meal.id
                ? NutritionMealModel(
                    id: item.id,
                    date: item.date,
                    meal: item.meal,
                    dish: item.dish,
                    kcal: item.kcal,
                    proteinG: item.proteinG,
                    costVnd: item.costVnd,
                    portion: item.portion,
                    status: status,
                  )
                : item,
        ];
        setState(() {
          _week = NutritionWeekModel(
            start: currentWeek.start,
            meals: updatedMeals,
            minBudgetPerDayVnd: currentWeek.minBudgetPerDayVnd,
            notes: currentWeek.notes,
          );
        });
      }
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(error.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(content: Text('Không cập nhật được trạng thái bữa')),
          );
      }
    } finally {
      if (mounted) setState(() => _updatingMealId = null);
    }
  }

  Future<void> _openPriceEditor(NutritionPriceModel item) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: FitColors.card,
      builder: (_) => _PriceEditSheet(apiClient: widget.apiClient, item: item),
    );
    if (saved == true && mounted) {
      await Future.wait<void>([_loadPrices(), _loadWeek()]);
    }
  }

  String _viewStateKey() {
    if (_loading) return 'loading';
    if (_loadError != null) return 'error';
    if (_editingProfile || !_hasSavedProfile) return 'setup';
    return 'dashboard';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          FitBackHeader(
            'Dinh dưỡng',
            trailing: !_loading && _loadError == null && _hasSavedProfile
                ? _headerEditButton()
                : null,
          ),
          Expanded(
            child: FitStateSwitcher(
              child: KeyedSubtree(
                key: ValueKey(_viewStateKey()),
                child: _buildContent(),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _headerEditButton() => Semantics(
    button: true,
    label: _editingProfile ? 'Đóng chỉnh sửa hồ sơ' : 'Sửa hồ sơ dinh dưỡng',
    excludeSemantics: true,
    child: FitHapticPress(
      enabled: !_savingProfile,
      onTap: () {
        setState(() {
          if (_editingProfile) {
            _syncFormFromProfile(_profile);
            _editingProfile = false;
            _saveError = null;
          } else {
            _syncFormFromProfile(_profile);
            _editingProfile = true;
            _saveError = null;
          }
        });
      },
      builder: (context, pressed) => Container(
        constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: pressed ? FitColors.raised : Colors.transparent,
          borderRadius: BorderRadius.circular(FitRadius.control),
        ),
        child: Text(
          _editingProfile ? 'Đóng' : 'Sửa hồ sơ',
          style: FitText.caption13.copyWith(
            color: FitColors.accent,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    ),
  );

  Widget _buildContent() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_loadError != null) {
      return FitEmptyState(
        icon: LucideIcons300.cloudOff,
        message: _loadError!,
        actionLabel: 'Thử lại',
        onAction: _load,
      );
    }
    if (_editingProfile || !_hasSavedProfile) {
      return _buildSetupView();
    }
    return _buildDashboardView();
  }

  Widget _buildSetupView() {
    final tiers = _profile?.budgetTiers ?? const <NutritionBudgetTierModel>[];
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        FitStaggerEntrance(
          index: 0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Thiết lập dinh dưỡng', style: FitText.title22),
              const SizedBox(height: 6),
              Text(
                'Chọn mục tiêu, mức vận động, ngân sách và thông tin an toàn để tính nhu cầu ngày',
                style: FitText.body14,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        FitStaggerEntrance(
          index: 1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const FitSectionTitle('1. Mục tiêu'),
              for (final option in _goalOptions) ...[
                _goalChoiceTile(option),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        FitStaggerEntrance(
          index: 2,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const FitSectionTitle('2. Hệ số vận động'),
              for (final option in _activityOptions) ...[
                _activityChoiceTile(option),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        FitStaggerEntrance(
          index: 3,
          child: FitCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('3. Ngân sách mỗi ngày', style: FitText.section15),
                const SizedBox(height: 10),
                TextField(
                  controller: _budgetController,
                  enabled: !_savingProfile,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Số tiền mỗi ngày (đồng)',
                    hintText: 'Nhập mức chi mỗi ngày',
                  ),
                ),
                if (tiers.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text('Gợi ý theo mức ngân sách', style: FitText.caption13),
                  const SizedBox(height: 8),
                  for (final tier in tiers) ...[
                    _budgetTierTile(tier),
                    const SizedBox(height: 8),
                  ],
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        FitStaggerEntrance(
          index: 4,
          child: FitCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('4. Câu hỏi an toàn', style: FitText.section15),
                const SizedBox(height: 4),
                Text(
                  'Khai báo đúng tình trạng sức khỏe để áp dụng ngưỡng an toàn phù hợp',
                  style: FitText.caption13,
                ),
                const SizedBox(height: 8),
                _safetySwitchRow(
                  label: 'Bệnh thận',
                  value: _kidneyDisease,
                  onChanged: (v) => setState(() => _kidneyDisease = v),
                ),
                const Divider(height: 1),
                _safetySwitchRow(
                  label: 'Đang mang thai',
                  value: _pregnant,
                  onChanged: (v) => setState(() => _pregnant = v),
                ),
                const Divider(height: 1),
                _safetySwitchRow(
                  label: 'Đang cho con bú',
                  value: _breastfeeding,
                  onChanged: (v) => setState(() => _breastfeeding = v),
                ),
                const Divider(height: 1),
                _safetySwitchRow(
                  label: 'Bệnh nền khác',
                  value: _otherCondition,
                  onChanged: (v) => setState(() => _otherCondition = v),
                ),
              ],
            ),
          ),
        ),
        if (_saveError != null) ...[
          const SizedBox(height: 14),
          _messageBanner(_saveError!, critical: true),
        ],
        const SizedBox(height: 20),
        FitButton(
          key: const Key('nutrition-save-profile'),
          label: 'Lưu hồ sơ dinh dưỡng',
          busy: _savingProfile,
          onPressed: _saveProfile,
        ),
      ],
    );
  }

  Widget _goalChoiceTile(_GoalOption option) {
    final selected = _selectedGoal == option.value;
    return Semantics(
      button: true,
      selected: selected,
      label: '${option.value}. ${option.description}',
      excludeSemantics: true,
      child: FitHapticPress(
        key: Key('nutrition-goal-${option.code}'),
        enabled: !_savingProfile,
        onTap: () => setState(() => _selectedGoal = option.value),
        builder: (context, pressed) => Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: selected
                ? FitColors.accentSoft
                : pressed
                ? FitColors.raised
                : FitColors.card,
            borderRadius: BorderRadius.circular(FitRadius.card),
            border: Border.all(
              color: selected ? FitColors.accent : FitColors.line,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      option.value,
                      style: FitText.section15.copyWith(
                        color: selected ? FitColors.accent : FitColors.t1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(option.description, style: FitText.caption13),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 20,
                color: selected ? FitColors.accent : FitColors.t3,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _activityChoiceTile(_ActivityOption option) {
    final selected = (_selectedActivity - option.factor).abs() < 0.001;
    final factorLabel = option.factor
        .toStringAsFixed(3)
        .replaceFirst(RegExp(r'\.?0+$'), '')
        .replaceAll('.', ',');
    return Semantics(
      button: true,
      selected: selected,
      label: '${option.label}, hệ số $factorLabel. ${option.detail}',
      excludeSemantics: true,
      child: FitHapticPress(
        enabled: !_savingProfile,
        onTap: () => setState(() => _selectedActivity = option.factor),
        builder: (context, pressed) => Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? FitColors.accentSoft
                : pressed
                ? FitColors.raised
                : FitColors.card,
            borderRadius: BorderRadius.circular(FitRadius.button),
            border: Border.all(
              color: selected ? FitColors.accent : FitColors.line,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      option.label,
                      style: FitText.body15.copyWith(
                        fontWeight: FontWeight.w500,
                        color: selected ? FitColors.accent : FitColors.t1,
                      ),
                    ),
                    Text(option.detail, style: FitText.label12),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                flex: 0,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '×$factorLabel',
                    style: FitText.number(
                      20,
                      color: selected ? FitColors.accent : FitColors.t2,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _budgetTierTile(NutritionBudgetTierModel tier) {
    final dailyText = tier.dailyMaxVnd > 0
        ? '${fitMoney(tier.dailyMinVnd)} – ${fitMoney(tier.dailyMaxVnd)}/ngày'
        : 'Từ ${fitMoney(tier.dailyMinVnd)}/ngày';
    final weeklyText = tier.weeklyMaxVnd > 0
        ? '${fitMoney(tier.weeklyMinVnd)} – ${fitMoney(tier.weeklyMaxVnd)}/tuần'
        : 'Từ ${fitMoney(tier.weeklyMinVnd)}/tuần';
    return Semantics(
      button: true,
      label: '${tier.name}, $dailyText, $weeklyText',
      excludeSemantics: true,
      child: FitHapticPress(
        enabled: !_savingProfile,
        onTap: () {
          setState(() {
            _budgetController.text = tier.dailyMinVnd.round().toString();
            _saveError = null;
          });
        },
        builder: (context, pressed) => Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: pressed ? FitColors.raised : FitColors.bg,
            borderRadius: BorderRadius.circular(FitRadius.control),
            border: Border.all(color: FitColors.line),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tier.name,
                      style: FitText.body15.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(dailyText, style: FitText.caption13),
                    Text(weeklyText, style: FitText.label12),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Chọn',
                style: FitText.caption13.copyWith(
                  color: FitColors.accent,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _safetySwitchRow({
    required String label,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 48),
    child: Row(
      children: [
        Expanded(child: Text(label, style: FitText.body15)),
        Switch(value: value, onChanged: _savingProfile ? null : onChanged),
      ],
    ),
  );

  Widget _buildDashboardView() {
    final profile = _profile!;
    final targets = profile.targets;
    final recommendation = profile.recommendation;
    final targetNotes = targets?.notes ?? const <String>[];

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          if (recommendation != null && recommendation.trim().isNotEmpty) ...[
            FitStaggerEntrance(
              index: 0,
              child: _messageBanner(recommendation, critical: true),
            ),
            const SizedBox(height: 14),
          ],
          if (targetNotes.isNotEmpty) ...[
            for (final note in targetNotes) ...[
              _messageBanner(note, critical: targets?.status != 'BinhThuong'),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 4),
          ],
          FitStaggerEntrance(index: 1, child: _targetsScoreboardCard(profile)),
          const SizedBox(height: 14),
          FitStaggerEntrance(index: 2, child: _budgetCard(profile)),
          if (_warningsError != null || _warnings.isNotEmpty) ...[
            const SizedBox(height: 20),
            FitStaggerEntrance(index: 3, child: _warningsSection()),
          ],
          const SizedBox(height: 20),
          FitStaggerEntrance(index: 4, child: _weeklyMenuSection()),
          const SizedBox(height: 20),
          FitStaggerEntrance(index: 5, child: _pricesSection()),
        ],
      ),
    );
  }

  Widget _targetsScoreboardCard(NutritionProfileModel profile) {
    final targets = profile.targets;
    final meals = _week?.meals ?? const <NutritionMealModel>[];
    final today = DateUtils.dateOnly(DateTime.now());
    final todayMeals = meals
        .where((m) => DateUtils.isSameDay(m.date, today))
        .toList();
    final progressPool = todayMeals.isNotEmpty ? todayMeals : meals;
    final eatenCount = progressPool.where((m) => m.status == 'DaAn').length;
    final progress = progressPool.isEmpty
        ? 0.0
        : eatenCount / progressPool.length;
    final percent = (progress * 100).round();

    return FitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Mục tiêu ngày', style: FitText.section15),
                    const SizedBox(height: 2),
                    Text(
                      profile.goal ?? 'Chưa chọn mục tiêu',
                      style: FitText.caption13,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              FitProgressRing(
                progress: progress,
                size: 56,
                strokeWidth: 5,
                semanticsLabel:
                    'Đã ăn $eatenCount trên ${progressPool.length} bữa, $percent phần trăm',
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '$percent%',
                    style: FitText.number(15, color: FitColors.accent),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (targets == null)
            Text(
              profile.recommendation ??
                  'Chưa có chỉ tiêu năng lượng từ máy chủ',
              style: FitText.body14,
            )
          else ...[
            Row(
              children: [
                Expanded(
                  child: _scoreCell(
                    value: fitNumber(targets.kcal),
                    unit: 'kcal',
                    label: 'Năng lượng ngày',
                    accent: true,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _scoreCell(
                    value: fitKg(targets.proteinG),
                    unit: 'g',
                    label: 'Đạm ngày',
                    accent: true,
                  ),
                ),
              ],
            ),
            const Divider(height: 22),
            Row(
              children: [
                Expanded(
                  child: _scoreCell(
                    value: fitKg(targets.carbG),
                    unit: 'g',
                    label: 'Tinh bột',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _scoreCell(
                    value: fitKg(targets.fatG),
                    unit: 'g',
                    label: 'Chất béo',
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _scoreCell({
    required String value,
    required String unit,
    required String label,
    bool accent = false,
  }) => Semantics(
    label: '$label: $value $unit',
    excludeSemantics: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: FitText.number(
                    accent ? 32 : 24,
                    color: accent ? FitColors.accent : FitColors.t1,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Text(unit, style: FitText.caption13),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(label, style: FitText.label12),
      ],
    ),
  );

  Widget _budgetCard(NutritionProfileModel profile) {
    final daily = profile.dailyBudgetVnd;
    final weekly = daily == null ? null : daily * 7;
    final minBudget = _week?.minBudgetPerDayVnd ?? 0;
    final belowMin = daily != null && minBudget > 0 && daily < minBudget;
    final weekNotes = _week?.notes ?? const <String>[];

    NutritionBudgetTierModel? matchedTier;
    if (daily != null) {
      for (final tier in profile.budgetTiers) {
        final withinMax = tier.dailyMaxVnd <= 0 || daily <= tier.dailyMaxVnd;
        if (daily >= tier.dailyMinVnd && withinMax) {
          matchedTier = tier;
          break;
        }
      }
    }

    return FitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                LucideIcons300.banknote,
                size: 18,
                color: FitColors.accent,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text('Ngân sách ăn uống', style: FitText.section15),
              ),
              if (matchedTier != null)
                FitStatusChip(matchedTier.name, tone: FitTone.ok),
            ],
          ),
          const SizedBox(height: 12),
          if (daily != null && weekly != null)
            Row(
              children: [
                Expanded(child: _moneyCell('Mỗi ngày', fitMoney(daily))),
                const SizedBox(width: 12),
                Expanded(
                  child: _moneyCell('Mỗi tuần (7 ngày)', fitMoney(weekly)),
                ),
              ],
            )
          else
            Text('Chưa thiết lập ngân sách', style: FitText.body14),
          if (minBudget > 0) ...[
            const SizedBox(height: 10),
            Text(
              'Mức tối thiểu đủ đạm theo thực phẩm hiện có: ${fitMoney(minBudget)}/ngày',
              style: FitText.caption13.copyWith(
                color: belowMin ? FitColors.warn : FitColors.t2,
              ),
            ),
          ],
          if (weekNotes.isNotEmpty) ...[
            const SizedBox(height: 8),
            for (final note in weekNotes)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  note,
                  style: FitText.caption13.copyWith(color: FitColors.warn),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _moneyCell(String label, String amount) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(amount, style: FitText.number(24)),
            ),
          ),
        ],
      ),
      const SizedBox(height: 4),
      Text(label, style: FitText.label12),
    ],
  );

  Widget _warningsSection() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const FitSectionTitle('Cảnh báo an toàn'),
      if (_warningsError != null)
        _inlineErrorCard(_warningsError!, onRetry: _loadWarnings)
      else
        for (final alert in _warnings) ...[
          _warningCard(alert),
          const SizedBox(height: 8),
        ],
    ],
  );

  Widget _warningCard(NutritionSafetyAlertModel alert) {
    final isRed = alert.level.toLowerCase() == 'red';
    final bg = isRed ? FitColors.negativeSoft : FitColors.warnSoft;
    final fg = isRed ? FitColors.negative : FitColors.warn;
    final levelText = isRed ? 'Cảnh báo cao' : 'Lưu ý';
    return Semantics(
      label: '$levelText: ${alert.message}. Nguồn ngưỡng: ${alert.source}',
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(FitRadius.card),
          border: Border.all(color: fg.withValues(alpha: 0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isRed
                      ? Icons.warning_amber_rounded
                      : Icons.info_outline_rounded,
                  size: 18,
                  color: fg,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    alert.date == null
                        ? levelText
                        : '$levelText · ${fitDate(alert.date!)}',
                    style: FitText.caption13.copyWith(
                      color: fg,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              alert.message,
              style: FitText.body14.copyWith(color: FitColors.t1),
            ),
            const SizedBox(height: 4),
            Text(
              'Nguồn ngưỡng: ${alert.source}',
              style: FitText.label12.copyWith(color: fg),
            ),
          ],
        ),
      ),
    );
  }

  Widget _weeklyMenuSection() {
    final week = _week;
    final meals = week?.meals ?? const <NutritionMealModel>[];
    final startLabel = week == null
        ? null
        : '${fitShortDate(week.start)} – ${fitShortDate(week.start.add(const Duration(days: 6)))}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FitSectionTitle(
          'Thực đơn tuần',
          trailing: startLabel == null
              ? null
              : Text(startLabel, style: FitText.label12),
        ),
        if (_createWeekError != null) ...[
          _messageBanner(_createWeekError!, critical: true),
          const SizedBox(height: 10),
        ],
        if (_weekError != null)
          _inlineErrorCard(_weekError!, onRetry: _loadWeek)
        else if (meals.isEmpty)
          FitCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Chưa có thực đơn cho tuần này',
                  style: FitText.body15.copyWith(fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 4),
                Text(
                  'Tạo thực đơn 7 ngày theo mục tiêu dinh dưỡng và mức ngân sách đã lưu',
                  style: FitText.body14,
                ),
                const SizedBox(height: 14),
                FitButton(
                  key: const Key('nutrition-create-week'),
                  label: 'Tạo thực đơn tuần',
                  busy: _creatingWeek,
                  onPressed: _createWeek,
                ),
              ],
            ),
          )
        else
          _buildWeekMealsList(meals),
      ],
    );
  }

  Widget _buildWeekMealsList(List<NutritionMealModel> meals) {
    final days = <DateTime>[];
    for (final meal in meals) {
      final d = DateUtils.dateOnly(meal.date);
      if (!days.any((x) => DateUtils.isSameDay(x, d))) {
        days.add(d);
      }
    }
    days.sort();

    final visibleDays = _selectedDay == null
        ? days
        : days.where((d) => DateUtils.isSameDay(d, _selectedDay)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _dayFilterChip(
                label: 'Tất cả',
                selected: _selectedDay == null,
                onTap: () => setState(() => _selectedDay = null),
              ),
              const SizedBox(width: 8),
              for (final day in days) ...[
                _dayFilterChip(
                  label: '${fitWeekdayShort(day.weekday)} ${day.day}',
                  selected:
                      _selectedDay != null &&
                      DateUtils.isSameDay(_selectedDay, day),
                  onTap: () => setState(() => _selectedDay = day),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (final day in visibleDays) ...[
          _dayMealsBlock(
            day,
            meals.where((m) => DateUtils.isSameDay(m.date, day)).toList(),
          ),
          const SizedBox(height: 12),
        ],
        FitButton(
          key: const Key('nutrition-create-week'),
          label: 'Tạo lại thực đơn tuần',
          kind: FitButtonKind.ghost,
          busy: _creatingWeek,
          onPressed: _createWeek,
        ),
      ],
    );
  }

  Widget _dayFilterChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) => Semantics(
    button: true,
    selected: selected,
    label: label,
    excludeSemantics: true,
    child: FitHapticPress(
      enabled: true,
      onTap: onTap,
      builder: (context, pressed) => Container(
        constraints: const BoxConstraints(minHeight: 48, minWidth: 56),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? FitColors.accent
              : pressed
              ? FitColors.raised
              : FitColors.card,
          borderRadius: BorderRadius.circular(FitRadius.pill),
          border: Border.all(
            color: selected ? FitColors.accent : FitColors.line,
          ),
        ),
        child: Text(
          label,
          style: FitText.caption13.copyWith(
            color: selected ? FitColors.onAccent : FitColors.t1,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    ),
  );

  Widget _dayMealsBlock(DateTime day, List<NutritionMealModel> dayMeals) {
    final totalKcal = dayMeals.fold<double>(0, (s, m) => s + m.kcal);
    final totalProtein = dayMeals.fold<double>(0, (s, m) => s + m.proteinG);
    final totalCost = dayMeals.fold<double>(0, (s, m) => s + m.costVnd);

    return FitCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${fitWeekdayLong(day.weekday)} · ${fitShortDate(day)}',
                  style: FitText.section15,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                flex: 0,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${fitNumber(totalKcal)} kcal',
                    style: FitText.number(18, color: FitColors.accent),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            '${fitKg((totalProtein * 10).round() / 10)} g đạm · ${fitMoney(totalCost)}',
            style: FitText.label12,
          ),
          const Divider(height: 20),
          for (final (index, meal) in dayMeals.indexed) ...[
            if (index > 0) const Divider(height: 20),
            _mealRow(meal),
          ],
        ],
      ),
    );
  }

  Widget _mealRow(NutritionMealModel meal) {
    final busy = _updatingMealId == meal.id;
    final isEaten = meal.status == 'DaAn';
    final isOther = meal.status == 'AnKhac';
    final (statusLabel, statusTone) = switch (meal.status) {
      'DaAn' => ('Đã ăn', FitTone.ok),
      'AnKhac' => ('Ăn khác', FitTone.warn),
      _ => ('Gợi ý', FitTone.off),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                _mealTypeLabel(meal.meal),
                style: FitText.label12.copyWith(
                  color: FitColors.accent,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            FitStatusChip(statusLabel, tone: statusTone),
          ],
        ),
        const SizedBox(height: 4),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: meal.dish.trim().isEmpty ? 'Chưa có tên món' : meal.dish,
              ),
              TextSpan(
                text: ' · ${fitKg(meal.portion)} phần',
                style: FitText.caption13.copyWith(color: FitColors.t2),
              ),
            ],
          ),
          style: FitText.body15.copyWith(fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 10,
          runSpacing: 4,
          children: [
            Text('${fitNumber(meal.kcal)} kcal', style: FitText.caption13),
            Text(
              '${fitKg((meal.proteinG * 10).round() / 10)} g đạm',
              style: FitText.caption13,
            ),
            Text(fitMoney(meal.costVnd), style: FitText.caption13),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _mealActionButton(
                key: Key('meal-eaten-${meal.id}'),
                label: 'Đã ăn',
                selected: isEaten,
                busy: busy,
                selectedBg: FitColors.positiveSoft,
                selectedFg: FitColors.positive,
                onTap: () => _updateMealStatus(meal, 'DaAn'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _mealActionButton(
                key: Key('meal-other-${meal.id}'),
                label: 'Ăn khác',
                selected: isOther,
                busy: busy,
                selectedBg: FitColors.warnSoft,
                selectedFg: FitColors.warn,
                onTap: () => _updateMealStatus(meal, 'AnKhac'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _mealActionButton({
    required Key key,
    required String label,
    required bool selected,
    required bool busy,
    required Color selectedBg,
    required Color selectedFg,
    required VoidCallback onTap,
  }) => Semantics(
    button: true,
    selected: selected,
    label: label,
    excludeSemantics: true,
    child: FitHapticPress(
      key: key,
      enabled: !busy,
      onTap: onTap,
      builder: (context, pressed) => Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? selectedBg
              : pressed
              ? FitColors.raised
              : FitColors.bg,
          borderRadius: BorderRadius.circular(FitRadius.button),
          border: Border.all(color: selected ? selectedFg : FitColors.line),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: FitText.caption13.copyWith(
            color: selected ? selectedFg : FitColors.t1,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    ),
  );

  String _mealTypeLabel(String raw) => switch (raw) {
    'Sang' => 'Bữa sáng',
    'Trua' => 'Bữa trưa',
    'Toi' => 'Bữa tối',
    'Phu' => 'Bữa phụ',
    _ => raw,
  };

  Widget _pricesSection() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const FitSectionTitle('Giá thực phẩm'),
      if (_pricesError != null)
        _inlineErrorCard(_pricesError!, onRetry: _loadPrices)
      else if (_prices.isEmpty)
        const FitCard(
          child: FitEmptyState(
            icon: Icons.shopping_basket_outlined,
            message: 'Chưa có dữ liệu thực phẩm',
          ),
        )
      else
        FitCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Builder(
            builder: (_) {
              final seenFoodIds = <int>{};
              return Column(
                children: [
                  for (final (index, item) in _prices.indexed) ...[
                    if (index > 0) const Divider(height: 1),
                    _priceRow(
                      item,
                      includeEditKey: seenFoodIds.add(item.foodId),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
    ],
  );

  Widget _priceRow(NutritionPriceModel item, {required bool includeEditKey}) {
    final priceVnd = item.priceVnd;
    final packageWeightGram = item.packageWeightGram;
    final sellerLabel = item.seller != null && item.seller!.trim().isNotEmpty
        ? item.seller!.trim()
        : item.memberOverride
        ? 'Giá riêng của bạn'
        : 'Chưa ghi nơi bán';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.foodName,
                  style: FitText.body15.copyWith(fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          priceVnd == null ? 'Chưa có giá' : fitMoney(priceVnd),
                          style: FitText.number(20, color: FitColors.accent),
                        ),
                      ),
                    ),
                    if (packageWeightGram != null) ...[
                      const SizedBox(width: 6),
                      Text(
                        '/ ${fitNumber(packageWeightGram)} g',
                        style: FitText.caption13,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  priceVnd == null
                      ? 'Thêm giá riêng để tính món'
                      : item.recordedAt == null
                      ? sellerLabel
                      : '$sellerLabel · ${fitDate(item.recordedAt!)}',
                  style: FitText.label12,
                ),
                if (item.sampleData || item.memberOverride) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      if (item.sampleData)
                        const FitStatusChip('Dữ liệu mẫu', tone: FitTone.off),
                      if (item.memberOverride)
                        const FitStatusChip('Giá riêng', tone: FitTone.ok),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Semantics(
            button: true,
            label: 'Sửa giá ${item.foodName}',
            excludeSemantics: true,
            child: FitHapticPress(
              key: includeEditKey ? Key('price-edit-${item.foodId}') : null,
              enabled: true,
              onTap: () => _openPriceEditor(item),
              builder: (context, pressed) => Container(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: pressed ? FitColors.raised : FitColors.bg,
                  borderRadius: BorderRadius.circular(FitRadius.control),
                  border: Border.all(color: FitColors.line),
                ),
                child: Text(
                  'Sửa giá',
                  style: FitText.caption13.copyWith(
                    color: FitColors.accent,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _messageBanner(String message, {required bool critical}) {
    final bg = critical ? FitColors.negativeSoft : FitColors.warnSoft;
    final fg = critical ? FitColors.negative : FitColors.warn;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(FitRadius.card),
        border: Border.all(color: fg.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            critical ? Icons.warning_amber_rounded : Icons.info_outline_rounded,
            size: 18,
            color: fg,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: FitText.body14.copyWith(color: FitColors.t1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _inlineErrorCard(String message, {required VoidCallback onRetry}) =>
      FitCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message,
              style: FitText.body14.copyWith(color: FitColors.negative),
            ),
            const SizedBox(height: 10),
            FitButton(
              label: 'Thử lại',
              kind: FitButtonKind.ghost,
              onPressed: onRetry,
            ),
          ],
        ),
      );
}

class _PriceEditSheet extends StatefulWidget {
  const _PriceEditSheet({required this.apiClient, required this.item});

  final ApiClient apiClient;
  final NutritionPriceModel item;

  @override
  State<_PriceEditSheet> createState() => _PriceEditSheetState();
}

class _PriceEditSheetState extends State<_PriceEditSheet> {
  late final TextEditingController _priceController;
  late final TextEditingController _weightController;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _priceController = TextEditingController(
      text: widget.item.priceVnd?.round().toString() ?? '',
    );
    _weightController = TextEditingController(
      text: widget.item.packageWeightGram?.round().toString() ?? '',
    );
  }

  @override
  void dispose() {
    _priceController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    final price = double.tryParse(
      _priceController.text.replaceAll(RegExp(r'[^0-9]'), ''),
    );
    final weight = double.tryParse(
      _weightController.text.replaceAll(RegExp(r'[^0-9]'), ''),
    );
    if (price == null || price <= 0 || weight == null || weight <= 0) {
      setState(() => _error = 'Nhập giá và khối lượng gói lớn hơn 0');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.apiClient.saveNutritionPrice(
        NutritionPriceUpdateModel(
          foodId: widget.item.foodId,
          priceVnd: price,
          packageWeightGram: weight,
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không lưu được giá riêng, hãy thử lại');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Sửa giá riêng', style: FitText.title22),
            const SizedBox(height: 4),
            Text(widget.item.foodName, style: FitText.caption13),
            const SizedBox(height: 16),
            TextField(
              controller: _priceController,
              enabled: !_saving,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'Giá (đồng)'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _weightController,
              enabled: !_saving,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Khối lượng gói (gram)',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: FitColors.negativeSoft,
                  borderRadius: BorderRadius.circular(FitRadius.control),
                ),
                child: Text(
                  _error!,
                  style: FitText.caption13.copyWith(color: FitColors.negative),
                ),
              ),
            ],
            const SizedBox(height: 16),
            FitButton(
              label: 'Lưu giá riêng',
              busy: _saving,
              onPressed: _submit,
            ),
            const SizedBox(height: 8),
            FitButton(
              label: 'Đóng',
              kind: FitButtonKind.ghost,
              onPressed: _saving ? null : () => Navigator.pop(context, false),
            ),
          ],
        ),
      ),
    ),
  );
}
