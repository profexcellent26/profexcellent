import 'package:easy_localization/easy_localization.dart';

/// Resolves the top-bar title for `/admin/*` routes (localization keys).
String adminShellTitleKeyForPath(String path) {
  final p = path.split('?').first;
  if (p == '/admin/dashboard') return 'admin_ui.shell.dashboard';
  if (p == '/admin/etudiants' || p == '/admin/etudiants/') {
    return 'admin_ui.shell.etudiants';
  }
  if (p.startsWith('/admin/etudiants/new')) {
    return 'admin_ui.shell.etudiant_new';
  }
  if (p.startsWith('/admin/etudiants/partis')) {
    return 'admin_ui.shell.etudiants_partis';
  }
  if (p.startsWith('/admin/etudiants/presences')) {
    return 'admin_ui.shell.etudiants_presence';
  }
  if (RegExp(r'^/admin/etudiants/\d+/edit$').hasMatch(p)) {
    return 'admin_ui.shell.etudiant_edit';
  }
  if (RegExp(r'^/admin/etudiants/\d+$').hasMatch(p)) {
    return 'admin_ui.shell.etudiant_detail';
  }
  if (p.startsWith('/admin/enseignants')) {
    if (p.contains('/new')) return 'admin_ui.shell.enseignant_new';
    if (RegExp(r'/enseignants/\d+$').hasMatch(p)) {
      return 'admin_ui.shell.enseignant_detail';
    }
    return 'admin_ui.shell.enseignants';
  }
  if (p.startsWith('/admin/niveaux-scolaires')) {
    return 'admin_ui.shell.niveaux_scolaires';
  }
  if (p.startsWith('/admin/matieres/import')) {
    return 'matieres.import.title';
  }
  if (p.startsWith('/admin/matieres')) {
    return 'admin_ui.shell.matieres_referentiel';
  }
  if (p.startsWith('/admin/groupes')) {
    if (p.contains('/new')) return 'admin_ui.shell.groupe_new';
    return 'admin_ui.shell.groupes';
  }
  if (p.startsWith('/admin/paiements')) {
    if (p.contains('/new')) return 'admin_ui.shell.paiement_etudiant';
    return 'admin_ui.shell.paiements';
  }
  if (p.startsWith('/admin/abonnements')) {
    return 'admin_ui.shell.abonnements';
  }
  if (p.startsWith('/admin/frais')) {
    return 'admin_ui.shell.frais';
  }
  if (p.startsWith('/admin/seances')) {
    if (p.contains('/new')) return 'admin_ui.shell.seance_new';
    return 'admin_ui.shell.seances';
  }
  if (p.startsWith('/admin/emploi-du-temps')) {
    return 'admin_ui.shell.emploi';
  }
  if (p.startsWith('/admin/presences')) {
    if (p.contains('/marquer')) return 'admin_ui.shell.presence_marquer';
    if (p.contains('/rapport')) return 'admin_ui.shell.presence_rapport';
    return 'admin_ui.shell.presences';
  }
  if (p.startsWith('/admin/depenses')) {
    if (p.contains('/new')) return 'admin_ui.shell.depense_new';
    return 'admin_ui.shell.depenses';
  }
  if (p.startsWith('/admin/rapports')) return 'admin_ui.shell.rapports';
  if (p.startsWith('/admin/formations/categories')) {
    if (p.contains('/new')) return 'admin_ui.shell.categorie_new';
    if (RegExp(r'/categories/\d+/edit').hasMatch(p)) {
      return 'admin_ui.shell.categorie_edit';
    }
    return 'admin_ui.shell.categories';
  }
  if (p.startsWith('/admin/formations')) {
    if (p.contains('/new')) return 'admin_ui.shell.formation_new';
    if (RegExp(r'/formations/\d+$').hasMatch(p)) {
      return 'admin_ui.shell.formation_edit';
    }
    return 'admin_ui.shell.formations';
  }
  if (p.startsWith('/admin/packs')) {
    if (p.contains('/new')) return 'admin_ui.shell.pack_new';
    if (p.endsWith('/edit')) return 'admin_ui.shell.pack_edit';
    if (RegExp(r'^/admin/packs/\d+$').hasMatch(p)) {
      return 'admin_ui.shell.pack_detail';
    }
    return 'admin_ui.shell.plans_list';
  }
  if (p.startsWith('/admin/notifications')) {
    return 'admin_ui.shell.notifications';
  }
  if (p.startsWith('/admin/support')) return 'admin_ui.shell.support';
  if (p.startsWith('/admin/settings')) return 'admin_ui.shell.settings';
  if (p.startsWith('/admin/parametres/langues')) {
    return 'admin_ui.shell.languages';
  }
  if (p.startsWith('/admin/rappels')) return 'admin_ui.shell.rappels';
  if (p.startsWith('/admin/parametres/app')) {
    return 'admin_ui.shell.parametres_app';
  }
  if (p.startsWith('/admin/parametres')) return 'admin_ui.shell.parametres';
  return 'admin_ui.shell.admin';
}

String adminShellTitleForPath(String path) =>
    adminShellTitleKeyForPath(path).tr();
