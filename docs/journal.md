# Journal de développement

Historique des sessions et des changements réalisés. Le détail des bumps de version
applicative reste dans `versions/CHANGELOG.txt` (source exhaustive) — ce journal résume le
contexte et les décisions de chaque session, ce que le changelog ne capture pas.

## 2026-12-03 — v2.0.54

- Essai à bord sur l'écran 4K : les cartes de la page ABANDON ne tenaient pas sans défilement.
  Cartes LIFEBOAT réduites de 30 % (échelle 0,875 × CONFIG > AFFICHAGE au lieu de 1,25) et
  ajustement automatique `AbandonModule.fitLifeboatCards()` : si la page déborde encore, le facteur
  `--lb-fit` (0,6 à 1) réduit le texte, les marges et la hauteur des boutons des cartes ; recalculé à
  chaque rendu et au redimensionnement de la fenêtre. Vérifié, préréglage 4K : 3840 × 2160 → tient
  sans réduction ; 2560 × 1440 (4K avec mise à l'échelle Windows 150 %) → facteur 0,74, tient.

## 2026-12-02 — v2.0.53

- ABANDON, cartes LIFEBOAT : ligne « starboard · DK05 · ASSEMBLY A » retirée. L'échelle de texte des
  cartes était fixée à 1,25 : avec le préréglage 4K (150 %) elles devenaient plus petites que le reste
  de l'écran. Elle vaut désormais 1,25 × l'échelle de CONFIG > AFFICHAGE (`--app-font-scale`, posé par
  UISettings.apply). Vérifié en 3840 × 2160, préréglage 4K : carte entière visible (~1080 px de haut
  sur ~2065), rescue boats / liferafts en dessous sans défilement.

## 2026-12-02 — v2.0.52

- CONFIG : onglet LISTES placé en premier ; boutons d'onglets nettement agrandis (14 px, 48 px de haut).
- ABANDON : cartes LIFEBOAT refaites sur le modèle des cartes CREW ASSEMBLY STATION de MUSTER, plus
  hautes et aérées : statut en 4 boutons en haut (STBY = `standby`, READY TO EMBARK WITH GUIDES =
  `preparing`, EMBARKING = `embarkation`, LAUNCHED = `launched`), CREW IN CHARGE (LB1 105 121 123 213 /
  LB2 106 120 122 214 / LB3 107 205 113 115 215 / LB4 108 104 112 116 212, à vérifier → présent →
  absent, `craft.leaderStates`, synchronisé avec l'état), répartition CREW / PAX en grand, comptes PAX
  (📋 liste), comptes CREW (📋 liste, NON LISTED CREW, COMPLETE CREW), jauge EMBARKED (capacité
  retirée de la carte), bouton LIFEBOAT NOT AVAILABLE / AVAILABLE AGAIN. Statut par défaut des
  lifeboats : STBY. Ancien statut « ready » (tablette) affiché en badge. Mustering : « Preparing »
  renommé « Ready to embark (guides) ».
- La règle globale `.tbtn { … !important }` réduisait tous les boutons « tbtn » à 9 px : la carte
  Lifeboat utilise ses propres classes (`.lb-btn`, `.lb-input`).
- MUSTER > popup MISSING CREW (assembly A / B) : onglets NON BRAVO TEAM / BRAVO TEAM ONLY / ALL CREW
  façon onglets de navigateur (`.browser-tabs`) ; bouton COMPLETE … en vert plein, texte blanc, vérifié
  en mode nuit et en mode jour.

## 2026-12-02 — v2.0.51

- Recherche de la cause de la lenteur (« avant il ne l'était pas ») avec un banc de mesure (serveur réel
  + Chrome piloté, profilage CPU) :
  - Cause principale : le plan DCP de la page FLOOD (4967 × 7021 px, ~140 Mo décodé) était chargé au
    démarrage (FloodModule.init) et REDESSINÉ EN ENTIER à chaque état reçu du réseau
    (refreshVisualState), page FLOOD cachée comprise (depuis la v2.0.37). Mesure : 20 états reçus page
    FIRE = 10,6 s de calcul ; après correction 0,6 s. Le DCP n'est plus chargé ni dessiné que page
    FLOOD affichée.
  - Mini-plan PONT DU FEU (réactivé en v2.0.44 : le mode AUTO ne marchait pas avant) et panneaux PLANS
    redessinés à chaque état reçu, page cachée comprise, à partir du plan entier 7177 × 17067 : ils ne
    sont plus dessinés que page affichée (dessin en attente fait à l'ouverture de la page).
  - Synchronisation des icônes OSC ⇄ Sentinel (v2.0.44) mise hors de cause : Sentinel + OSC connectés
    au vrai serveur, aucun échange au repos (HEARTBEAT seuls) ; une modification OSC = 1
    OSC_TEAM_UPDATE + 2 STATE_SYNC puis plus rien (pas de ping-pong).
- `PlanImageStore` : plan général partagé par PLANS et PONT DU FEU, décodé une fois et découpé en une
  image par pont à PLEINE résolution (11 ponts, ~260 Mo) ; le plan entier (~490 Mo) est libéré et la
  carte graphique ne reçoit plus que le pont dessiné. Repère inchangé (pixels du plan d'origine) :
  rendu comparé au pixel près avant / après, meilleur alignement à 0 px (seul le lissage diffère).
  Zone hors découpage (zones importées, pont sans zones) découpée à la demande. OSC non modifiée.
- Écran de démarrage : fond 8192 × 5464 (~180 Mo décodé) remplacé par une copie 1920 px
  (`assets/img/general/splash_bg_1920.jpg`, embarquée dans le ZIP de mise à jour) ; l'écran est
  retiré de la page après le démarrage.

## 2026-11-30 — v2.0.50

- Cabine PAX 634 (et S634) ajoutée à l'Assembly A (`PAX_ASSEMBLY_A_CABINS`, 75 cabines).
- Rapport ANALYSE_PERFORMANCE du bord (v2.0.49) : CPU réglé (Chrome 3,7 %, serveur 0 %), mais Chrome
  ~3,5 Go (GPU 2,1 Go, page 1,1 Go), attribué au plan général 7177 × 17067 chargé deux fois (PLANS et
  carte PONT DU FEU). Découpage par pont et plan allégé proposés, écartés par l'utilisateur : la
  résolution actuelle du plan est conservée.

## 2026-11-29 — v2.0.49

- Bilan perf du PC serveur (Chrome ~1400 Mo / 45 %, ~25 % CPU) reproduit en test (CDP, temps réel) :
  ~25 % de CPU au repos sur toutes les pages, dont 0,2 % de JavaScript — le reste = animations CSS
  redessinées en continu. Sans animations : 0,9 %.
- Neige décorative (34 flocons bandeau + 55 accueil, dégradé + drop-shadow) désactivée par défaut ;
  option par poste dans CONFIG > AFFICHAGE (`oe_ui_snow`, conservée par le RESET).
- Animations d'alerte passées en opacité seule (gérée par le GPU) avec halo fixe : compteur MISSING
  (Muster, ~20 % CPU), muster-added-blink, fire-pulse (cartes d'alarme actives, équipes sous O2).
  Reflet « huile » de la carte Pollution figé (~10 %). Bandeau « réseau coupé » : liseré rouge fixe
  au lieu d'animer tout le fond (~8 %), le bouton réseau clignote toujours.
  Résultat mesuré : ~1 % de CPU au repos sur HOME / FIRE / MUSTER / PLANS, alarme FIRE active comprise.
- Diaporama de l'accueil : photos 8K (jusqu'à 170 Mo en mémoire chacune, ~400 Mo au total) remplacées
  par des copies 1920 px (`assets/img/general/slides/`, 1,4 Mo, ~43 Mo en mémoire) ; seule la photo
  affichée et la suivante sont chargées. Le paquet de mise à jour embarque ce dossier.
- Listes CREW / PAX (~230 Ko sur ~270 Ko d'état) envoyées seulement quand elles changent : empreinte
  `listsRev` ; le serveur garde ses listes si un STATE_SYNC n'en contient pas, envoie le FULL_STATE
  sans listes aux clients qui ont déjà la version courante (`send_full_state`), et demande les listes
  (`LISTS_NEEDED`) s'il ne les a pas. Sentinel les renvoie une fois à chaque connexion. Test serveur
  réel : 22 Ko → 0,2 Ko par état échangé hors changement de listes.
- Nouvel outil `ANALYSE_PERFORMANCE.bat` (`lanceur/analyse_perf.ps1`) : mesure 60 s du système, de
  Chrome par type de processus, du serveur Python et de ses compteurs internes (nouvelle route
  locale `/api/perf` : messages par type, Ko envoyés, états avec / sans listes, retard de la boucle,
  mémoire), autres programmes gourmands, verdict. Sans codes PIN.

## 2026-11-29 — v2.0.48

- Bug à bord : statuts des équipes FIRE / FTA…PT4 modifiés sur la tablette OSC non appliqués sur
  Sentinel 4 (seule la notification s'affichait) ; l'inverse fonctionnait. Cause : les dates de
  modification (fusion « la plus récente gagne ») venaient de l'horloge BRUTE de chaque appareil ;
  la tablette retardant sur le PC serveur, ses modifications étaient jugées plus anciennes.
- Synchronisation des horloges, référence = PC serveur : Sentinel 4, LCC OSC et Mustering datent
  leurs modifications (touch, messages envoyés, chrono O2, pointages, statuts d'embarcation,
  check-list) avec l'heure du serveur, mesurée sur HEARTBEAT_ACK / AUTH_OK / FULL_STATE (1re mesure
  appliquée directement, puis lissage). Mustering envoie désormais un HEARTBEAT toutes les 15 s.
- Sentinel 4 ne recalcule plus son décalage sur les messages RELAYÉS (ils portent l'heure de
  l'appareil émetteur : une tablette en retard faussait aussi l'horloge du poste).
- Le serveur envoie son fuseau (`tzOffsetMin`) dans HEARTBEAT_ACK et AUTH_OK : l'horloge du bandeau
  (Sentinel 4, OSC) et l'heure des notes / messages OSC affichent l'heure locale du PC serveur, même
  si le fuseau d'une tablette est mal réglé.

## 2026-11-28 — v2.0.47

- Incident à bord (PC DESKTOP-T4UB014) : après la mise à jour v2.0.44, un ancien ZIP v2.0.39 a été
  choisi dans CONFIG > MISE À JOUR → retour en v2.0.39 (anciens PIN 1001…, l'app envoyant 100001 était
  refusée). Garde-fous : la mise à jour depuis l'appli refuse un ZIP plus ancien que la version
  installée ; METTRE_A_JOUR.bat demande confirmation (O/N) dans ce cas.
- Reprise de l'ancien `%LOCALAPPDATA%\LCC_Sentinel\pins.json` : les codes par défaut (OSC 300003)
  sont appliqués s'ils ne sont pas déjà pris par un autre poste.
- Nouvel outil `DIAGNOSTIC_SERVEUR.bat` (+ `lanceur/diagnostic.ps1`) : rapport texte sur le Bureau
  (dossier, version, Python et modules, ports, processus, journaux, essai de démarrage sur ports de
  test), sans les codes PIN.

## 2026-11-28 — v2.0.46

- PIN de la tablette OSC : 300003 par défaut (`DEFAULT_PINS`), donné à la création du code (s'il
  n'est pas déjà pris), renouvelable ensuite depuis la console.
- CONFIG > PROFIL du poste BRIDGE : bloc « CODES PIN DES POSTES » (bouton AFFICHER, re-masqué au
  bout de 60 s). Nouvelle route `/api/pins` : répond uniquement au PIN BRIDGE (ou au PC serveur) ;
  un PIN faux compte dans le blocage anti force brute.
- Service workers Sentinel 4 / Mustering : `/api/…` n'est plus mis en cache (les codes PIN seraient
  restés dans le cache du navigateur ; la liste des fichiers de listes pouvait être périmée).
  Réponses JSON du serveur en `Cache-Control: no-store`.

## 2026-11-28 — v2.0.45

- Fichier des PIN déplacé dans le dossier du logiciel : `CODES_PIN_POSTES_LCC_SENTINEL.json`
  (ligne d'explication + nom des postes, lisible au Bloc-notes). Repris automatiquement de l'ancien
  `%LOCALAPPDATA%\LCC_Sentinel\pins.json` au premier démarrage (mêmes codes). Jamais servi sur le
  réseau, exclu des mises à jour (ZIP et METTRE_A_JOUR) et de Git ; repli sur l'ancien emplacement
  si le dossier n'est pas modifiable. Filtre web renforcé : les variantes Windows d'un nom
  (point / espace final, `::$DATA`) ne contournent plus le blocage (PIN, clé du certificat, état).

## 2026-11-28 — v2.0.44

- Réorganisation de la page CONFIG (SYSTEM SETTINGS) : les sous-sections de l'ancien « ONGLET 2 »
  deviennent des onglets à part entière ; LISTES, LOG, RAPPORT, OSC et B.BOX sortent de la barre latérale
  et deviennent des onglets de CONFIG (les pages elles-mêmes sont inchangées, une barre d'onglets
  unique est déplacée en tête de la page affichée).
- RESET AFTER DRILL + RESET CRUISE fusionnés en un seul bouton RESET qui remet tout à zéro, listes
  CREW / PAX comprises, puis propose de recharger les listes au redémarrage.
- Page LISTES simplifiée : l'Overview n'affiche plus que CREW / PAX on board et deux boutons
  IMPORT CREW LIST / IMPORT PAX LIST ; après un import, la vue « processed data » de cette liste
  s'ouvre (une vue séparée pour CREW et pour PAX). Nouveaux sous-onglets « Manual backup count »
  (saisie + SAVE AND ACTIVATE) et « Files & distribution » (source active, archives, sauvegarde
  serveur, répartition PAX LB01/LB03, allocation des embarcations — anciens blocs de l'Overview).
- Import XLS (manifestes CREW / PAX du bord) : lecture des colonnes par position. L'ancienne lecture
  « compactée » décalait les colonnes dès qu'un champ était vide (nationalité, cabine crew fausses)
  et comptait les lignes de total « Passenger [acc. SOLAS…] » / « Persons total… » comme 2 PAX en trop.
  Ces lignes (et « Total Crew: ») sont ignorées. Vérifié sur tous les fichiers de
  X:\3-SAFETY\16 - Logiciel Questionnaires\Listes CREW&PAX (PAX251126 : 155 PAX).
- Assembly PAX : liste des cabines A mise à jour (`PAX_ASSEMBLY_A_CABINS`, 739 et 754-757 ajoutées),
  toute autre cabine valide → B, préfixe « S » traité comme le numéro. Plus d'affectation A/B
  « au hasard » (fallback une ligne sur deux) pour une cabine inconnue. L'app Mustering répartit
  désormais les PAX selon l'assembly calculée par Sentinel 4.
- PROCESSED DATA : changer une cabine recalcule enfin l'assembly et le lifeboat (avant, l'assembly
  calculée était figée comme « manuelle ») ; seul un muster choisi à la main prime sur la cabine.
- FIRE > SITUATION > FIRE LOCATION : le local saisi (ou choisi avec 📍) s'affiche sur la carte
  PONT DU FEU avec un overlay rouge « 🔥 FIRE » (affichage seul, l'état de zone de PLANS n'est pas
  modifié). Le mode AUTO du mini-plan ne fonctionnait pas (`window.FireDeckMiniMap` n'existe pas,
  le module est un `const`) et un changement de pont pendant le chargement de l'image était perdu.
- Icônes de plan OSC ⇄ Sentinel 4 : les deux apps n'utilisaient pas le même repère (OSC : x/y =
  pixels de l'écran de la tablette + sx/sy = plan ; Sentinel : x/y = plan). Une icône posée sur une
  app apparaissait hors du plan / au mauvais endroit sur l'autre. Format commun : x/y = coordonnées
  du plan (Sentinel convertit les anciens marqueurs sx/sy). L'OSC traite désormais
  PLAN_TACTICAL_UPDATE (avant : icône vue seulement au prochain état complet, et risque d'effacement
  par le STATE_SYNC de la tablette).
- Page MUSTER : retour de ADA TEAM (132 306 307 629 630 920 921 922) et ADMIN TEAM (303 310),
  avec COMPLETE / MISSING / présence par personne, synchronisées et reliées aux listes teamADA /
  teamAdmin de l'app Mustering. Elles n'apparaissent ni sur la page FIRE ni au Meeting Point de l'OSC.
- PIN : le poste BRIDGE a toujours le PIN 100001 (`FIXED_PINS` dans sentinel_server.py), réimposé
  au démarrage même si pins.json en contient un autre, non renouvelable depuis la console (« PIN
  fixe »). Les autres postes gardent leur PIN aléatoire ; un poste qui avait 100001 en reçoit un nouveau.

## 2026-07-27

- Mise en place de la structure de documentation (`.ai/MASTER_WORKFLOW.md`, `docs/`,
  `SESSION.md`) pour permettre une reprise de session sans perte de contexte.
- Travail en cours (non commité) : correctif d'une erreur au début de l'embarquement, en vue
  du bump v2.0.26 → v2.0.27 (voir `versions/CHANGELOG.txt` ligne 27 et `SESSION.md`).

## Historique antérieur (résumé depuis `versions/CHANGELOG.txt`)

- v2.0.0 → v2.0.20 (2026-03-29 → 2026-04-16) : mise en place initiale, adaptation tablette OSC
  11 pouces, démo bridge, corrections Abandon/Lifeboat/rapport, ajout des plans, premiers
  drills, correction du nombre de lifeboats.
- v2.0.20 → v2.0.24 (2026-04-29 → 2026-04-30) : cycle de drills généraux d'équipage et
  corrections associées, préparation GCD AFFMAR.
- v2.0.24 → v2.0.25 (2026-05-12) : remise en service du serveur local (`sentinel_server.py`).
- v2.0.25 → v2.0.26 (2026-05-19) : mise à jour du 19/05/2026.
- v2.0.26 → v2.0.27 (2026-07-27) : correctif erreur début embarquement (en cours).
