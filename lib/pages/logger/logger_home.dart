import 'package:fitsanny/bloc/log/log_cubit.dart';
import 'package:fitsanny/components/empty_state.dart';
import 'package:fitsanny/components/list_card.dart';
import 'package:fitsanny/pages/logger/logger_cubit.dart';
import 'package:fitsanny/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:intl/intl.dart';

class LoggerHome extends StatefulWidget {
  const LoggerHome({super.key});

  @override
  State<LoggerHome> createState() => _LoggerHomeState();
}

class _LoggerHomeState extends State<LoggerHome> {
  @override
  void initState() {
    super.initState();
    // Load logs for the last 30 days by default
    final now = DateTime.now();
    final thirtyDaysAgo = now.subtract(Duration(days: 30));
    context.read<LogCubit>().loadLogsTimeSpan(thirtyDaysAgo, now);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppSpacing.md),
          Text(
            l10n.trainingHistoryTitle,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: BlocBuilder<LogCubit, LogState>(
              builder: (context, state) {
                if (state is LogsLoading) {
                  return Center(child: CircularProgressIndicator());
                } else if (state is LogsLoaded) {
                  if (state.logs.isEmpty) {
                    return EmptyState(
                      icon: Icons.edit_note_outlined,
                      title: l10n.noLogsTitle,
                      message: l10n.noLogsFound,
                    );
                  }
                  final date = DateFormat.yMMMd(
                    Localizations.localeOf(context).toString(),
                  );
                  return SingleChildScrollView(
                    padding: const EdgeInsets.only(bottom: 88),
                    child: ListCard(
                      children: [
                        for (final log in state.logs)
                          ListTile(
                            title: Text(
                              log.trainingName ?? l10n.unknownTraining,
                            ),
                            subtitle: Text(
                              [
                                if (log.createdAt != null)
                                  date.format(log.createdAt!),
                                l10n.setsCount(log.sets.length),
                              ].join(' · '),
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () {
                              HapticFeedback.selectionClick();
                              context.go('/log/edit', extra: log);
                            },
                          ),
                      ],
                    ),
                  );
                } else if (state is LogError) {
                  return Center(child: Text(l10n.errorPrefix(state.message)));
                }
                return Container();
              },
            ),
          ),
        ],
      ),
      floatingActionButton: BlocBuilder<LoggerCubit, LoggerState>(
        builder: (context, loggerState) {
          return FloatingActionButton(
            tooltip: l10n.newLogTooltip,
            onPressed: () {
              HapticFeedback.mediumImpact();
              if (loggerState.training == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.pleaseChooseTraining)),
                );
              } else {
                context.go('/log/new');
              }
            },
            child: const Icon(Icons.add),
          );
        },
      ),
    );
  }
}
