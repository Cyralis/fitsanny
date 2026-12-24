import 'package:fitsanny/bloc/training/training_cubit.dart';
import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:fitsanny/pages/training/trainings_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class TrainingHome extends StatefulWidget {
  const TrainingHome({super.key});

  @override
  State<TrainingHome> createState() => _TrainingHomeState();
}

class _TrainingHomeState extends State<TrainingHome> {
  @override
  Widget build(BuildContext context) {
    context.read<TrainingCubit>().loadTrainings();
    return BlocBuilder<TrainingCubit, TrainingState>(
      builder: (BuildContext context, TrainingState state) {
        if (state is TrainingsInitial ||
            state is TrainingsLoading ||
            state is NewTraining) {
          return const Center(child: CircularProgressIndicator());
        } else if (state is TrainingsLoaded) {
          return TrainingsView();
        } else {
          return Center(
            child: Text(
              AppLocalizations.of(
                context,
              )!.errorPrefix(state is TrainingsError ? state.message : ''),
            ),
          );
        }
      },
    );
  }
}
