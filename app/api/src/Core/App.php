<?php

declare(strict_types=1);

namespace ProfExcellent\Core;

use ProfExcellent\Controllers\AuthController;
use ProfExcellent\Controllers\AuthV2Controller;
use ProfExcellent\Controllers\ClassController;
use ProfExcellent\Controllers\MatiereController;
use ProfExcellent\Controllers\NiveauController;
use ProfExcellent\Controllers\V2\EnseignantController as V2EnseignantController;
use ProfExcellent\Controllers\V2\UploadController as V2UploadController;
use ProfExcellent\Controllers\V2\FormationController as V2FormationController;
use ProfExcellent\Controllers\V2\FormationCategoryController as V2FormationCategoryController;
use ProfExcellent\Controllers\V2\DepenseController as V2DepenseController;
use ProfExcellent\Controllers\V2\EtudiantController as V2EtudiantController;
use ProfExcellent\Controllers\V2\GroupeController as V2GroupeController;
use ProfExcellent\Controllers\V2\NotificationController as V2NotificationController;
use ProfExcellent\Controllers\V2\PaiementController as V2PaiementController;
use ProfExcellent\Controllers\V2\PaieEnseignantController as V2PaieEnseignantController;
use ProfExcellent\Controllers\V2\PackController as V2PackController;
use ProfExcellent\Controllers\V2\PortalController as V2PortalController;
use ProfExcellent\Controllers\V2\PresenceController as V2PresenceController;
use ProfExcellent\Controllers\V2\RapportController as V2RapportController;
use ProfExcellent\Controllers\V2\SeanceController as V2SeanceController;
use ProfExcellent\Controllers\V2\StatistiquesController as V2StatistiquesController;
use ProfExcellent\Controllers\V2\CentreController as V2CentreController;
use ProfExcellent\Controllers\V2\AbonnementScolaireController as V2AbonnementScolaireController;
use ProfExcellent\Controllers\V2\ExportController as V2ExportController;
use ProfExcellent\Controllers\V2\RappelController as V2RappelController;
use ProfExcellent\Controllers\V2\LiveCourseController as V2LiveCourseController;
use ProfExcellent\Controllers\V2\LiveViewersController as V2LiveViewersController;
use ProfExcellent\Controllers\V2\LiveRecordingController as V2LiveRecordingController;
use ProfExcellent\Controllers\V2\InternalLiveMaintenanceController as V2InternalLiveMaintenanceController;
use ProfExcellent\Controllers\SchoolController;
use ProfExcellent\Controllers\SubscriptionController;
use ProfExcellent\Controllers\SuperAdminController;
use ProfExcellent\Controllers\StudentController;
use ProfExcellent\Controllers\TeacherDocumentsController;
use ProfExcellent\Controllers\TeacherPanelController;
use ProfExcellent\Controllers\StudentParentPanelController;
use ProfExcellent\Controllers\SitePagesController;

final class App
{
    public function __construct(
        private readonly string $root
    ) {
    }

    public function run(): void
    {
        $request = Request::fromGlobals();
        Response::setRequestId($request->requestId);
        $router = new Router();

        $site = new SitePagesController($this->root);

        // Public website (profexcellent.net root)
        $router->get('/', [$site, 'home']);
        $router->get('/privacy-policy', [$site, 'privacyPolicy']);
        $router->get('/delete-account', [$site, 'deleteAccount']);

        $auth = new AuthController();
        $students = new StudentController();
        $classes = new ClassController();
        $sub = new SubscriptionController();
        $sa = new SuperAdminController();
        $school = new SchoolController();
        $authV2 = new AuthV2Controller();
        $niveaux = new NiveauController();
        $matieres = new MatiereController();
        $etudiantsV2 = new V2EtudiantController();
        $enseignantsV2 = new V2EnseignantController();
        $uploadV2 = new V2UploadController();
        $groupesV2 = new V2GroupeController();
        $paiementsV2 = new V2PaiementController();
        $paiesEnsV2 = new V2PaieEnseignantController();
        $seancesV2 = new V2SeanceController();
        $presencesV2 = new V2PresenceController();
        $depensesV2 = new V2DepenseController();
        $rapportsV2 = new V2RapportController();
        $statsV2 = new V2StatistiquesController();
        $portalV2 = new V2PortalController();
        $formationsV2 = new V2FormationController();
        $formationCategoriesV2 = new V2FormationCategoryController();
        $packsV2 = new V2PackController();
        $notificationsV2 = new V2NotificationController();
        $centreV2 = new V2CentreController();
        $aboScolairesV2 = new V2AbonnementScolaireController();
        $exportV2 = new V2ExportController();
        $rappelV2 = new V2RappelController();
        $liveCoursesV2 = new V2LiveCourseController();
        $liveViewersV2 = new V2LiveViewersController();
        $liveRecordingV2 = new V2LiveRecordingController();
        $internalLiveMaintenanceV2 = new V2InternalLiveMaintenanceController();
        $teacherPanel = new TeacherPanelController();
        $teacherDocuments = new TeacherDocumentsController();
        $studentParentPanel = new StudentParentPanelController();

        // Public auth
        $router->post('/api/auth/login', [$auth, 'login']);
        $router->post('/api/auth/register', [$auth, 'register']);
        $router->post('/api/auth/refresh', [$auth, 'refresh']);
        $router->post('/api/auth/forgot-password', [$auth, 'forgotPassword']);
        $router->post('/api/auth/verify-otp', [$auth, 'verifyOtp']);
        $router->post('/api/auth/social/{provider}', [$auth, 'social']);

        // v2 auth (roles: admin/prof/etudiant)
        $router->post('/api/v2/auth/login', [$authV2, 'login']);
        $router->post('/api/v2/auth/register', [$authV2, 'register']);
        $router->post('/api/v2/auth/refresh', [$authV2, 'refresh']);

        // v2 Moroccan school levels
        $router->get('/api/v2/niveaux', [$niveaux, 'index'], ['jwt']);
        $router->post('/api/v2/niveaux/seed-morocco', [$niveaux, 'seedMorocco'], ['jwt', 'role:admin']);
        $router->post('/api/v2/niveaux', [$niveaux, 'store'], ['jwt', 'role:admin']);
        $router->put('/api/v2/niveaux/{id}', [$niveaux, 'update'], ['jwt', 'role:admin']);
        $router->delete('/api/v2/niveaux/{id}', [$niveaux, 'destroy'], ['jwt', 'role:admin']);

        // v2 subjects
        $router->get('/api/v2/matieres', [$matieres, 'index'], ['jwt']);
        $router->get('/api/v2/matieres/{id}', [$matieres, 'show'], ['jwt']);
        $router->post('/api/v2/matieres', [$matieres, 'store'], ['jwt', 'role:admin']);
        $router->put('/api/v2/matieres/{id}', [$matieres, 'update'], ['jwt', 'role:admin']);
        $router->delete('/api/v2/matieres/{id}', [$matieres, 'destroy'], ['jwt', 'role:admin']);

        $router->post('/api/v2/uploads/profile-photo', [$uploadV2, 'profilePhoto'], ['jwt', 'role:admin']);
        $router->post('/api/v2/uploads/category-icon', [$uploadV2, 'categoryIcon'], ['jwt', 'role:admin']);

        // v2 etudiants
        $router->get('/api/v2/etudiants', [$etudiantsV2, 'index'], ['jwt', 'role:admin,prof']);
        $router->post('/api/v2/etudiants', [$etudiantsV2, 'store'], ['jwt', 'role:admin,prof']);
        $router->get('/api/v2/etudiants/partis', [$etudiantsV2, 'partis'], ['jwt', 'role:admin,prof']);
        $router->get('/api/v2/etudiants/{id}', [$etudiantsV2, 'show'], ['jwt', 'role:admin,prof']);
        $router->put('/api/v2/etudiants/{id}', [$etudiantsV2, 'update'], ['jwt', 'role:admin,prof']);
        $router->delete('/api/v2/etudiants/{id}', [$etudiantsV2, 'destroy'], ['jwt', 'role:admin']);
        $router->get('/api/v2/etudiants/{id}/paiements', [$etudiantsV2, 'paiements'], ['jwt', 'role:admin,prof']);
        $router->get('/api/v2/etudiants/{id}/presences', [$etudiantsV2, 'presences'], ['jwt', 'role:admin,prof']);
        $router->get('/api/v2/etudiants/{id}/rapport', [$etudiantsV2, 'rapport'], ['jwt', 'role:admin,prof']);
        $router->put('/api/v2/etudiants/{id}/marquer-parti', [$etudiantsV2, 'marquerParti'], ['jwt', 'role:admin,prof']);
        $router->put('/api/v2/etudiants/{id}/reactiver', [$etudiantsV2, 'reactiver'], ['jwt', 'role:admin']);

        // v2 enseignants (sub-routes before /enseignants/{id})
        $router->get('/api/v2/enseignants', [$enseignantsV2, 'index'], ['jwt', 'role:admin,prof']);
        $router->get('/api/v2/enseignants/{id}/planning', [$enseignantsV2, 'planning'], ['jwt', 'role:admin,prof']);
        $router->get('/api/v2/enseignants/{id}/etudiants', [$enseignantsV2, 'etudiants'], ['jwt', 'role:admin,prof']);
        $router->get('/api/v2/enseignants/{id}', [$enseignantsV2, 'show'], ['jwt', 'role:admin,prof']);
        $router->post('/api/v2/enseignants', [$enseignantsV2, 'store'], ['jwt', 'role:admin']);
        $router->put('/api/v2/enseignants/{id}', [$enseignantsV2, 'update'], ['jwt', 'role:admin']);
        $router->delete('/api/v2/enseignants/{id}', [$enseignantsV2, 'destroy'], ['jwt', 'role:admin']);
        $router->post('/api/v2/enseignants/{id}/matieres', [$enseignantsV2, 'assignMatieres'], ['jwt', 'role:admin']);
        $router->delete('/api/v2/enseignants/{id}/matieres/{matiere_id}', [$enseignantsV2, 'removeMatiere'], ['jwt', 'role:admin']);

        // v2 groupes
        $router->get('/api/v2/groupes', [$groupesV2, 'index'], ['jwt', 'role:admin,prof']);
        $router->get('/api/v2/groupes/{id}', [$groupesV2, 'show'], ['jwt', 'role:admin,prof']);
        $router->post('/api/v2/groupes', [$groupesV2, 'store'], ['jwt', 'role:admin']);
        $router->put('/api/v2/groupes/{id}', [$groupesV2, 'update'], ['jwt', 'role:admin']);
        $router->delete('/api/v2/groupes/{id}', [$groupesV2, 'destroy'], ['jwt', 'role:admin']);
        $router->get('/api/v2/groupes/{id}/etudiants', [$groupesV2, 'etudiants'], ['jwt', 'role:admin,prof']);
        $router->post('/api/v2/groupes/{id}/etudiants', [$groupesV2, 'addEtudiant'], ['jwt', 'role:admin']);
        $router->delete('/api/v2/groupes/{id}/etudiants/{etudiant_id}', [$groupesV2, 'removeEtudiant'], ['jwt', 'role:admin']);

        // v2 paiements
        $router->get('/api/v2/paiements', [$paiementsV2, 'index'], ['jwt', 'role:admin,prof']);
        $router->post('/api/v2/paiements', [$paiementsV2, 'store'], ['jwt', 'role:admin']);
        $router->put('/api/v2/paiements/{id}', [$paiementsV2, 'update'], ['jwt', 'role:admin']);
        $router->get('/api/v2/paiements/etudiant/{id}', [$paiementsV2, 'etudiant'], ['jwt', 'role:admin,prof']);
        $router->get('/api/v2/paiements/mois/{mois}/{annee}', [$paiementsV2, 'mois'], ['jwt', 'role:admin,prof']);
        $router->get('/api/v2/paiements/rapport/mensuel', [$paiementsV2, 'rapportMensuel'], ['jwt', 'role:admin,prof']);
        $router->get('/api/v2/paiements/{id}/recu/pdf', [$paiementsV2, 'recuPdf'], ['jwt', 'role:admin,prof']);
        $router->get('/api/v2/paiements/{id}', [$paiementsV2, 'show'], ['jwt', 'role:admin,prof']);

        // v2 paie enseignants (gestion de la paie)
        $router->get('/api/v2/paies-enseignants/rapport/mensuel', [$paiesEnsV2, 'rapportMensuel'], ['jwt', 'role:admin,prof']);
        $router->post('/api/v2/paies-enseignants/generer', [$paiesEnsV2, 'generer'], ['jwt', 'role:admin']);
        $router->post('/api/v2/paies-enseignants/generer-masse', [$paiesEnsV2, 'genererMasse'], ['jwt', 'role:admin']);
        $router->put('/api/v2/paies-enseignants/{id}', [$paiesEnsV2, 'update'], ['jwt', 'role:admin']);

        // v2 seances
        $router->get('/api/v2/seances', [$seancesV2, 'index'], ['jwt', 'role:admin,prof']);
        $router->post('/api/v2/seances', [$seancesV2, 'store'], ['jwt', 'role:admin,prof']);
        $router->get('/api/v2/seances/planning', [$seancesV2, 'planning'], ['jwt', 'role:admin,prof']);
        $router->get('/api/v2/seances/enseignant/{id}', [$seancesV2, 'enseignant'], ['jwt', 'role:admin,prof']);
        $router->get('/api/v2/seances/groupe/{id}', [$seancesV2, 'groupe'], ['jwt', 'role:admin,prof']);
        $router->get('/api/v2/seances/{id}', [$seancesV2, 'show'], ['jwt', 'role:admin,prof']);
        $router->put('/api/v2/seances/{id}', [$seancesV2, 'update'], ['jwt', 'role:admin,prof']);
        $router->delete('/api/v2/seances/{id}', [$seancesV2, 'destroy'], ['jwt', 'role:admin']);

        // v2 presences
        $router->post('/api/v2/presences/marquer', [$presencesV2, 'marquer'], ['jwt', 'role:admin,prof']);
        $router->get('/api/v2/presences/seance/{id}', [$presencesV2, 'seance'], ['jwt', 'role:admin,prof']);
        $router->get('/api/v2/presences/etudiant/{id}', [$presencesV2, 'etudiant'], ['jwt', 'role:admin,prof']);
        $router->get('/api/v2/presences/rapport', [$presencesV2, 'rapport'], ['jwt', 'role:admin,prof']);
        $router->get('/api/v2/presences/jour', [$presencesV2, 'jour'], ['jwt', 'role:admin,prof']);
        $router->post('/api/v2/presences/jour', [$presencesV2, 'marquerJour'], ['jwt', 'role:admin,prof']);

        // v2 depenses (literal paths before /depenses/{id})
        $router->get('/api/v2/depenses', [$depensesV2, 'index'], ['jwt', 'role:admin']);
        $router->get('/api/v2/depenses/dashboard', [$depensesV2, 'dashboard'], ['jwt', 'role:admin']);
        $router->get('/api/v2/depenses/pdf', [$exportV2, 'depensesPdf'], ['jwt', 'role:admin']);
        $router->get('/api/v2/depenses/rapport', [$depensesV2, 'rapport'], ['jwt', 'role:admin']);
        $router->get('/api/v2/depenses/rapport/historique', [$depensesV2, 'rapportHistorique'], ['jwt', 'role:admin']);
        $router->post('/api/v2/depenses', [$depensesV2, 'store'], ['jwt', 'role:admin']);
        $router->get('/api/v2/depenses/{id}', [$depensesV2, 'show'], ['jwt', 'role:admin']);
        $router->put('/api/v2/depenses/{id}', [$depensesV2, 'update'], ['jwt', 'role:admin']);
        $router->delete('/api/v2/depenses/{id}', [$depensesV2, 'destroy'], ['jwt', 'role:admin']);

        // v2 rapports
        $router->get('/api/v2/rapports/etudiant/{id}', [$rapportsV2, 'listEtudiant'], ['jwt', 'role:admin,prof']);
        $router->post('/api/v2/rapports/etudiant/{id}', [$rapportsV2, 'createEtudiant'], ['jwt', 'role:admin,prof']);
        $router->get('/api/v2/rapports/etudiant/{id}/pdf', [$rapportsV2, 'pdfEtudiant'], ['jwt', 'role:admin,prof']);
        $router->put('/api/v2/rapports/{id}', [$rapportsV2, 'update'], ['jwt', 'role:admin,prof']);
        $router->post('/api/v2/rapports/{id}/envoyer', [$rapportsV2, 'envoyer'], ['jwt', 'role:admin,prof']);

        // v2 stats
        $router->get('/api/v2/stats/admin/dashboard', [$statsV2, 'adminDashboard'], ['jwt', 'role:admin']);
        $router->get('/api/v2/stats/prof/dashboard', [$statsV2, 'profDashboard'], ['jwt', 'role:admin,prof']);

        // v2 prof portal
        $router->get('/api/v2/prof/mes-etudiants', [$portalV2, 'profMesEtudiants'], ['jwt', 'role:prof']);
        $router->get('/api/v2/prof/mes-seances', [$portalV2, 'profMesSeances'], ['jwt', 'role:prof']);
        $router->post('/api/v2/prof/seances/{id}/statut', [$portalV2, 'profSetSeanceStatut'], ['jwt', 'role:prof']);
        $router->get('/api/v2/prof/mes-groupes', [$portalV2, 'profMesGroupes'], ['jwt', 'role:prof']);
        $router->get('/api/v2/prof/planning', [$portalV2, 'profPlanning'], ['jwt', 'role:prof']);

        // v2 etudiant portal
        $router->get('/api/v2/etudiant/mon-profil', [$portalV2, 'etudiantMonProfil'], ['jwt', 'role:etudiant']);
        $router->get('/api/v2/etudiant/mes-seances', [$portalV2, 'etudiantMesSeances'], ['jwt', 'role:etudiant']);
        $router->get('/api/v2/etudiant/mes-paiements', [$portalV2, 'etudiantMesPaiements'], ['jwt', 'role:etudiant']);
        $router->get('/api/v2/etudiant/mes-presences', [$portalV2, 'etudiantMesPresences'], ['jwt', 'role:etudiant']);
        $router->get('/api/v2/etudiant/mes-rapports', [$portalV2, 'etudiantMesRapports'], ['jwt', 'role:etudiant']);
        $router->get('/api/v2/etudiant/mes-formations', [$portalV2, 'etudiantMesFormations'], ['jwt', 'role:etudiant']);
        $router->get('/api/v2/etudiant/notifications', [$portalV2, 'etudiantNotifications'], ['jwt', 'role:etudiant']);

        // v2 formations
        $router->get('/api/v2/formations', [$formationsV2, 'index'], ['jwt']);
        $router->get('/api/v2/formations/{id}', [$formationsV2, 'show'], ['jwt']);
        $router->post('/api/v2/formations', [$formationsV2, 'store'], ['jwt', 'role:admin,prof']);
        $router->put('/api/v2/formations/{id}', [$formationsV2, 'update'], ['jwt', 'role:admin,prof']);
        $router->delete('/api/v2/formations/{id}', [$formationsV2, 'destroy'], ['jwt', 'role:admin']);
        $router->post('/api/v2/formations/{id}/publier', [$formationsV2, 'publier'], ['jwt', 'role:admin']);
        $router->post('/api/v2/formations/{id}/archiver', [$formationsV2, 'archiver'], ['jwt', 'role:admin']);
        $router->get('/api/v2/formations/{id}/etudiants', [$formationsV2, 'etudiants'], ['jwt', 'role:admin,prof']);
        $router->post('/api/v2/formations/{id}/inscrire', [$formationsV2, 'inscrire'], ['jwt', 'role:admin,prof']);

        // v2 formation categories (centre admin)
        $router->get('/api/v2/formation-categories', [$formationCategoriesV2, 'index'], ['jwt', 'role:admin,prof']);
        $router->get('/api/v2/formation-categories/{id}', [$formationCategoriesV2, 'show'], ['jwt', 'role:admin,prof']);
        $router->post('/api/v2/formation-categories', [$formationCategoriesV2, 'store'], ['jwt', 'role:admin']);
        $router->put('/api/v2/formation-categories/{id}', [$formationCategoriesV2, 'update'], ['jwt', 'role:admin']);
        $router->delete('/api/v2/formation-categories/{id}', [$formationCategoriesV2, 'destroy'], ['jwt', 'role:admin']);
        $router->post('/api/v2/formation-categories/{id}/move-up', [$formationCategoriesV2, 'moveUp'], ['jwt', 'role:admin']);
        $router->post('/api/v2/formation-categories/{id}/move-down', [$formationCategoriesV2, 'moveDown'], ['jwt', 'role:admin']);

        // v2 packs (specific paths before /packs/{id})
        $router->get('/api/v2/packs/settings/base', [$packsV2, 'getSettingsBase'], ['jwt', 'role:admin']);
        $router->put('/api/v2/packs/settings/base', [$packsV2, 'updateSettingsBase'], ['jwt', 'role:admin']);
        $router->get('/api/v2/packs/trash/stats', [$packsV2, 'trashStats'], ['jwt', 'role:admin']);
        $router->get('/api/v2/packs', [$packsV2, 'index'], ['jwt']);
        $router->get('/api/v2/packs/niveau/{groupe}', [$packsV2, 'niveau'], ['jwt']);
        $router->post('/api/v2/packs/{id}/restore', [$packsV2, 'restore'], ['jwt', 'role:admin']);
        $router->get('/api/v2/packs/{id}', [$packsV2, 'show'], ['jwt']);
        $router->post('/api/v2/packs', [$packsV2, 'store'], ['jwt', 'role:admin']);
        $router->put('/api/v2/packs/{id}', [$packsV2, 'update'], ['jwt', 'role:admin']);
        $router->delete('/api/v2/packs/{id}', [$packsV2, 'destroy'], ['jwt', 'role:admin']);
        $router->post('/api/v2/packs/{id}/assigner', [$packsV2, 'assigner'], ['jwt', 'role:admin,prof']);
        $router->get('/api/v2/etudiant/mes-packs', [$packsV2, 'mesPacks'], ['jwt', 'role:etudiant']);
        $router->post('/api/v2/packs/{id}/reserver', [$packsV2, 'reserver'], ['jwt', 'role:etudiant']);

        // v2 notifications
        $router->get('/api/v2/notifications', [$notificationsV2, 'index'], ['jwt']);
        $router->put('/api/v2/notifications/{id}/lu', [$notificationsV2, 'lu'], ['jwt']);
        $router->put('/api/v2/notifications/lire-tout', [$notificationsV2, 'lireTout'], ['jwt']);
        $router->get('/api/v2/notifications/count', [$notificationsV2, 'count'], ['jwt']);
        $router->post('/api/v2/notifications/envoyer', [$notificationsV2, 'envoyer'], ['jwt', 'role:admin']);

        // v2 centre
        $router->get('/api/v2/centre', [$centreV2, 'get'], ['jwt']);
        $router->put('/api/v2/centre', [$centreV2, 'update'], ['jwt', 'role:admin']);
        $router->post('/api/v2/centre/logo', [$centreV2, 'logo'], ['jwt', 'role:admin']);
        $router->get('/api/v2/centre/parametres', [$centreV2, 'parametres'], ['jwt', 'role:admin']);
        $router->put('/api/v2/centre/parametres', [$centreV2, 'updateParametres'], ['jwt', 'role:admin']);

        // v2 abonnements scolaires (frais / étudiant — centre)
        $router->get('/api/v2/abonnements-scolaires/trash', [$aboScolairesV2, 'trash'], ['jwt', 'role:admin,prof']);
        $router->get('/api/v2/abonnements-scolaires', [$aboScolairesV2, 'index'], ['jwt', 'role:admin,prof']);
        $router->post('/api/v2/abonnements-scolaires', [$aboScolairesV2, 'store'], ['jwt', 'role:admin']);
        $router->put('/api/v2/abonnements-scolaires/{id}', [$aboScolairesV2, 'update'], ['jwt', 'role:admin']);
        $router->delete('/api/v2/abonnements-scolaires/{id}', [$aboScolairesV2, 'destroy'], ['jwt', 'role:admin']);
        $router->post('/api/v2/abonnements-scolaires/{id}/restore', [$aboScolairesV2, 'restore'], ['jwt', 'role:admin']);

        // v2 exports
        $router->get('/api/v2/export/etudiants/pdf', [$exportV2, 'etudiantsPdf'], ['jwt', 'role:admin,prof']);
        $router->get('/api/v2/export/etudiants/excel', [$exportV2, 'etudiantsExcel'], ['jwt', 'role:admin,prof']);
        $router->get('/api/v2/export/paiements/pdf', [$exportV2, 'paiementsPdf'], ['jwt', 'role:admin,prof']);
        $router->get('/api/v2/export/paiements/excel', [$exportV2, 'paiementsExcel'], ['jwt', 'role:admin,prof']);
        $router->get('/api/v2/export/presences/pdf', [$exportV2, 'presencesPdf'], ['jwt', 'role:admin,prof']);
        $router->get('/api/v2/export/presences/excel', [$exportV2, 'presencesExcel'], ['jwt', 'role:admin,prof']);
        $router->get('/api/v2/export/depenses/pdf', [$exportV2, 'depensesPdf'], ['jwt', 'role:admin']);
        $router->get('/api/v2/export/rapport-general/pdf', [$exportV2, 'rapportGeneralPdf'], ['jwt', 'role:admin']);

        // v2 rappels
        $router->post('/api/v2/rappels/paiements', [$rappelV2, 'paiements'], ['jwt', 'role:admin']);
        $router->post('/api/v2/rappels/absences', [$rappelV2, 'absences'], ['jwt', 'role:admin']);
        $router->get('/api/v2/rappels/historique', [$rappelV2, 'historique'], ['jwt', 'role:admin']);

        // v2 live courses (self-hosted HLS) — list paths before /{id}
        $router->get('/api/live/verify-stream', [$liveCoursesV2, 'verifyStream'], ['rate_limit:verify_stream']);
        $router->get('/api/v2/live-courses/auto-update', [$liveCoursesV2, 'autoUpdate'], []);
        $router->get('/api/v2/live-courses', [$liveCoursesV2, 'index'], ['jwt']);
        $router->post('/api/v2/live-courses', [$liveCoursesV2, 'store'], ['jwt', 'role:admin']);
        $router->get('/api/v2/live-courses/{id}', [$liveCoursesV2, 'show'], ['jwt']);
        $router->get('/api/v2/live-courses/{id}/playback-signed', [$liveCoursesV2, 'signedPlayback'], ['jwt']);
        $router->put('/api/v2/live-courses/{id}', [$liveCoursesV2, 'update'], ['jwt', 'role:admin,prof']);
        $router->delete('/api/v2/live-courses/{id}', [$liveCoursesV2, 'destroy'], ['jwt', 'role:admin']);
        $router->post('/api/v2/live-courses/{id}/enroll', [$liveCoursesV2, 'enroll'], ['jwt', 'role:etudiant,prof']);
        $router->post('/api/v2/live-courses/{id}/start', [$liveCoursesV2, 'start'], ['jwt', 'role:admin,prof']);
        $router->post('/api/v2/live-courses/{id}/end', [$liveCoursesV2, 'end'], ['jwt', 'role:admin,prof']);
        $router->get('/api/v2/live-courses/{id}/enrolled', [$liveCoursesV2, 'enrolled'], ['jwt', 'role:admin,prof']);
        $router->post('/api/v2/live-courses/{id}/attendance', [$liveCoursesV2, 'attendance'], ['jwt', 'role:admin,prof']);

        // Live viewers analytics (Redis-first + MySQL fallback)
        $router->post('/api/live/join', [$liveViewersV2, 'join'], ['jwt']);
        $router->post('/api/live/ping', [$liveViewersV2, 'ping'], ['jwt']);
        $router->post('/api/live/leave', [$liveViewersV2, 'leave'], ['jwt']);
        $router->get('/api/live/viewers-count', [$liveViewersV2, 'viewersCount'], ['jwt']);
        $router->get('/api/live/cleanup-viewers', [$liveViewersV2, 'cleanup'], []);

        // Live recordings & replay
        $router->post('/api/live/start-recording', [$liveRecordingV2, 'startRecording'], ['jwt', 'role:admin,prof']);
        $router->post('/api/live/stop-recording', [$liveRecordingV2, 'stopRecording'], ['jwt', 'role:admin,prof']);
        $router->get('/api/live/replays', [$liveRecordingV2, 'listReplays'], ['jwt']);
        $router->get('/api/live/replay/{id}', [$liveRecordingV2, 'replay'], ['jwt']);
        $router->get('/api/live/verify-recording', [$liveRecordingV2, 'verifyRecording'], []);
        $router->post('/api/internal/live/maintenance', [$internalLiveMaintenanceV2, 'run'], []);

        // Teacher Web Panel (`prof` centre accounts)
        $router->get('/api/teacher/dashboard/summary', [$teacherPanel, 'dashboardSummary'], ['jwt', 'role:prof']);
        $router->get('/api/teacher/groups', [$teacherPanel, 'groupsIndex'], ['jwt', 'role:prof']);
        $router->post('/api/teacher/groups', [$teacherPanel, 'groupsStore'], ['jwt', 'role:prof']);
        $router->put('/api/teacher/groups/{id}', [$teacherPanel, 'groupsUpdate'], ['jwt', 'role:prof']);
        $router->delete('/api/teacher/groups/{id}', [$teacherPanel, 'groupsDestroy'], ['jwt', 'role:prof']);
        $router->post('/api/teacher/groups/{id}/students', [$teacherPanel, 'groupsAddStudent'], ['jwt', 'role:prof']);
        $router->delete('/api/teacher/groups/{id}/students/{studentId}', [$teacherPanel, 'groupsRemoveStudent'], ['jwt', 'role:prof']);
        $router->get('/api/teacher/students/search', [$teacherPanel, 'studentsSearch'], ['jwt', 'role:prof']);
        $router->get('/api/teacher/students', [$teacherPanel, 'studentsIndex'], ['jwt', 'role:prof']);
        $router->post('/api/teacher/students', [$teacherPanel, 'studentsStore'], ['jwt', 'role:prof']);
        $router->put('/api/teacher/students/{id}/move-group', [$teacherPanel, 'studentsMoveGroup'], ['jwt', 'role:prof']);
        $router->put('/api/teacher/students/{id}', [$teacherPanel, 'studentsUpdate'], ['jwt', 'role:prof']);
        $router->delete('/api/teacher/students/{id}', [$teacherPanel, 'studentsDestroy'], ['jwt', 'role:prof']);
        $router->get('/api/teacher/courses', [$teacherPanel, 'coursesIndex'], ['jwt', 'role:prof']);
        $router->post('/api/teacher/courses', [$teacherPanel, 'coursesStore'], ['jwt', 'role:prof']);
        $router->put('/api/teacher/courses/{id}/lessons/reorder', [$teacherPanel, 'coursesLessonsReorder'], ['jwt', 'role:prof']);
        $router->delete('/api/teacher/courses/{id}/lessons/{lessonId}', [$teacherPanel, 'coursesLessonsDestroy'], ['jwt', 'role:prof']);
        $router->get('/api/teacher/courses/{id}/lessons', [$teacherPanel, 'coursesLessonsIndex'], ['jwt', 'role:prof']);
        $router->post('/api/teacher/courses/{id}/lessons', [$teacherPanel, 'coursesLessonsAdd'], ['jwt', 'role:prof']);
        $router->put('/api/teacher/courses/{id}', [$teacherPanel, 'coursesUpdate'], ['jwt', 'role:prof']);
        $router->delete('/api/teacher/courses/{id}', [$teacherPanel, 'coursesDestroy'], ['jwt', 'role:prof']);
        $router->get('/api/teacher/lessons', [$teacherPanel, 'lessonsIndex'], ['jwt', 'role:prof']);
        $router->post('/api/teacher/lessons', [$teacherPanel, 'lessonsStore'], ['jwt', 'role:prof']);
        $router->get('/api/teacher/live', [$teacherPanel, 'liveIndex'], ['jwt', 'role:prof']);
        $router->post('/api/teacher/live', [$teacherPanel, 'liveStore'], ['jwt', 'role:prof']);
        $router->get('/api/teacher/homework', [$teacherPanel, 'homeworkIndex'], ['jwt', 'role:prof']);
        $router->post('/api/teacher/homework', [$teacherPanel, 'homeworkStore'], ['jwt', 'role:prof']);
        $router->get('/api/teacher/attendance', [$teacherPanel, 'attendanceIndex'], ['jwt', 'role:prof']);
        $router->post('/api/teacher/attendance', [$teacherPanel, 'attendanceSave'], ['jwt', 'role:prof']);
        $router->get('/api/teacher/grades', [$teacherPanel, 'gradesIndex'], ['jwt', 'role:prof']);
        $router->post('/api/teacher/grades', [$teacherPanel, 'gradesSave'], ['jwt', 'role:prof']);
        $router->post('/api/teacher/documents/convert', [$teacherDocuments, 'convert'], ['jwt', 'role:prof']);
        $router->get('/api/teacher/messages/conversations', [$teacherPanel, 'teacherMessageConversations'], ['jwt', 'role:prof']);
        $router->get('/api/teacher/messages', [$teacherPanel, 'teacherMessageConversations'], ['jwt', 'role:prof']);
        $router->post('/api/teacher/messages/conversations', [$teacherPanel, 'teacherMessageStartConversation'], ['jwt', 'role:prof']);
        $router->post('/api/teacher/messages/{conversationId}', [$teacherPanel, 'teacherMessageSend'], ['jwt', 'role:prof']);
        $router->get('/api/teacher/meta/niveaux', [$teacherPanel, 'metaNiveaux'], ['jwt', 'role:prof']);
        $router->get('/api/teacher/meta/matieres', [$teacherPanel, 'metaMatieres'], ['jwt', 'role:prof']);
        $router->get('/api/teacher/profile', [$teacherPanel, 'teacherProfileShow'], ['jwt', 'role:prof']);
        $router->put('/api/teacher/profile', [$teacherPanel, 'teacherProfileUpdate'], ['jwt', 'role:prof']);
        $router->put('/api/teacher/password', [$teacherPanel, 'teacherPasswordUpdate'], ['jwt', 'role:prof']);
        $router->post('/api/teacher/registration-request', [$teacherPanel, 'teacherRegistrationRequest'], ['jwt', 'role:prof']);
        $router->get('/api/teacher/salaries', [$teacherPanel, 'teacherSalariesIndex'], ['jwt', 'role:prof']);
        $router->get('/api/teacher/salary', [$teacherPanel, 'teacherSalariesIndex'], ['jwt', 'role:prof']);

        // Centre admin — teacher requests & salary lines (JWT role admin)
        $router->get('/api/v2/admin/teacher-requests', [$teacherPanel, 'adminTeacherRequestsIndex'], ['jwt', 'role:admin']);
        $router->get('/api/v2/admin/salaries', [$teacherPanel, 'adminSalariesIndex'], ['jwt', 'role:admin']);
        $router->post('/api/v2/admin/salaries', [$teacherPanel, 'adminSalariesStore'], ['jwt', 'role:admin']);
        $router->put('/api/v2/admin/salaries/{id}/pay', [$teacherPanel, 'adminSalariesPay'], ['jwt', 'role:admin']);
        $router->get('/api/admin/salaries', [$teacherPanel, 'adminSalariesIndex'], ['jwt', 'role:admin']);
        $router->post('/api/admin/salaries', [$teacherPanel, 'adminSalariesStore'], ['jwt', 'role:admin']);
        $router->put('/api/admin/salaries/{id}/pay', [$teacherPanel, 'adminSalariesPay'], ['jwt', 'role:admin']);
        $router->get('/api/admin/teacher-requests', [$teacherPanel, 'adminTeacherRequestsIndex'], ['jwt', 'role:admin']);

        // Student / parent read APIs for teacher-panel sync (JWT role etudiant / parent)
        $router->post('/api/student/fcm-token', [$studentParentPanel, 'studentFcmToken'], ['jwt', 'role:etudiant']);
        $router->get('/api/student/dashboard/summary', [$studentParentPanel, 'studentDashboardSummary'], ['jwt', 'role:etudiant']);
        $router->get('/api/student/lessons/{id}', [$studentParentPanel, 'studentLessonDetail'], ['jwt', 'role:etudiant']);
        $router->post('/api/student/lessons/{id}/read', [$studentParentPanel, 'studentLessonMarkRead'], ['jwt', 'role:etudiant']);
        $router->get('/api/student/lessons', [$studentParentPanel, 'studentLessons'], ['jwt', 'role:etudiant']);
        $router->get('/api/student/live', [$studentParentPanel, 'studentLive'], ['jwt', 'role:etudiant']);
        $router->post('/api/student/live/join', [$studentParentPanel, 'studentLiveJoin'], ['jwt', 'role:etudiant']);
        $router->get('/api/student/attendance', [$studentParentPanel, 'studentAttendance'], ['jwt', 'role:etudiant']);
        $router->get('/api/student/grades', [$studentParentPanel, 'studentGrades'], ['jwt', 'role:etudiant']);
        $router->get('/api/student/homework', [$studentParentPanel, 'studentHomeworkList'], ['jwt', 'role:etudiant']);
        $router->post('/api/student/homework/{id}/submit', [$studentParentPanel, 'studentHomeworkSubmit'], ['jwt', 'role:etudiant']);
        $router->get('/api/student/homework/{id}', [$studentParentPanel, 'studentHomeworkDetail'], ['jwt', 'role:etudiant']);
        $router->get('/api/student/messages/teachers', [$studentParentPanel, 'studentMessageTeachers'], ['jwt', 'role:etudiant']);
        $router->get('/api/student/messages/conversations', [$studentParentPanel, 'studentMessageConversations'], ['jwt', 'role:etudiant']);
        $router->post('/api/student/messages/conversations', [$studentParentPanel, 'studentMessageStartConversation'], ['jwt', 'role:etudiant']);
        $router->get('/api/student/messages/{conversationId}', [$studentParentPanel, 'studentMessagesShow'], ['jwt', 'role:etudiant']);
        $router->post('/api/student/messages/{conversationId}', [$studentParentPanel, 'studentMessageSend'], ['jwt', 'role:etudiant']);
        $router->get('/api/parent/dashboard', [$studentParentPanel, 'parentDashboard'], ['jwt', 'role:parent']);
        $router->get('/api/parent/children', [$studentParentPanel, 'parentChildren'], ['jwt', 'role:parent']);
        $router->get('/api/parent/lessons', [$studentParentPanel, 'parentLessons'], ['jwt', 'role:parent']);
        $router->get('/api/parent/homework', [$studentParentPanel, 'parentHomework'], ['jwt', 'role:parent']);
        $router->get('/api/parent/attendance', [$studentParentPanel, 'parentAttendance'], ['jwt', 'role:parent']);
        $router->get('/api/parent/grades', [$studentParentPanel, 'parentGrades'], ['jwt', 'role:parent']);
        $router->get('/api/parent/messages/teachers', [$studentParentPanel, 'parentMessageTeachers'], ['jwt', 'role:parent']);
        $router->post('/api/parent/messages/conversations', [$studentParentPanel, 'parentMessageStartConversation'], ['jwt', 'role:parent']);
        $router->get('/api/parent/messages/conversations', [$studentParentPanel, 'parentMessageConversations'], ['jwt', 'role:parent']);
        $router->get('/api/parent/messages/{conversationId}', [$studentParentPanel, 'parentMessagesShow'], ['jwt', 'role:parent']);
        $router->post('/api/parent/messages/{conversationId}', [$studentParentPanel, 'parentMessageSend'], ['jwt', 'role:parent']);

        // Protected — students & classes (specific paths before /{id})
        $router->get('/api/students', [$students, 'index'], ['jwt']);
        $router->post('/api/students', [$students, 'store'], ['jwt']);
        $router->post('/api/students/bulk-import', [$students, 'bulkImport'], ['jwt']);
        $router->post('/api/students/{id}/documents', [$students, 'uploadDocument'], ['jwt']);
        $router->get('/api/students/{id}/id-card/pdf', [$students, 'idCardPdf'], ['jwt']);
        $router->get('/api/students/{id}', [$students, 'show'], ['jwt']);
        $router->put('/api/students/{id}', [$students, 'update'], ['jwt']);
        $router->delete('/api/students/{id}', [$students, 'destroy'], ['jwt']);

        $router->get('/api/classes', [$classes, 'index'], ['jwt']);
        $router->post('/api/classes', [$classes, 'store'], ['jwt']);

        // School profile (school_admin)
        $router->get('/api/school/info', [$school, 'info'], ['jwt']);
        $router->put('/api/school/info', [$school, 'update'], ['jwt']);

        // Subscription (school_admin)
        $router->get('/api/subscription/current', [$sub, 'current'], ['jwt']);
        $router->get('/api/subscription/plans', [$sub, 'plans'], ['jwt']);
        $router->post('/api/subscription/upgrade', [$sub, 'upgrade'], ['jwt']);
        $router->get('/api/subscription/invoices', [$sub, 'invoices'], ['jwt']);

        // Super Admin (role=super_admin enforced in middleware)
        $router->get('/api/super-admin/dashboard', [$sa, 'dashboard'], ['jwt', 'super_admin']);
        $router->get('/api/super-admin/schools', [$sa, 'schools'], ['jwt', 'super_admin']);
        $router->get('/api/super-admin/schools/{id}', [$sa, 'schoolDetail'], ['jwt', 'super_admin']);
        $router->put('/api/super-admin/schools/{id}/status', [$sa, 'updateStatus'], ['jwt', 'super_admin']);
        $router->put('/api/super-admin/schools/{id}/plan', [$sa, 'changePlan'], ['jwt', 'super_admin']);
        $router->get('/api/super-admin/subscriptions', [$sa, 'subscriptions'], ['jwt', 'super_admin']);
        $router->put('/api/super-admin/subscriptions/{id}', [$sa, 'updateSubscription'], ['jwt', 'super_admin']);
        $router->post('/api/super-admin/subscriptions/manual', [$sa, 'manualSubscription'], ['jwt', 'super_admin']);
        $router->get('/api/super-admin/revenue', [$sa, 'revenue'], ['jwt', 'super_admin']);
        $router->get('/api/super-admin/plans', [$sa, 'plans'], ['jwt', 'super_admin']);
        $router->post('/api/super-admin/plans', [$sa, 'createPlan'], ['jwt', 'super_admin']);
        $router->put('/api/super-admin/plans/{id}', [$sa, 'updatePlan'], ['jwt', 'super_admin']);
        $router->delete('/api/super-admin/plans/{id}', [$sa, 'deletePlan'], ['jwt', 'super_admin']);

        $router->dispatch($request);
    }
}
