import 'package:fitsanny/bloc/database/database_cubit.dart';
import 'package:fitsanny/bloc/goal/goal_detail_cubit.dart';
import 'package:fitsanny/model/goal.dart';
import 'package:fitsanny/pages/goals/goal_detail_page.dart';
import 'package:fitsanny/pages/goals/goal_form_page.dart';
import 'package:fitsanny/pages/goals/goals_page.dart';
import 'package:fitsanny/repositories/log_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fitsanny/pages/profile/profile_page.dart';
import 'package:fitsanny/pages/home/home.dart';
import 'package:fitsanny/pages/calendar/calendar_page.dart';
import 'package:fitsanny/pages/logger/logger_details.dart';
import 'package:fitsanny/pages/logger/logger_home.dart';
import 'package:fitsanny/pages/logger/logger_shell_router.dart';
import 'package:fitsanny/model/log.dart';
import 'package:fitsanny/model/training.dart';
import 'package:fitsanny/pages/training/training_form.dart';
import 'package:fitsanny/pages/training/training_home.dart';
import 'package:fitsanny/pages/training/update_training_page.dart';
import 'package:fitsanny/shell_route_builder.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Tabs switch in place: their pages are transparent, so a slide would show
/// both at once.
///
/// Not a NoTransitionPage: on iOS that rebuilds its child when a page opens on
/// top, which reloads the trainings and closes the training form.
class _TabPage extends Page<void> {
  const _TabPage({required super.key, required this.child});

  final Widget child;

  @override
  Route<void> createRoute(BuildContext context) => _TabRoute(this);
}

class _TabRoute extends PageRoute<void> with MaterialRouteTransitionMixin {
  _TabRoute(_TabPage page) : super(settings: page);

  @override
  Widget buildContent(BuildContext context) => (settings as _TabPage).child;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration => Duration.zero;

  @override
  Duration get reverseTransitionDuration => Duration.zero;
}

GoRouterPageBuilder _tab(Widget page) =>
    (context, state) => _TabPage(key: state.pageKey, child: page);

final _router = GoRouter(
  initialLocation: '/home',
  routes: [
    ShellRoute(
      builder: shellRouteBuilder,
      redirect: (context, state) {
        if (state.fullPath == '/') {
          return '/home';
        }
        return state.fullPath;
      },
      routes: [
        GoRoute(path: '/home', pageBuilder: _tab(const HomePage())),
        GoRoute(path: '/calendar', pageBuilder: _tab(const CalendarPage())),
        GoRoute(
          path: '/training',
          pageBuilder: _tab(const TrainingHome()),
          routes: [
            GoRoute(
              path: '/new',
              builder: (context, state) => const TrainingForm(),
            ),
            GoRoute(
              path: '/update',
              builder: (context, state) {
                final training = state.extra as Training;
                return UpdateTrainingPage(training: training);
              },
            ),
          ],
        ),
        ShellRoute(
          pageBuilder: (context, state, child) => _TabPage(
            key: state.pageKey,
            child: loggerShellRouterBuilder(context, state, child),
          ),
          routes: [
            GoRoute(
              path: '/log',
              pageBuilder: _tab(const LoggerHome()),
              routes: [
                GoRoute(
                  path: '/new',
                  builder: (context, state) => const LoggerDetails(),
                ),
                GoRoute(
                  path: '/edit',
                  builder: (context, state) {
                    final log = state.extra as Log;
                    return LoggerDetails(logToEdit: log);
                  },
                ),
              ],
            ),
          ],
        ),
        GoRoute(path: '/goals', pageBuilder: _tab(const GoalsPage())),
      ],
    ),
    GoRoute(
      path: '/profile',
      builder: (context, state) => const ProfilePage(),
      routes: [
        // ponytail: outside the shell, so pushing from Profile cannot duplicate the shell's page keys.
        // The shell normally supplies Scaffold, app bar and padding, so this page supplies them too.
        // Nested so go() and deep links keep Profile below it for Back.
        GoRoute(
          path: 'goals',
          builder: (context, state) => Scaffold(
            appBar: AppBar(),
            body: const SafeArea(
              child: Padding(padding: EdgeInsets.all(16), child: GoalsPage()),
            ),
          ),
        ),
      ],
    ),
    // Full-screen pages: no shell app bar or bottom bar. '/goals/new' comes
    // before '/goals/:id' so "new" is not read as an id.
    GoRoute(
      path: '/goals/new',
      builder: (context, state) => const GoalFormPage(),
    ),
    GoRoute(
      path: '/goals/:id',
      builder: (context, state) => BlocProvider<GoalDetailCubit>(
        create: (context) => GoalDetailCubit(
          LogRepository(context.read<DatabaseCubit>().database!),
        ),
        child: GoalDetailPage(goalId: int.parse(state.pathParameters['id']!)),
      ),
      routes: [
        GoRoute(
          path: 'edit',
          builder: (context, state) => GoalFormPage(goal: state.extra as Goal),
        ),
      ],
    ),
  ],
);

get router => _router;
