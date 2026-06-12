import 'package:flutter/material.dart';
import 'package:mocktail/mocktail.dart';
import 'package:profexcellent/core/providers/theme_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/live_courses/providers/live_course_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/abonnements_scolaires_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/categories_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/centre_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/depenses_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/enseignants_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/etudiants_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/export_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/formation_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/groupes_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/notification_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/pack_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/paie_enseignant_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/paiements_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/presences_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/rapports_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/rappel_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/seances_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/statistiques_v2_provider.dart';
import 'package:profexcellent/features/student/controllers/etudiant_v2_provider.dart';
import 'package:profexcellent/features/teacher/prof_v2/providers/prof_v2_provider.dart';
import 'package:profexcellent/features/admin/super_admin/lms/providers/lms_admin_provider.dart';
import 'package:profexcellent/locator.dart';

class _MockProfV2 extends Mock implements ProfV2Provider {}

class _MockEtudiantV2 extends Mock implements EtudiantV2Provider {}

class _MockLiveCourse extends Mock implements LiveCourseProvider {}

class _MockEtudiantsV2 extends Mock implements EtudiantsV2Provider {}

class _MockEnseignantsV2 extends Mock implements EnseignantsV2Provider {}

class _MockGroupesV2 extends Mock implements GroupesV2Provider {}

class _MockPaiementsV2 extends Mock implements PaiementsV2Provider {}

class _MockPaieEnsV2 extends Mock implements PaieEnseignantV2Provider {}

class _MockAbonnementsV2 extends Mock implements AbonnementsScolairesV2Provider {}

class _MockSeancesV2 extends Mock implements SeancesV2Provider {}

class _MockPresencesV2 extends Mock implements PresencesV2Provider {}

class _MockDepensesV2 extends Mock implements DepensesV2Provider {}

class _MockRapportsV2 extends Mock implements RapportsV2Provider {}

class _MockStatsV2 extends Mock implements StatistiquesV2Provider {}

class _MockFormationV2 extends Mock implements FormationV2Provider {}

class _MockCategoriesV2 extends Mock implements CategoriesV2Provider {}

class _MockPackV2 extends Mock implements PackV2Provider {}

class _MockNotificationV2 extends Mock implements NotificationV2Provider {}

class _MockCentreV2 extends Mock implements CentreV2Provider {}

class _MockExportV2 extends Mock implements ExportV2Provider {}

class _MockRappelV2 extends Mock implements RappelV2Provider {}

class _MockAdminTheme extends Mock implements AdminThemeProvider {}

void registerProfExcellentMissingTestProviders() {
  locator.registerSingleton<LmsAdminProvider>(LmsAdminProvider());

  final profV2 = _MockProfV2();
  when(() => profV2.loading).thenReturn(false);
  when(() => profV2.dashboard).thenReturn(null);
  when(() => profV2.etudiants).thenReturn([]);
  when(() => profV2.groupes).thenReturn([]);
  when(() => profV2.seances).thenReturn([]);
  when(() => profV2.error).thenReturn(null);
  locator.registerSingleton<ProfV2Provider>(profV2);

  locator.registerSingleton<EtudiantV2Provider>(_MockEtudiantV2());

  locator.registerSingleton<LiveCourseProvider>(_MockLiveCourse());

  locator.registerSingleton<EtudiantsV2Provider>(_MockEtudiantsV2());
  locator.registerSingleton<EnseignantsV2Provider>(_MockEnseignantsV2());
  locator.registerSingleton<GroupesV2Provider>(_MockGroupesV2());
  locator.registerSingleton<PaiementsV2Provider>(_MockPaiementsV2());
  locator.registerSingleton<PaieEnseignantV2Provider>(_MockPaieEnsV2());
  locator.registerSingleton<AbonnementsScolairesV2Provider>(_MockAbonnementsV2());
  locator.registerSingleton<SeancesV2Provider>(_MockSeancesV2());
  locator.registerSingleton<PresencesV2Provider>(_MockPresencesV2());
  locator.registerSingleton<DepensesV2Provider>(_MockDepensesV2());
  locator.registerSingleton<RapportsV2Provider>(_MockRapportsV2());
  locator.registerSingleton<StatistiquesV2Provider>(_MockStatsV2());
  locator.registerSingleton<FormationV2Provider>(_MockFormationV2());
  locator.registerSingleton<CategoriesV2Provider>(_MockCategoriesV2());
  locator.registerSingleton<PackV2Provider>(_MockPackV2());
  locator.registerSingleton<NotificationV2Provider>(_MockNotificationV2());
  locator.registerSingleton<CentreV2Provider>(_MockCentreV2());
  locator.registerSingleton<ExportV2Provider>(_MockExportV2());
  locator.registerSingleton<RappelV2Provider>(_MockRappelV2());

  final adminTheme = _MockAdminTheme();
  when(() => adminTheme.mode).thenReturn(ThemeMode.light);
  locator.registerSingleton<AdminThemeProvider>(adminTheme);
}
