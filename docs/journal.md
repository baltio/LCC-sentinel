# Journal de développement

Historique des sessions et des changements réalisés. Le détail des bumps de version
applicative reste dans `versions/CHANGELOG.txt` (source exhaustive) — ce journal résume le
contexte et les décisions de chaque session, ce que le changelog ne capture pas.

## 2026-12-03 — v2.0.62

- LOG — types (filtre) : liste construite d'après le LOG (types connus + types reçus d'autres
  applis), avec compteurs. ALL coche tout, NONE décoche tout (avant : NONE = aucun filtre = tout
  affiché). Choix mémorisé par poste (`oe_log_cat_excluded`), un type nouveau arrive coché.
  « ALARM (début / fin) » n'était jamais écrit dans le LOG : c'est maintenant le filtre des lignes
  « X ACTIVATED » / « X — END OF ALARM », quelle que soit leur catégorie.
- LOG — corrections : le filtre était perdu à chaque nouvelle entrée (`render()` affichait tout) ;
  tri par heure sur l'horodatage complet (et non « HH:MM:SS », faux sur plusieurs jours), tri
  utilisateur / action / catégorie puis du plus récent au plus ancien ; ✕ EFFACER enregistre le LOG
  vidé (il revenait au rechargement) ; deux entrées dans la même milliseconde avaient le même id
  (sélection commune, et l'une écartée comme doublon sur les autres postes) → id unique croissant.
- LOG — lignes : boutons ☑ TOUT (lignes affichées) et ☐ AUCUN, nombre de lignes cochées affiché.
- LOG — 📦 EXPORTER LOG : tout le LOG en cours dans un fichier archive .json (format des ARCHIVES,
  rapport compris). ⬆ IMPORTER LOG : .json (archive, export JSON) ou .csv Sentinel → « AJOUTER AUX
  ARCHIVES » (LOG en cours inchangé) ou « FUSIONNER » dans le LOG en cours (doublons ignorés, ordre
  chronologique). `LogArchiveModule.buildArchive` / `storeArchive` partagés avec l'archivage.
- Équipe posée sur le plan : ligne LOG « TEAM: Location -> … » en catégorie FIRE, sans le préfixe
  « OSC — » (`OSCModule.updateLoc(..., { fromPlan: true })`).
- Témoin de synchro par poste : le serveur joint à chaque HEARTBEAT_ACK (5 s) l'âge du dernier
  message de chaque poste (`seenAgoS`) et de sa dernière donnée (`dataAgoS`). Liste des postes
  (panneau réseau et CONFIG > RÉSEAU) : « à jour · vu il y a 3 s · dernière donnée 13:02:11 »,
  « ⚠ muet depuis … » (orange > 25 s, rouge > 60 s) ; barre du haut « 3 poste(s) · ⚠ 1 muet(s) ».
  Nécessite le nouveau sentinel_server.py (ancien serveur : affichage d'avant).
- Test automatique : `TESTER_APPLI.bat` / `lanceur/smoke_test.py` — ouvre les 3 applis dans
  Chrome/Edge sans fenêtre, passe sur chaque page, relève les erreurs JavaScript, contrôle LOG /
  filtre / import-export / équipes / rapport, captures dans %TEMP%\sentinel_smoke. À lancer avant
  chaque version.

## 2026-12-03 — v2.0.61

- Interface Noël (HOME) : suppression des flocons animés (canvas à 20 i/s retiré, plus aucune boucle
  JavaScript). Nouveau paysage fixe en SVG (`ChristmasTheme.sceneSvg`) : phare rouge et blanc enneigé
  dont le feu clignote et dont le faisceau alterne gauche / droite (animation CSS en paliers), sapin
  avec neige sur les branches, cadeaux, sol en congères, flocons posés dans le ciel. Seules animations
  restantes : guirlande et feu du phare (opacité, arrêtées hors de la page HOME).

## 2026-12-03 — v2.0.60

- FIRE : historique des déplacements des équipes. Chaque nouvelle position d'une FIRE TEAM ou
  PROTECTION TEAM ajoute une ligne horodatée « 📍 lieu » dans la liste des événements de sa card
  (`CharcotSentinel.teamLocationNote`), quelle que soit la source : saisie dans Location, 📍 sélection
  sur plan, icône de l'équipe (F1-F4 / P1-P4) posée ou déplacée sur le plan (PONT DU FEU ou PLANS, via
  `syncTeamLocationsFromMarkers`), page OSC. Même lieu ressaisi ou effacé : pas de ligne. Notes
  horodatées à l'heure synchronisée (`FireModule.nowMs`) et propagées aux autres postes (`touch
  'notes'`). La ligne « … : Location -> … » du LOG général est inchangée.

## 2026-12-03 — v2.0.59

- ABANDON : la liste PAX d'une carte Lifeboat (📋 de la section PAX) a la même bascule
  ☰ NAME LIST / ▦ COMPACT que la liste CREW (`craftPopupMode` partagé). NAME LIST : cabine · noms
  (liste PAX importée) + Present / Missing (« Missing + » ajoute un absent si la cabine a plusieurs
  PAX) ; COMPACT : pastille par cabine qui boucle 0 → 4 absents. Les absents PAX restent comptés par
  cabine (`paxCabinCounts`) : l'ancienne grille basculait `missingPaxEntries`, jamais relu pour les
  PAX, et n'affichait donc pas l'état.
- RAPPORT : plus aucune entrée SYSTEM / NETWORK (connexions, archives, réglages), quelle que soit
  la source (LOG en direct, filtre, archive).
- RAPPORT : carte PÉRIODE DU RAPPORT. Le LOG n'est vidé que par le RESET complet (qui efface aussi
  les listes) et contient donc souvent plusieurs drills. Début :
  - Auto (défaut) : dernière alarme « … ACTIVATED » déclenchée alors qu'aucune autre n'était active
    (« … — END OF ALARM » et la remise à zéro des urgences ferment l'épisode) ;
  - Heure choisie : à partir de (date + heure), jusqu'à (facultatif) ;
  - Tout le journal ;
  - ▶ DÉPART = MAINTENANT : nouveau drill sans RESET.
  Appliquée aussi à l'archivage du rapport et à la comparaison avec les drills archivés.
- RESET : conserve aussi `oe_ui_xmas` et `oe_report_thresholds` (réglages du poste).

## 2026-12-03 — v2.0.58

- Rapport de drill — exploitation des données (`ReportAnalytics`, carte ANALYSE DU DRILL, sections
  cochables, ajoutées aux exports dans l'ordre : tableau principal → temps clés → SOLAS → absents &
  victimes → chronologie → équipements → comparaison → plans → signatures → annexe participation) :
  - Export Word / PDF à la mise en forme des rapports du bord : Arial 12, libellés gras / valeurs
    italiques, TYPE OF DRILL sur fond rouge, annonces gras-italique avec « CODE BRAVO » blanc sur
    rouge (« CODE DELTA » blanc sur bleu 00B0F0), code couleur des équipes (feu / absents / victimes
    rouge, protection orange ED7D31, LSA / évacuation / OSC vert 00B050, médical violet 7030A0,
    machine FFC000), « Fire is OUT » en gras, en-têtes des signatures grisés D9D9D9. Colorisation
    commune Word / PDF (`ReportAnalytics.richLine`). Icônes optionnelles par type de ligne (📢 🚨 🧯 🏁
    ⚠️ 🧑‍🚒 🚑 ⛴ 🚪 🛡 👥 💧 🚧).
  - Temps clés (alarme, annonces, 1re / dernière équipe complète, BA, évacuation, Fire is OUT, fins,
    assemblées, embarcations) avec le temps écoulé depuis l'alarme.
  - Contrôle SOLAS 3.5.2 / 3.4.1 : preuve cherchée dans le LOG, statut modifiable (fait / non fait /
    N/A), « to check » sinon.
  - Absents (fonction depuis la liste d'équipage : « missing #217 (Reeferman) », ajoutée aussi dans la
    séquence) avec durée jusqu'à « present » / équipe complète ; victimes avec délai de prise en charge.
  - Équipements à remettre en état (SOLAS 3.5.3) : BA par équipe feu + durées O₂, Ultrafog, NOVEC,
    DCP, pompes, QCV, portes, ventilation, électricité, embarcations lancées.
  - Chronologie des équipes (image canvas, statuts colorés, annonces / fin en pointillés).
  - Brouillon de débriefing (bouton ⚙ Brouillon auto) par règles à seuils réglables
    (`oe_report_thresholds`) : équipe complète, toutes équipes, O₂, prise en charge victime, absent.
  - Comparaison avec les 5 derniers drills du même type archivés (moyenne, écart).
  - Annexe participation : équipage × statut MUSTER / ABANDON / DRILL EXCUSED.
  - Capture du plan automatique à la 2e annonce ; plans numérotés « Plan n » et référencés dans la
    séquence (« see plan n »).
  - Archivage : le formulaire du rapport est stocké dans l'archive du LOG, les captures dans
    IndexedDB `oe_report_archives` ; 📝 RAPPORT depuis une archive propose de le restaurer.
- Interface Noël (CONFIG > AFFICHAGE, `oe_ui_xmas`, réglage du poste) — page HOME uniquement :
  guirlande qui scintille (opacité en paliers), sapin, cadeaux, lueur chaude, vœux dans le bandeau,
  cartes « enneigées », neige sur un seul canvas à 20 i/s mise en pause hors de HOME / onglet caché.
  Mesuré : 0,023 ms par image (~0,05 % de processeur), contre ~25 % pour l'ancienne neige DOM.

## 2026-12-03 — v2.0.57

- Moments clés du drill (`DrillEvents`, page FIRE colonne checklist + page ABANDON) :
  - Checklist « Activate Emergency Alarm + announcement » / « Second announcement » : le LOG reçoit
    le texte de l'annonce composé depuis la situation, format des rapports : `1st Announcement by
    OOW: "For drill x3, CODE BRAVO x3, location <local> – DK5 MVZ3 x3". First actions done by OOW.`
    et `2nd Announcement by Staff Captain: "…, meeting point …, staircase Bravo & Charlie available,
    fire locker 1 not available, MVZ 4 Deck 6, 5 & 4 to be evacuated."`. Bouton DRILL / REAL
    (`oe_drill_mode`) : « For drill » retiré en incident réel.
  - 🔥 FIRE IS OUT : ligne seule (le drill peut continuer : recherche de victimes, refroidissement).
  - 🏁 END OF CODE BRAVO (fin de l'exercice / de l'incident) ; 🏁 END OF GENERAL CREW DRILL (page
    ABANDON), écrit aussi automatiquement quand tous les lifeboats disponibles sont LAUNCHED.
    Rapport : TIME OF THE END = ce marqueur (Fire seul → CODE BRAVO ; avec General crew → General).
- Captures du plan pour le rapport (`FireDeckMiniMap.captureImage`, `ReportSnapshots` en IndexedDB,
  locales au poste) : pont entier 2400 px, zones colorées, local en feu, icônes d'équipes ; 📸 PLAN
  (légende demandée), automatique à FIRE IS OUT et END OF CODE BRAVO. Rapport : section PLAN
  SNAPSHOTS (légende, inclure / exclure, supprimer), images dans le PDF et le .docx (après le
  tableau, avant les signatures, comme les photos des rapports Word). NOUVEAU RAPPORT les efface.
  `_computeCrop` factorisé depuis `render`.
- LOG : libellés d'équipes au style des rapports (`CharcotSentinel.teamStatusText` : « Engine Team
  complete », « First Intervention: missing #217 », « FIRE TEAM ALPHA: on BA (O₂ chrono started) ») ;
  plus de « Navigation → PAGE » ; statut d'embarcation venu d'une tablette écrit une seule fois ;
  lancement d'un lifeboat en paire écrit une seule fois.
- Rapport : lignes de pointage individuel (#123 present, PAX … boarded…) hors séquence (restent dans
  le LOG), sauf absents / victimes ; champs pré-remplis non retouchés mis à jour avec les données
  (`form._auto`).
- Tests : copie de l'app servie par un petit serveur HTTP local + Chrome headless en temps réel (le
  temps virtuel de `--virtual-time-budget` ne laisse pas décoder le plan général).

## 2026-12-03 — v2.0.56

- Revue de ce qui est écrit dans le LOG (129 appels `CharcotSentinel.log`), pour la séquence du
  rapport de drill. Corrigé :
  - Champs de situation FIRE (lieu, meeting point, ventilation, Ultrafog, QCV, électricité,
    casualties) : le LOG n'écrivait que « Fire Sit — fire-xxx: updated at hh:mm:ss » à la 1re frappe,
    jamais la valeur. Désormais `FireSit.logFieldValue` écrit « Fire location: Main Galley – Deck 5
    MVZ 3 », « Meeting point: … », « Ventilation stopped[: zones] »… 2,5 s après la dernière saisie,
    une fois par valeur (`_loggedValues`, vidé au reset croisière). Plus de ligne « updated at ».
  - Zones d'évacuation : « Evacuation DK 4 MVZ 4: IN PROGRESS / EVACUATED / removed », « Evacuation
    zones: reset » (rien n'était écrit avant).
  - Alarmes : « CODE BRAVO ACTIVATED » / « CODE BRAVO — END OF ALARM » (code du bord depuis
    OE_CONFIG.emergencyCodes) en catégorie FIRE / FLOOD / MUSTER / ABANDON… au lieu de SYSTEM, qui
    les excluait du rapport. Effet de bord voulu : diffusées aux autres postes (LOG_ENTRY) ; la
    réception distante (`activateAlarmLocal`) ne logue pas, donc pas de doublon.
  - NOVEC en anglais.
- Vérifié en Chrome headless (copie de l'app + script) : séquence attendue, pas de doublon sur
  valeur identique.

## 2026-12-03 — v2.0.55

- CONFIG > RAPPORT refait sur le modèle des rapports Word du bord (exemples CODE BRAVO 09-10 à 20-11
  et CODE DELTA + GENERAL CREW 03-11) : texte SOLAS (§3.5 fire / §3.4.1 abandon selon le type),
  DATE / TIME, SHIP POSITION, OFFICERS IN CHARGE (Staff Captain + Safety Officer), TYPE OF DRILL
  (« FIRE DRILL – <LOCAL> »), SCENARIO, STARTING SEQUENCE, IMMEDIATE ACTIONS, MEETING POINT,
  EVACUATED ZONE, ACCESS CONTROL (Delta / General crew seulement), EXCLUDED FROM DRILL, SEQUENCE
  OF THE DRILL (`HHhMM: texte`), TIME OF THE END OF THE DRILL, DEBRIEFING / FEEDBACK, SUGGESTIONS,
  signatures Safety Officer / Staff Captain / Master. Rapport en anglais, interface en français.
- Décisions : EXCLUDED FROM DRILL = DRILL EXCUSED + crew ASHORE (`AbandonModule.crewDirectory`) ;
  STARTING SEQUENCE = cases (Smoke detector / Manual call point / Call 8888 / Ultrafog / Second
  detection / Flooding sensors) qui composent la phrase + texte libre ; export Word .docx (OOXML
  généré dans le navigateur, zip sans compression, sans librairie) + PDF à l'impression.
- Pré-remplissage des champs vides seulement, depuis la page FIRE (lieu + DECK/MVZ, meeting point,
  zones d'évacuation regroupées par MVZ, FSD fermés, Ultrafog) / FLOOD (lieu, meeting point) et le
  LOG (séquence hors SYSTEM / NETWORK et hors « Fire Sit — …: updated at »). Bouton ↻ par champ
  pour recalculer, « RE-PRÉ-REMPLIR (écrase) », « NOUVEAU RAPPORT » (garde les noms).
  Formulaire conservé dans `localStorage` (`oe_report_form_v2`). Tableau du journal : écran seulement.
- À faire : revoir quelles actions de l'interface sont écrites dans le LOG (qualité de la séquence).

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
