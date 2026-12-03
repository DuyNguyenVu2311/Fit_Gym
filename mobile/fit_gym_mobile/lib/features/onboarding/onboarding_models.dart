/// Question order of the first-run questionnaire (12 steps).
const allSteps = [
  'gender',
  'birthYear',
  'height',
  'weight',
  'level',
  'place',
  'equipment',
  'goal',
  'focusGroups',
  'schedule',
  'conditions',
  'targetWeight',
];

/// Steps whose answer changes the suggested plan.
const planSteps = {
  'level',
  'place',
  'equipment',
  'goal',
  'focusGroups',
  'schedule',
};

const optionalSteps = {'focusGroups', 'conditions', 'targetWeight'};

const equipmentLabels = {
  'Dumbbell': 'Tạ đơn',
  'Barbell': 'Tạ đòn',
  'Machine': 'Máy tập',
  'Cable': 'Cáp kéo',
  'PullUpBar': 'Xà đơn',
};

const placeLabels = {'PhongGym': 'Phòng gym', 'TaiNha': 'Tại nhà'};

/// Answer keys sent to PUT /api/member/onboarding for each step.
const stepFields = {
  'gender': ['gender'],
  'birthYear': ['birthYear'],
  'height': ['heightCm'],
  'weight': ['weightKg'],
  'level': ['level'],
  'place': ['place'],
  'equipment': ['equipment'],
  'goal': ['goal'],
  'focusGroups': ['focusGroups'],
  'schedule': ['daysPerWeek', 'minutesPerSession'],
  'conditions': ['conditions'],
  'targetWeight': ['targetWeightKg'],
};

class OnboardingProfile {
  const OnboardingProfile({
    required this.hasProfile,
    required this.answers,
    required this.missing,
    this.tdee,
  });

  factory OnboardingProfile.fromJson(Map<String, dynamic> json) =>
      OnboardingProfile(
        hasProfile: json['hasProfile'] as bool,
        tdee: json['tdee'] as int?,
        missing: (json['missing'] as List<dynamic>).cast<String>(),
        answers: {
          for (final fields in stepFields.values)
            for (final f in fields)
              if (json[f] != null)
                f: json[f] is List
                    ? (json[f] as List<dynamic>).cast<String>().toList()
                    : json[f],
        }..removeWhere((k, v) => k == 'focusGroups' && (v as List).isEmpty),
      );

  final bool hasProfile;
  final int? tdee;
  final List<String> missing;

  /// Answers keyed like the API fields (gender, heightCm, equipment, ...).
  final Map<String, dynamic> answers;
}

String _num(num v) => v == v.roundToDouble()
    ? v.toInt().toString()
    : v.toString().replaceAll('.', ',');

/// Display text of one step's answer, or null when unanswered.
String? answerText(String step, Map<String, dynamic> a) {
  switch (step) {
    case 'height':
      return a['heightCm'] == null ? null : '${_num(a['heightCm'])} cm';
    case 'weight':
      return a['weightKg'] == null ? null : '${_num(a['weightKg'])} kg';
    case 'targetWeight':
      return a['targetWeightKg'] == null
          ? null
          : '${_num(a['targetWeightKg'])} kg';
    case 'place':
      return placeLabels[a['place']];
    case 'equipment':
      final list = a['equipment'] as List<String>?;
      if (list == null) return null;
      return list.isEmpty
          ? 'Không có dụng cụ'
          : list.map((x) => equipmentLabels[x] ?? x).join(', ');
    case 'focusGroups':
      final list = a['focusGroups'] as List<String>?;
      return list == null || list.isEmpty ? null : list.join(', ');
    case 'schedule':
      return a['daysPerWeek'] == null
          ? null
          : '${a['daysPerWeek']} buổi × ${a['minutesPerSession']} phút';
    case 'birthYear':
      return a['birthYear']?.toString();
    default:
      final value = a[stepFields[step]!.single] as String?;
      return value == null || value.isEmpty ? null : value;
  }
}

const stepTitles = {
  'gender': 'Giới tính',
  'birthYear': 'Năm sinh',
  'height': 'Chiều cao',
  'weight': 'Cân nặng',
  'level': 'Kinh nghiệm',
  'place': 'Nơi tập',
  'equipment': 'Dụng cụ',
  'goal': 'Mục tiêu',
  'focusGroups': 'Nhóm cơ ưu tiên',
  'schedule': 'Lịch tập',
  'conditions': 'Lưu ý sức khỏe',
  'targetWeight': 'Cân nặng mục tiêu',
};

/// Face check-in enrolment of the signed-in member.
class FaceEnrolment {
  const FaceEnrolment({required this.enrolled, required this.consentActive});
  factory FaceEnrolment.fromJson(Map<String, dynamic> json) => FaceEnrolment(
    enrolled: json['enrolled'] as bool,
    consentActive: json['consentActive'] as bool,
  );
  final bool enrolled, consentActive;
}
