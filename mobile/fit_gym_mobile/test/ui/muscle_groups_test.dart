import 'package:fit_gym_mobile/core/ui/body_figure.dart';
import 'package:fit_gym_mobile/core/ui/muscle_groups.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('fixed names map to one group', () {
    expect(muscleGroupsFor('Đùi trước'), {MuscleGroup.quads});
    expect(muscleGroupsFor('Tay sau'), {MuscleGroup.triceps});
  });

  test('legacy names map to their groups', () {
    expect(muscleGroupsFor('Chân'), {
      MuscleGroup.quads,
      MuscleGroup.hamstrings,
      MuscleGroup.glutes,
      MuscleGroup.calves,
    });
    expect(muscleGroupsFor(' chân '), muscleGroupsFor('Chân'));
  });

  test('unknown names give an empty set', () {
    expect(muscleGroupsFor('Toàn thân'), isEmpty);
    expect(muscleGroupsFor(''), isEmpty);
  });

  test('back-only groups prefer the back view', () {
    expect(
      preferredSide({MuscleGroup.back, MuscleGroup.triceps}),
      BodySide.back,
    );
    expect(preferredSide({MuscleGroup.quads}), BodySide.front);
    expect(preferredSide({}), BodySide.front);
  });
}
