import 'package:fitsanny/bloc/database/database_cubit.dart';
import 'package:fitsanny/bloc/settings/settings_cubit.dart';
import 'package:fitsanny/bloc/settings/settings_state.dart';
import 'package:fitsanny/components/app_dropdown.dart';
import 'package:fitsanny/components/list_card.dart';
import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:fitsanny/services/file_service.dart';
import 'package:fitsanny/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool _exporting = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.profileTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          ListCard(
            children: [
              ListTile(
                leading: const Icon(Icons.flag_outlined),
                title: Text(l10n.profileGoalsLabel),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  HapticFeedback.selectionClick();
                  context.push('/profile/goals');
                },
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            l10n.settingsTitle,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: AppSpacing.sm),
          ListCard(
            children: [
              BlocBuilder<SettingsCubit, SettingsState>(
                builder: (context, state) => ListTile(
                  title: Text(l10n.languageLabel),
                  trailing: Semantics(
                    label: l10n.languageLabel,
                    child: AppDropdown<String>(
                      borderless: true,
                      value: state.locale.languageCode,
                      items: const {
                        'en': 'English',
                        'de': 'Deutsch',
                        'it': 'Italiano',
                      },
                      onChanged: (code) {
                        if (code != null) {
                          context.read<SettingsCubit>().changeLanguage(
                            Locale(code),
                          );
                        }
                      },
                    ),
                  ),
                ),
              ),
              ListTile(
                title: Text(l10n.exportData),
                subtitle: Text(l10n.exportDataHint),
                enabled: !_exporting,
                trailing: _exporting
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.download),
                onTap: _exporting
                    ? null
                    : () {
                        HapticFeedback.selectionClick();
                        _exportDatabase(context);
                      },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _exportDatabase(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context)!;
    setState(() => _exporting = true);
    try {
      final databaseCubit = context.read<DatabaseCubit>();
      final databasePath = await databaseCubit.databasePath;
      final fileService = FileService();
      final saved = await fileService.saveFile(
        'fitsanny_export_${DateTime.now().millisecondsSinceEpoch}.db',
        await fileService.readDatabase(
          databasePath,
          database: databaseCubit.database,
        ),
      );
      if (saved) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.exportSaved)));
      }
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.exportFailed)));
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }
}
