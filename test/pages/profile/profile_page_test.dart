import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:file_picker/file_picker.dart';
import 'package:fitsanny/bloc/database/database_cubit.dart';
import 'package:fitsanny/bloc/settings/settings_cubit.dart';
import 'package:fitsanny/bloc/settings/settings_state.dart';
import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:fitsanny/pages/profile/profile_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _MockDatabaseCubit extends MockCubit<DatabaseState>
    implements DatabaseCubit {}

class _MockSettingsCubit extends MockCubit<SettingsState>
    implements SettingsCubit {}

/// Stands in for the platform folder picker. Subclassing keeps the
/// PlatformInterface token that `FilePicker.platform` verifies.
class _FakeFilePicker extends FilePicker {
  _FakeFilePicker(this.onGetDirectoryPath);

  final Future<String?> Function() onGetDirectoryPath;

  @override
  Future<String?> getDirectoryPath({
    String? dialogTitle,
    bool lockParentWindow = false,
    String? initialDirectory,
  }) => onGetDirectoryPath();
}

void main() {
  late Directory temporaryDirectory;
  late Directory exportDirectory;
  late String databasePath;
  late _MockDatabaseCubit databaseCubit;
  late _MockSettingsCubit settingsCubit;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'fitsanny_profile_test',
    );
    exportDirectory = Directory('${temporaryDirectory.path}/exports')
      ..createSync();
    databasePath = '${temporaryDirectory.path}/fitsanny.db';

    databaseCubit = _MockDatabaseCubit();
    when(() => databaseCubit.state).thenReturn(InitialDatabaseState());
    when(
      () => databaseCubit.databasePath,
    ).thenAnswer((_) async => databasePath);

    settingsCubit = _MockSettingsCubit();
    when(
      () => settingsCubit.state,
    ).thenReturn(const SettingsInitial(Locale('en')));
  });

  tearDown(() async {
    await temporaryDirectory.delete(recursive: true);
  });

  Future<void> createDatabase() async {
    final database = await openDatabase(databasePath, singleInstance: false);
    await database.execute('CREATE TABLE item(name TEXT)');
    await database.insert('item', {'name': 'exported'});
    await database.close();
  }

  Future<void> pumpProfilePage(WidgetTester tester) async {
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<DatabaseCubit>.value(value: databaseCubit),
          BlocProvider<SettingsCubit>.value(value: settingsCubit),
        ],
        child: MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('en')],
          home: const ProfilePage(),
        ),
      ),
    );
    await tester.pump();
  }

  /// Export does real file I/O (sqlite copy, file write), which does not
  /// complete under the fake clock, so poll with real time until a SnackBar
  /// appears.
  Future<void> tapExportAndWaitForSnackBar(WidgetTester tester) async {
    final l10n = AppLocalizations.of(tester.element(find.byType(ProfilePage)))!;
    await tester.tap(find.text(l10n.exportData));
    for (var i = 0; i < 200; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
      if (find.byType(SnackBar).evaluate().isNotEmpty) return;
    }
    fail('Export did not show a SnackBar');
  }

  testWidgets(
    'successful export writes a copy of the database and reports it',
    (tester) async {
      await tester.runAsync(createDatabase);
      FilePicker.platform = _FakeFilePicker(() async => exportDirectory.path);
      await pumpProfilePage(tester);

      await tapExportAndWaitForSnackBar(tester);

      final l10n = AppLocalizations.of(
        tester.element(find.byType(ProfilePage)),
      )!;
      expect(find.text(l10n.exportSaved), findsOneWidget);

      final exported = exportDirectory
          .listSync()
          .whereType<File>()
          .where((file) => file.path.endsWith('.db'))
          .toList();
      expect(exported, hasLength(1));
      expect(
        exported.single.uri.pathSegments.last,
        startsWith('fitsanny_export_'),
      );

      final rows = await tester.runAsync(() async {
        final database = await openReadOnlyDatabase(
          exported.single.path,
          singleInstance: false,
        );
        final result = await database.query('item');
        await database.close();
        return result;
      });
      expect(rows, [
        {'name': 'exported'},
      ]);
    },
  );

  testWidgets('failed export shows an error and writes nothing', (
    tester,
  ) async {
    await tester.runAsync(createDatabase);
    FilePicker.platform = _FakeFilePicker(
      () async => throw PlatformException(
        code: 'picker_failed',
        message: 'folder picker unavailable',
      ),
    );
    await pumpProfilePage(tester);

    await tapExportAndWaitForSnackBar(tester);

    final l10n = AppLocalizations.of(tester.element(find.byType(ProfilePage)))!;
    // The error wording is owned by FIT-18, so only assert that an error
    // SnackBar is shown instead of the success message.
    expect(find.text(l10n.exportSaved), findsNothing);
    final snackBar = tester.widget<SnackBar>(find.byType(SnackBar));
    final content = snackBar.content as Text;
    expect(content.data, isNotEmpty);
    expect(content.data, isNot(l10n.exportSaved));

    expect(exportDirectory.listSync(), isEmpty);
  });
}
