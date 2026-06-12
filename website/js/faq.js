(function faqSystem() {
  const make = (question, answer) => ({ question, answer });

  const FAQ_DATA = {
    general: [
      make("Comment créer mon compte ProfExcellent ?", "Cliquez sur « Créer mon compte », complétez vos informations d'identité et confirmez votre email. Une fois la validation faite, vous accédez à votre espace personnel et aux options d'inscription. En cas de blocage, utilisez le formulaire Contact Support avec capture d'écran."),
      make("Quels documents dois-je fournir à l'inscription ?", "Les documents demandés dépendent du profil (étudiant, parent ou enseignant). En général, une pièce d'identité et les informations académiques principales sont nécessaires pour sécuriser l'accès et personnaliser le suivi. Le système vous indique clairement les formats acceptés avant l'envoi."),
      make("Comment réinitialiser mon mot de passe ?", "Utilisez « Mot de passe oublié » depuis la page de connexion puis suivez le lien reçu par email. Le lien de réinitialisation est temporaire pour garantir la sécurité de votre compte. Si vous ne recevez pas le message, vérifiez vos spams puis contactez le support."),
      make("Puis-je modifier mes informations personnelles ?", "Oui, depuis votre profil vous pouvez mettre à jour vos coordonnées, préférences et certaines données administratives. Les champs critiques peuvent nécessiter une vérification supplémentaire. Les changements sont enregistrés immédiatement après validation."),
      make("Comment fonctionne la recherche de cours ?", "La recherche combine mots-clés, matière, niveau et disponibilité. Plus vos filtres sont précis, plus les résultats sont pertinents. Vous pouvez ensuite comparer les profils et accéder aux détails pédagogiques avant de réserver."),
      make("Le site est-il accessible sur mobile ?", "Oui, la plateforme est responsive sur smartphone et tablette. Les fonctionnalités principales (inscription, consultation, contact, FAQ) restent disponibles sur petit écran. Pour une expérience optimale, utilisez la version la plus récente de votre navigateur."),
      make("Comment contacter l'assistance rapidement ?", "Depuis la FAQ, cliquez sur « Contact Support » pour ouvrir le formulaire d'email. Décrivez clairement votre demande, ajoutez votre section concernée et joignez des fichiers si nécessaire. Votre message est transmis à profexcellent.contact@gmail.com."),
      make("Quels navigateurs sont recommandés ?", "ProfExcellent est optimisé pour les versions récentes de Chrome, Firefox, Safari et Edge. Un navigateur à jour réduit les erreurs d'affichage et améliore la sécurité. Pensez à vider le cache si une page semble ne pas se rafraîchir."),
      make("Comment changer la langue de l'interface ?", "Le sélecteur de langue est disponible en haut de page. Vous pouvez basculer entre français, anglais et arabe selon vos préférences. Certaines sections peuvent rester partiellement en français pendant les phases d'enrichissement."),
      make("Comment signaler un problème technique ?", "Indiquez l'URL, la date/heure, l'appareil utilisé et une description précise du comportement observé. Joignez idéalement une capture d'écran ou une courte vidéo pour faciliter l'analyse. L'équipe support traite ensuite la demande selon son niveau de priorité."),
      make("Puis-je supprimer mon compte ?", "Oui, une demande de suppression peut être transmise via le support. Certaines données sont conservées temporairement pour obligations légales et de facturation. Une confirmation de clôture vous est envoyée une fois la procédure terminée."),
      make("Comment fonctionne la protection des données personnelles ?", "Les données sont traitées selon des règles strictes de confidentialité et de minimisation. Seules les informations utiles au service et au suivi pédagogique sont exploitées. Vous pouvez demander des précisions sur vos données à tout moment."),
      make("Comment suivre l'avancement de ma demande support ?", "Après envoi du formulaire, votre demande est reçue par l'équipe support qui vous répond par email. Les échanges se poursuivent dans le même fil pour garder un historique clair. Conservez l'objet initial pour accélérer le suivi."),
      make("Le service est-il disponible 24h/24 ?", "La plateforme est accessible en continu pour la consultation et la navigation. Les réponses humaines du support suivent des plages de traitement internes. Les demandes urgentes sont priorisées lorsqu'elles incluent des éléments complets."),
      make("Comment corriger une erreur dans mon profil ?", "Accédez à l'onglet profil puis modifiez les champs concernés. Si un champ est verrouillé, contactez l'assistance avec justificatif pour mise à jour sécurisée. Cette méthode évite les incohérences dans vos dossiers."),
      make("Comment fonctionne la newsletter ?", "Vous pouvez vous abonner ou vous désabonner depuis votre compte ou via les liens présents dans les emails. Les contenus partagés portent sur les nouveautés, ressources et conseils pédagogiques. Aucune action n'est imposée après réception."),
      make("Puis-je utiliser plusieurs appareils avec le même compte ?", "Oui, vous pouvez vous connecter sur plusieurs appareils personnels. Pour protéger votre sécurité, évitez les appareils publics ou déconnectez-vous après usage. En cas d'activité suspecte, changez votre mot de passe immédiatement."),
      make("Que faire si une page se charge mal ?", "Actualisez la page puis videz le cache navigateur si nécessaire. Vérifiez également votre connexion internet et la version du navigateur. Si le problème persiste, contactez le support avec une capture."),
      make("Comment retrouver une ressource consultée précédemment ?", "Utilisez la recherche avec mots-clés proches du contenu recherché. Vous pouvez aussi passer par les catégories de la FAQ et les sujets liés dans la colonne latérale. Cette navigation réduit le temps de recherche."),
      make("Comment partager une suggestion d'amélioration ?", "Les suggestions sont bienvenues via le formulaire Contact Support. Expliquez le besoin utilisateur, le contexte et l'impact attendu pour prioriser correctement. Les retours concrets et structurés sont les plus exploitables."),
      make("Comment savoir si ma question a déjà une réponse ?", "Commencez par la barre de recherche de la FAQ puis filtrez par section. Les réponses détaillées sont classées par thème pour accélérer l'accès à l'information. En cas de doute, vous pouvez quand même contacter l'équipe."),
      make("Puis-je joindre plusieurs fichiers dans une demande ?", "Oui, le formulaire autorise l'ajout de pièces jointes incluant images et documents. Ajoutez des fichiers lisibles, correctement nommés et pertinents pour le ticket. Cela améliore nettement la rapidité de résolution."),
      make("Quels formats de fichiers sont acceptés ?", "Les formats images (JPG, PNG, GIF, WEBP) et documents (PDF, DOCX, XLSX, PPTX, TXT, ZIP) sont autorisés. Privilégiez des fichiers légers mais de bonne qualité. Si un format est refusé, convertissez-le puis renvoyez."),
      make("Comment éviter les erreurs dans le formulaire de contact ?", "Renseignez tous les champs obligatoires et vérifiez l'orthographe de votre email. Décrivez les faits de manière chronologique et factuelle. Ajoutez des captures pour les problèmes visuels ou techniques."),
      make("Comment obtenir une réponse plus rapide du support ?", "Un message clair, structuré et accompagné de preuves visuelles est traité plus efficacement. Mentionnez votre section, l'objectif et ce que vous avez déjà tenté. Évitez les demandes multiples non liées dans un même ticket."),
      make("Puis-je contacter le support pour des questions pédagogiques ?", "Oui, l'assistance peut orienter vers la bonne section ou le bon interlocuteur. Pour un sujet pédagogique complexe, détaillez le niveau, la matière et votre objectif. Le support vous redirigera vers la ressource appropriée."),
      make("Comment gérer les notifications de mon compte ?", "Les préférences de notification sont disponibles dans votre espace personnel. Vous pouvez ajuster les alertes importantes selon vos besoins. Le système conserve les communications essentielles liées à votre compte."),
      make("La FAQ est-elle mise à jour régulièrement ?", "Oui, les questions fréquentes sont enrichies au fil des retours utilisateurs. Les réponses sont reformulées pour rester précises et actionnables. Cette approche garantit une base d'aide vivante et utile."),
      make("Comment revenir à la page d'accueil depuis la FAQ ?", "Utilisez le logo ProfExcellent en haut à gauche. Vous serez redirigé vers la page principale sans perdre vos habitudes de navigation. C'est le point d'entrée recommandé pour reprendre votre parcours."),
      make("Que faire si je n'ai toujours pas la réponse ?", "Utilisez le bouton Contact Support et expliquez précisément votre besoin. L'équipe vous répondra par email avec les prochaines étapes. Vous pouvez joindre des pièces pour accélérer le diagnostic.")
    ],
    profexcellent: [
      make("Quelle est la mission pédagogique de ProfExcellent ?", "ProfExcellent vise à proposer un apprentissage structuré, flexible et orienté résultats. Les parcours combinent accompagnement humain et ressources numériques pour soutenir la progression durable. L'objectif est de rendre la réussite accessible avec un cadre professionnel."),
      make("Quels types de parcours propose ProfExcellent ?", "La plateforme couvre le soutien scolaire, les cours thématiques et des activités éducatives ciblées. Chaque parcours est pensé selon des objectifs clairs, un niveau défini et des indicateurs de progression. Vous pouvez choisir un format individuel, collectif ou mixte selon le besoin."),
      make("Comment ProfExcellent assure la qualité des contenus ?", "Les contenus sont relus selon des critères pédagogiques, linguistiques et méthodologiques. Les ressources sont actualisées pour conserver leur pertinence académique et pratique. Les retours utilisateurs contribuent également à l'amélioration continue."),
      make("Comment sont sélectionnés les enseignants ?", "Les profils enseignants sont évalués sur l'expertise, la pédagogie et la capacité d'accompagnement. Des vérifications de base sont réalisées avant mise en relation. Cette sélection vise à maintenir un haut niveau de confiance et de qualité."),
      make("Quels niveaux scolaires sont couverts ?", "ProfExcellent accompagne plusieurs niveaux, du primaire au supérieur selon les matières disponibles. Chaque offre précise clairement son public cible et les prérequis. Cela facilite l'orientation vers un parcours réellement adapté."),
      make("ProfExcellent propose-t-il des formations certifiantes ?", "Certaines offres peuvent inclure des attestations ou des validations pédagogiques selon le parcours. Les conditions de certification sont détaillées sur la fiche concernée. Il est recommandé de vérifier les exigences avant inscription."),
      make("Comment ProfExcellent mesure la progression ?", "La progression est observée à travers des objectifs, des évaluations et un suivi régulier. Les indicateurs portent sur les acquis, la régularité et la montée en autonomie. Cette lecture permet d'ajuster rapidement la stratégie d'apprentissage."),
      make("Quelle est la valeur ajoutée par rapport à un cours classique ?", "ProfExcellent combine flexibilité, personnalisation et outils digitaux pour renforcer l'efficacité pédagogique. L'apprenant bénéficie d'un meilleur suivi et d'une communication simplifiée avec les intervenants. Le dispositif est conçu pour accélérer les résultats mesurables."),
      make("Comment ProfExcellent accompagne les parents ?", "Les parents peuvent accéder à des informations de suivi et d'organisation selon les parcours. La communication reste centrée sur les objectifs, les progrès et les points d'attention. Cette transparence facilite l'engagement familial."),
      make("Existe-t-il une période d'essai ?", "Selon l'offre, une session découverte ou un premier échange peut être proposé. Les modalités varient par programme et disponibilité. Les informations exactes sont indiquées avant validation."),
      make("Comment sont organisées les séances ?", "Les séances suivent un cadrage pédagogique défini avec objectifs, contenu et restitution. Les créneaux sont planifiés selon les disponibilités validées. La régularité est encouragée pour maximiser les résultats."),
      make("Que comprend un accompagnement complet ?", "Un accompagnement complet inclut l'évaluation du besoin, le plan de progression et le suivi des acquis. Il prévoit aussi des ajustements en fonction des performances observées. Cette structure permet une montée en compétence progressive."),
      make("Comment ProfExcellent gère la diversité des profils d'apprenants ?", "Les parcours sont modulés selon le niveau, le rythme et le style d'apprentissage. Des approches différenciées sont mobilisées pour lever les blocages spécifiques. L'objectif est d'assurer une progression réaliste et durable pour chaque profil."),
      make("Quels engagements de service sont pris par ProfExcellent ?", "L'équipe s'engage sur la clarté de l'information, la qualité pédagogique et la réactivité support. Les demandes sont traitées avec un cadre professionnel documenté. Les engagements peuvent évoluer pour intégrer les meilleures pratiques."),
      make("Comment ProfExcellent traite les retours clients ?", "Les retours sont collectés, priorisés et analysés pour corriger les irritants et améliorer l'expérience. Les suggestions à forte valeur sont planifiées dans les cycles d'amélioration. Cette démarche garantit une évolution continue du service."),
      make("La plateforme convient-elle aux reconversions ?", "Oui, plusieurs parcours peuvent soutenir des transitions académiques et professionnelles. L'accompagnement est structuré pour clarifier les objectifs et renforcer les compétences clés. Une évaluation initiale permet de choisir le bon parcours."),
      make("Comment ProfExcellent aide à la motivation ?", "La motivation est soutenue par des objectifs courts, une progression visible et des retours réguliers. L'accompagnement insiste sur la constance et la valorisation des acquis. Cette méthode améliore l'engagement à long terme."),
      make("Peut-on suivre plusieurs parcours en parallèle ?", "Oui, sous réserve de charge de travail réaliste et d'organisation adaptée. Il est recommandé de prioriser les objectifs principaux pour éviter la dispersion. Un planning structuré améliore la réussite multi-parcours."),
      make("Comment sont traitées les demandes administratives ?", "Les demandes administratives sont reçues via le support et traitées selon leur nature. Les pièces justificatives accélèrent la résolution et évitent les allers-retours. Une réponse claire est fournie avec les prochaines actions."),
      make("ProfExcellent propose-t-il des ressources gratuites ?", "Des contenus de découverte peuvent être proposés pour orienter les utilisateurs. Ils permettent d'évaluer la pertinence d'un parcours avant engagement. Les ressources premium restent liées aux offres d'accompagnement."),
      make("Quel est le positionnement de ProfExcellent pour les entreprises ?", "ProfExcellent accompagne également les besoins de montée en compétence en contexte professionnel. Les formats peuvent être adaptés aux objectifs RH et opérationnels. Une approche sur mesure est privilégiée pour les organisations."),
      make("Comment ProfExcellent garantit une communication claire ?", "Les informations essentielles sont centralisées, structurées et accessibles depuis les sections d'aide. Les réponses support suivent un format explicite avec étapes concrètes. Cette rigueur réduit les incompréhensions et améliore l'autonomie."),
      make("Comment évoluent les programmes dans le temps ?", "Les programmes sont ajustés selon les retours terrain, les tendances pédagogiques et les besoins utilisateurs. Les évolutions visent plus de clarté, d'efficacité et d'impact mesurable. Les changements significatifs sont communiqués en amont."),
      make("Quelle est la philosophie de suivi chez ProfExcellent ?", "Le suivi repose sur l'écoute, la personnalisation et la progression par objectifs. Chaque étape cherche à équilibrer exigence et accompagnement. Cette philosophie favorise des résultats solides et reproductibles."),
      make("Comment ProfExcellent accompagne les profils en difficulté ?", "Les difficultés sont traitées avec une approche diagnostique puis un plan d'action ciblé. Les explications sont adaptées et les jalons rendus progressifs. Le but est de restaurer la confiance et la performance."),
      make("Comment sont définis les objectifs pédagogiques ?", "Les objectifs sont définis en fonction du niveau initial, du besoin et du délai visé. Ils sont formulés de manière mesurable pour suivre les progrès de façon objective. Des ajustements sont effectués en cas d'écart."),
      make("ProfExcellent convient-il aux apprenants autonomes ?", "Oui, la plateforme convient aux profils autonomes tout en offrant un cadre de soutien. Vous pouvez avancer à votre rythme avec des repères structurants. L'accompagnement reste disponible en cas de besoin."),
      make("Comment fonctionne l'amélioration continue du service ?", "Les données d'usage et les retours qualitatifs alimentent les priorités d'amélioration. Les actions sont testées puis consolidées lorsqu'elles apportent un bénéfice réel. Cette boucle améliore la qualité globale du service."),
      make("Comment ProfExcellent se différencie des plateformes généralistes ?", "ProfExcellent privilégie une approche humaine, contextualisée et orientée impact. Le service vise un haut niveau de professionnalisme dans le suivi et la relation. La personnalisation est au cœur du modèle."),
      make("Où obtenir une recommandation personnalisée de parcours ?", "Vous pouvez utiliser le formulaire Contact Support pour décrire votre objectif et votre contexte. L'équipe vous orientera vers la section la plus pertinente. Cette étape permet de démarrer avec une stratégie claire.")
    ],
    teachers: [
      make("Comment devenir enseignant sur ProfExcellent ?", "Soumettez votre candidature avec votre expertise, vos disponibilités et vos justificatifs. L'équipe examine votre dossier pour valider l'adéquation pédagogique et professionnelle. Une fois accepté, vous pouvez paramétrer votre profil enseignant."),
      make("Quels critères sont évalués pour les enseignants ?", "Les critères principaux incluent la maîtrise disciplinaire, l'expérience et la clarté pédagogique. La capacité à structurer un cours et à accompagner différents profils est essentielle. La qualité relationnelle est aussi prise en compte."),
      make("Comment optimiser mon profil enseignant ?", "Un profil complet avec présentation claire, objectifs de cours et méthode pédagogique inspire confiance. Ajoutez des informations précises sur les niveaux traités et les résultats visés. Mettez régulièrement à jour vos disponibilités."),
      make("Comment fixer mes créneaux de disponibilité ?", "Les créneaux sont définis dans votre espace enseignant selon votre agenda réel. Une disponibilité fiable réduit les annulations et améliore la satisfaction des apprenants. Mettez votre planning à jour de manière hebdomadaire."),
      make("Comment gérer les demandes d'élèves ?", "Classez les demandes par priorité, niveau et urgence pédagogique. Répondez rapidement avec une proposition claire de plan de travail. Un cadre initial précis limite les incompréhensions dès le départ."),
      make("Quels outils sont recommandés pour préparer une séance ?", "Préparez un plan de séance avec objectifs, activités et critères d'évaluation. Anticipez les supports visuels et les exercices de consolidation. Une structure cohérente améliore la progression et la motivation."),
      make("Comment assurer un suivi pédagogique régulier ?", "Rédigez des retours synthétiques après chaque séance et fixez une action concrète pour la suivante. Mesurez l'évolution via des indicateurs simples et réguliers. Cette continuité favorise des progrès stables."),
      make("Comment adapter mon enseignement à des niveaux différents ?", "Commencez par une évaluation diagnostique pour identifier les acquis et les lacunes. Ajustez ensuite le rythme, la complexité et les exemples utilisés. L'adaptation fine est la clé d'un accompagnement efficace."),
      make("Comment améliorer l'engagement des élèves ?", "Alternez explication, pratique guidée et application autonome durant la séance. Utilisez des objectifs courts et atteignables pour maintenir la dynamique. Valorisez les progrès concrets pour renforcer la confiance."),
      make("Comment gérer les annulations de séance ?", "Documentez clairement votre politique d'annulation et rappelez-la aux apprenants. En cas d'imprévu, proposez rapidement des créneaux alternatifs. Une communication proactive préserve la relation pédagogique."),
      make("Comment structurer une première séance efficace ?", "Commencez par clarifier l'objectif final, puis évaluez le niveau réel de l'élève. Définissez un mini-plan sur 3 à 5 étapes avec indicateurs de réussite. Concluez avec une feuille de route partagée."),
      make("Comment traiter un manque de progression ?", "Analysez la cause principale: méthode, rythme, prérequis ou motivation. Ajustez le parcours avec des objectifs plus ciblés et des exercices adaptés. Mesurez ensuite l'impact sur 2 à 3 séances."),
      make("Quels formats de supports puis-je partager ?", "Vous pouvez utiliser des documents, images et présentations selon les besoins du cours. Veillez à la clarté, à la lisibilité et à la pertinence des supports. Évitez les contenus trop denses sans guidage."),
      make("Comment communiquer de manière professionnelle avec les familles ?", "Adoptez un ton factuel, bienveillant et orienté solutions dans vos retours. Mettez en avant les progrès observés et les priorités à travailler. Une communication régulière renforce la confiance."),
      make("Comment préparer des évaluations utiles ?", "Concevez des évaluations alignées sur les objectifs réellement travaillés. Équilibrez vérification des acquis et transfert des compétences. Fournissez un retour exploitable, pas seulement une note."),
      make("Comment gérer la charge de travail enseignant ?", "Planifiez des créneaux de préparation, d'animation et de suivi distincts. Standardisez certains templates de séance pour gagner du temps. Préservez des marges de récupération pour maintenir la qualité."),
      make("Comment créer un plan de progression trimestriel ?", "Découpez l'objectif global en étapes mensuelles puis hebdomadaires. Associez chaque étape à des indicateurs observables. Réévaluez le plan à mi-parcours selon les résultats."),
      make("Comment intervenir avec des élèves démotivés ?", "Identifiez les freins réels puis reformulez des objectifs réalistes et motivants. Introduisez des victoires rapides pour relancer la confiance. Maintenez un cadre exigeant mais positif."),
      make("Comment gérer les écarts de niveau dans un groupe ?", "Utilisez des activités différenciées avec un socle commun et des extensions par niveau. Alternez travail collectif et ateliers ciblés. Cette approche maintient l'engagement de tous."),
      make("Comment renforcer la pédagogie active ?", "Intégrez davantage de résolution de problèmes et de reformulation par l'élève. Réduisez les explications passives trop longues. L'apprenant doit produire, argumenter et corriger."),
      make("Comment utiliser le feedback de manière efficace ?", "Le feedback doit être rapide, précis et orienté action. Ciblez 1 à 3 priorités concrètes au lieu d'une liste exhaustive. Vérifiez la mise en pratique à la séance suivante."),
      make("Comment maintenir une posture pédagogique cohérente ?", "Gardez des attentes claires, des consignes stables et un cadre respectueux. Ajustez la difficulté sans perdre de vue l'objectif principal. La cohérence rassure et améliore la performance."),
      make("Comment documenter les progrès des élèves ?", "Utilisez un suivi simple avec objectifs, observations et actions recommandées. Archivez les preuves de progression (exercices, évaluations, bilans). Cette traçabilité facilite les échanges et décisions pédagogiques."),
      make("Comment gérer un conflit pédagogique ?", "Écoutez les parties concernées, reformulez les faits et recentrez sur l'objectif éducatif. Proposez un plan d'ajustement précis et mesurable. Faites un point de suivi pour valider l'amélioration."),
      make("Comment optimiser la préparation de mes contenus ?", "Regroupez vos ressources par niveau et par objectif d'apprentissage. Créez des banques d'exercices réutilisables avec variantes de difficulté. Cette organisation réduit le temps de production."),
      make("Comment travailler les compétences transversales ?", "Intégrez communication, autonomie et esprit critique dans les activités disciplinaires. Reliez chaque compétence à des situations concrètes. Évaluez ces compétences avec des critères explicites."),
      make("Comment valoriser les réussites des élèves ?", "Mettez en avant les progrès observables et les efforts réguliers. Utilisez un feedback positif spécifique plutôt que général. Cette reconnaissance nourrit la motivation intrinsèque."),
      make("Comment améliorer la clarté de mes explications ?", "Structurez vos explications en étapes courtes avec exemples progressifs. Vérifiez la compréhension par reformulation immédiate. Ajustez ensuite le niveau de détail en fonction des retours."),
      make("Comment gérer les objectifs à long terme ?", "Transformez l'objectif final en jalons intermédiaires vérifiables. Mesurez les écarts et corrigez rapidement la trajectoire. Cette méthode évite les retards accumulés."),
      make("Comment demander de l'aide à l'équipe support enseignant ?", "Utilisez le bouton Contact Support depuis la FAQ et sélectionnez la section Teachers. Décrivez le contexte pédagogique, le besoin et le résultat attendu. Joignez des documents ou images si nécessaire.")
    ],
    students: [
      make("Comment choisir le bon parcours étudiant ?", "Commencez par clarifier votre objectif: rattrapage, consolidation ou excellence. Sélectionnez ensuite un parcours aligné sur votre niveau réel et votre disponibilité. Un choix réaliste améliore fortement vos résultats."),
      make("Comment bien démarrer après l'inscription ?", "Définissez un planning hebdomadaire simple avec des créneaux fixes. Préparez votre matériel et vos objectifs dès la première semaine. La régularité initiale conditionne la progression."),
      make("Comment organiser mes révisions efficacement ?", "Utilisez des sessions courtes mais fréquentes avec objectifs précis. Alternez apprentissage, entraînement et auto-évaluation. Cette méthode augmente la mémorisation et la performance."),
      make("Comment progresser rapidement dans une matière difficile ?", "Identifiez d'abord les prérequis manquants puis reconstruisez les bases. Travaillez avec des exercices gradués et un feedback régulier. La progression durable repose sur la maîtrise des fondamentaux."),
      make("Comment rester motivé sur la durée ?", "Découpez vos objectifs en étapes atteignables et visibles. Suivez vos progrès chaque semaine pour renforcer la confiance. Célébrez les améliorations concrètes, même modestes."),
      make("Comment préparer un examen avec méthode ?", "Établissez un calendrier à rebours avec priorités par chapitre. Simulez des conditions d'examen pour améliorer gestion du temps et précision. Corrigez systématiquement vos erreurs récurrentes."),
      make("Comment gérer le stress académique ?", "Structurez votre travail, anticipez les échéances et gardez des temps de récupération. Les routines stables réduisent l'anxiété et améliorent la concentration. En cas de stress persistant, signalez-le rapidement."),
      make("Comment améliorer mes notes durablement ?", "Concentrez-vous sur les compétences clés attendues dans chaque matière. Pratiquez régulièrement avec correction active plutôt que lecture passive. Un suivi continu produit de meilleurs résultats qu'un effort ponctuel."),
      make("Comment optimiser l'apprentissage en ligne ?", "Travaillez dans un environnement calme avec notifications coupées. Prenez des notes synthétiques et reformulez les notions importantes. Vérifiez vos acquis à la fin de chaque session."),
      make("Comment poser de meilleures questions à mon enseignant ?", "Préparez vos questions avec contexte, tentative personnelle et point bloquant précis. Cette clarté permet des réponses plus ciblées et rapides. Vous gagnez du temps et en efficacité."),
      make("Comment rattraper un retard important ?", "Priorisez les chapitres indispensables puis avancez par blocs thématiques. Évitez de vouloir tout traiter en parallèle sans ordre. Un plan progressif et réaliste est plus efficace."),
      make("Comment travailler quand j'ai peu de temps ?", "Misez sur des sessions de 25 à 40 minutes avec objectif unique. Concentrez-vous sur les notions à plus fort impact sur vos évaluations. La constance quotidienne compense le manque de longues plages."),
      make("Comment améliorer ma concentration ?", "Éliminez les distractions, fixez un objectif clair et chronométrez vos sessions. Faites de courtes pauses pour maintenir votre niveau d'attention. La qualité de concentration compte plus que la durée brute."),
      make("Comment éviter d'oublier ce que j'apprends ?", "Utilisez la répétition espacée et l'auto-test régulier. Réactivez les notions à J+1, J+7 et J+30 pour renforcer la mémoire. L'entraînement actif est essentiel."),
      make("Comment réussir un oral ?", "Préparez une structure claire: introduction, développement, conclusion. Entraînez-vous à voix haute avec gestion du temps et articulation. Anticipez les questions probables pour gagner en assurance."),
      make("Comment améliorer mon expression écrite ?", "Travaillez la structure des idées avant la rédaction détaillée. Relisez avec une grille simple: clarté, cohérence, orthographe. Les réécritures progressives augmentent rapidement la qualité."),
      make("Comment mieux gérer mes devoirs ?", "Classez les devoirs par échéance et complexité puis planifiez-les dans la semaine. Commencez par les tâches les plus exigeantes quand votre attention est forte. Suivez vos avancées quotidiennement."),
      make("Comment préparer un contrôle surprise ?", "Conservez des révisions régulières sur les points fondamentaux. Maintenez des fiches synthétiques à jour pour relire rapidement. Cette routine limite l'effet de surprise."),
      make("Comment demander une aide personnalisée ?", "Utilisez la section Students dans la FAQ puis contactez le support si nécessaire. Décrivez votre niveau, la matière et le type de difficulté. Vous recevrez une orientation adaptée."),
      make("Comment progresser en mathématiques ?", "Travaillez les bases sans lacune puis entraînez-vous avec des exercices progressifs. Analysez vos erreurs pour identifier les schémas à corriger. La pratique régulière est indispensable."),
      make("Comment progresser en langues ?", "Combinez vocabulaire, compréhension et production écrite/orale chaque semaine. Exposez-vous à la langue via contenus authentiques adaptés à votre niveau. La répétition fréquente est la clé."),
      make("Comment utiliser mes erreurs pour apprendre ?", "Corrigez chaque erreur en comprenant sa cause exacte. Créez une liste d'erreurs fréquentes à revoir avant chaque évaluation. Transformer l'erreur en méthode accélère la progression."),
      make("Comment rester constant toute l'année ?", "Créez un planning réaliste et tenez des objectifs hebdomadaires mesurables. Ajustez la charge au lieu d'abandonner en période intense. La discipline souple est plus durable."),
      make("Comment équilibrer études et activités personnelles ?", "Planifiez des blocs de travail protégés et des temps de pause assumés. Cette alternance prévient l'épuisement et améliore la performance globale. L'équilibre soutient la motivation."),
      make("Comment lire un cours plus efficacement ?", "Faites une lecture active avec surlignage sélectif et prise de notes brèves. Reformulez les idées clés avec vos propres mots. Vérifiez ensuite avec un mini quiz personnel."),
      make("Comment gagner en autonomie dans mes études ?", "Apprenez à définir vos objectifs, suivre vos indicateurs et corriger vos méthodes. Demandez de l'aide ciblée uniquement sur les points bloquants. Cette posture accélère votre maturité académique."),
      make("Comment améliorer ma gestion du temps en examen ?", "Entraînez-vous avec des sujets chronométrés et une stratégie par partie. Allouez le temps selon le poids des questions et gardez une marge de relecture. La préparation du rythme est essentielle."),
      make("Comment construire des fiches de révision utiles ?", "Limitez chaque fiche aux concepts indispensables, méthodes et exemples types. Utilisez un format visuel simple pour une relecture rapide. Des fiches trop longues perdent leur efficacité."),
      make("Comment obtenir des conseils adaptés à mon profil ?", "Contactez le support via le formulaire FAQ et choisissez la section Students. Donnez votre niveau, vos objectifs et vos difficultés majeures. L'équipe vous orientera vers des ressources et actions concrètes."),
      make("Que faire si je me sens bloqué malgré mes efforts ?", "Revenez aux bases et simplifiez votre plan de travail pour retrouver de la traction. Sollicitez un accompagnement ciblé sur les points les plus critiques. Une stratégie ajustée débloque souvent rapidement la situation.")
    ]
  };

  const CATEGORY_META = [
    { id: "general", label: "General" },
    { id: "profexcellent", label: "ProfExcellent" },
    { id: "teachers", label: "Enseignants" },
    { id: "students", label: "Étudiants" }
  ];

  let activeCategory = "general";
  let searchTerm = "";
  let selectedItem = null;

  const categoriesEl = document.getElementById("faqCategories");
  const sectionTitleEl = document.getElementById("faqSectionTitle");
  const listEl = document.getElementById("faqList");
  const detailTitleEl = document.getElementById("faqDetailTitle");
  const detailAnswerEl = document.getElementById("faqDetailAnswer");
  const relatedEl = document.getElementById("faqRelated");
  const searchEl = document.getElementById("faqSearch");
  const contactBtn = document.getElementById("contactSupportBtn");
  const contactPanel = document.getElementById("contactPanel");
  const faqLang = document.getElementById("faqLang");

  function getLabelById(categoryId) {
    const cat = CATEGORY_META.find((item) => item.id === categoryId);
    return cat ? cat.label : "General";
  }

  function getCurrentList() {
    const list = FAQ_DATA[activeCategory] || [];
    if (!searchTerm) return list;
    const term = searchTerm.toLowerCase();
    return list.filter((item) =>
      item.question.toLowerCase().includes(term) || item.answer.toLowerCase().includes(term)
    );
  }

  function renderCategories() {
    categoriesEl.innerHTML = CATEGORY_META.map((item) => `
      <button type="button" class="faq-category-btn ${item.id === activeCategory ? "is-active" : ""}" data-cat="${item.id}">
        ${item.label}
      </button>
    `).join("");

    categoriesEl.querySelectorAll("[data-cat]").forEach((button) => {
      button.addEventListener("click", () => {
        activeCategory = button.dataset.cat;
        selectedItem = null;
        render();
      });
    });
  }

  function renderList() {
    const list = getCurrentList();
    if (list.length === 0) {
      listEl.innerHTML = `<article class="faq-item"><h3>Aucun résultat</h3><p>Essayez un autre mot-clé ou changez de section.</p></article>`;
      return;
    }

    listEl.innerHTML = list
      .map((item, idx) => `
        <article class="faq-item">
          <h3>${item.question}</h3>
          <p>${item.answer}</p>
          <a href="#" class="faq-open" data-index="${idx}">Lire la réponse détaillée</a>
        </article>
      `)
      .join("");

    listEl.querySelectorAll(".faq-open").forEach((link) => {
      link.addEventListener("click", (event) => {
        event.preventDefault();
        const idx = Number(link.dataset.index);
        selectedItem = list[idx];
        renderDetail();
      });
    });
  }

  function renderDetail() {
    if (!selectedItem) {
      detailTitleEl.textContent = "Sélectionnez une question";
      detailAnswerEl.textContent = "Cliquez sur « Lire la réponse détaillée » pour afficher une réponse complète et professionnelle.";
      return;
    }
    detailTitleEl.textContent = selectedItem.question;
    detailAnswerEl.textContent = selectedItem.answer;
  }

  function renderRelated() {
    const items = (FAQ_DATA[activeCategory] || []).slice(0, 6);
    relatedEl.innerHTML = items.map((item) => `<li>${item.question}</li>`).join("");
  }

  function render() {
    sectionTitleEl.textContent = getLabelById(activeCategory);
    renderCategories();
    renderList();
    renderDetail();
    renderRelated();
  }

  if (searchEl) {
    searchEl.addEventListener("input", () => {
      searchTerm = searchEl.value.trim();
      selectedItem = null;
      renderList();
      renderDetail();
    });
  }

  if (contactBtn && contactPanel) {
    contactBtn.addEventListener("click", () => {
      contactPanel.classList.toggle("is-open");
      if (contactPanel.classList.contains("is-open")) {
        contactPanel.scrollIntoView({ behavior: "smooth", block: "start" });
      }
    });
  }

  if (faqLang) {
    faqLang.addEventListener("change", () => {
      const lang = faqLang.value;
      localStorage.setItem("pe_lang", lang);
      document.documentElement.lang = lang;
      document.documentElement.dir = lang === "ar" ? "rtl" : "ltr";
    });
    faqLang.value = localStorage.getItem("pe_lang") || "fr";
  }

  render();
})();
