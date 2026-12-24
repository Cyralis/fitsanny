import 'package:fitsanny/bottom_bar.dart';
import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

Widget shellRouteBuilder(
  BuildContext context,
  GoRouterState state,
  Widget child,
) => Scaffold(
  appBar: AppBar(
    title: const Text('Fit Sanny'),
    actions: [
      IconButton(
        icon: const Icon(Icons.account_circle_outlined),
        tooltip: AppLocalizations.of(context)!.profileTitle,
        onPressed: () {
          HapticFeedback.selectionClick();
          context.push('/profile');
        },
      ),
    ],
  ),
  body: SafeArea(
    child: Padding(padding: const EdgeInsets.all(16.0), child: child),
  ),
  bottomNavigationBar: AppBottomBar(location: state.uri.path),
);
