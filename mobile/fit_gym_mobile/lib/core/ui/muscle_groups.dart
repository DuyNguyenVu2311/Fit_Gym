/// The fixed muscle-group list from the redesign spec §7.5.
enum MuscleGroup {
  chest('Ngực'),
  back('Lưng'),
  shoulders('Vai'),
  biceps('Tay trước'),
  triceps('Tay sau'),
  abs('Bụng'),
  glutes('Mông'),
  quads('Đùi trước'),
  hamstrings('Đùi sau'),
  calves('Bắp chân');

  const MuscleGroup(this.label);
  final String label;
}

// Names used before the fixed list existed; the dev catalog still has them.
const _legacy = <String, Set<MuscleGroup>>{
  'chân': {
    MuscleGroup.quads,
    MuscleGroup.hamstrings,
    MuscleGroup.glutes,
    MuscleGroup.calves,
  },
  'tay': {MuscleGroup.biceps, MuscleGroup.triceps},
};

/// Guide muscle keys (docs/exercise-guides/guides.json) → the group drawn on the body figure.
const guideMuscleGroups = <String, MuscleGroup>{
  'pectoralisMajor': MuscleGroup.chest,
  'deltoid': MuscleGroup.shoulders,
  'latissimusDorsi': MuscleGroup.back,
  'trapezius': MuscleGroup.back,
  'rhomboidMajor': MuscleGroup.back,
  'erectorSpinae': MuscleGroup.back,
  'bicepsBrachii': MuscleGroup.biceps,
  'brachialis': MuscleGroup.biceps,
  'brachioradialis': MuscleGroup.biceps,
  'tricepsBrachii': MuscleGroup.triceps,
  'rectusAbdominis': MuscleGroup.abs,
  'transversusAbdominis': MuscleGroup.abs,
  'obliques': MuscleGroup.abs,
  'gluteusMaximus': MuscleGroup.glutes,
  'gluteusMedius': MuscleGroup.glutes,
  'quadriceps': MuscleGroup.quads,
  'hamstrings': MuscleGroup.hamstrings,
  // The figure has no inner-thigh region; adductor magnus sits at the back of the thigh.
  'adductorMagnus': MuscleGroup.hamstrings,
  'gastrocnemius': MuscleGroup.calves,
  'soleus': MuscleGroup.calves,
};

/// Maps `BaiTap.NhomCoChinh` to muscle groups; unknown names map to none.
Set<MuscleGroup> muscleGroupsFor(String nhomCoChinh) {
  final key = nhomCoChinh.trim().toLowerCase();
  if (key.isEmpty) return const {};
  for (final group in MuscleGroup.values) {
    if (group.label.toLowerCase() == key) return {group};
  }
  return _legacy[key] ?? const {};
}
