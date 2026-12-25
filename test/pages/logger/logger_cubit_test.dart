import 'package:fitsanny/pages/logger/logger_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('loadTraining of a deleted routine opens an empty one', () async {
    final cubit = LoggerCubit();

    await cubit.loadTraining(null);

    expect(cubit.state, isA<ChosenTraining>());
    expect(cubit.state.training!.id, isNull);
    expect(cubit.state.training!.exercises, isEmpty);
    await cubit.close();
  });
}
