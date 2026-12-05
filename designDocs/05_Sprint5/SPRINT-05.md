# Sprint 05 : la « zone de demande » — parler ou taper, l'agent dessine

> **Statut : plan mis de côté, non implémenté (décision du propriétaire, 2026-12-05).** Le serveur MCP de GreenBoard
> suffit : les enseignants utilisent l'agent de leur choix, de préférence une application de bureau (OpenCode Desktop,
> Claude Desktop, Codex, Antigravity…), dont beaucoup savent déjà dicter à la voix, et cet agent dessine sur le tableau
> par MCP (parcours 1 ci-dessous). Ce document reste la référence si la fonctionnalité est reprise dans une version
> future ; recommencer alors par la tranche 05.0 (les vérifications sur OpenCode datent de la version 2.1.2).

## Objectif

Dans GreenBoard, une **zone de demande** où l'enseignant **tape ou dicte** (micro) ce qu'il veut voir au tableau, corrige
le texte si besoin, puis appuie sur **Lancer** : un agent IA reformule la demande, dessine l'illustration et la pose sur
la page ouverte, sans quitter GreenBoard ni changer de fenêtre devant la classe.

**Terminé quand :** sur un poste avec OpenCode installé et connecté, l'enseignant ouvre la zone (Ctrl+K), maintient le
bouton micro (ou F4) et dit « dessine le cycle de l'eau avec les flèches et les légendes », relâche, relit le texte
transcrit, appuie sur Lancer ; la zone affiche « Je vais dessiner : … » puis les étapes, et l'illustration apparaît sur
la page. Un Ctrl+Z la retire d'un coup. Sans micro ni modèle de reconnaissance vocale, la même chose fonctionne au clavier.

## Ce qu'il faut trancher d'abord (argumenté)

### A1. Deux parcours, pas un : agent de bureau **ou** zone de demande

Les agents « de bureau » (Claude Desktop, Codex, Antigravity, OpenCode Desktop…) sont des **fenêtres** : GreenBoard ne
peut pas leur envoyer une demande, il n'existe pas d'interface pour cela. Ils ne peuvent que **venir à GreenBoard** par
le serveur MCP, ce qui fonctionne déjà depuis le sprint 1. D'où deux parcours complémentaires :

| | **Parcours 1 : conversation dans l'agent de bureau** | **Parcours 2 : zone de demande dans GreenBoard (ce sprint)** |
|---|---|---|
| Où l'enseignant parle | Dans la fenêtre de l'agent (beaucoup ont déjà la dictée vocale) | Dans GreenBoard, au tableau |
| Agents | Tout client MCP : Claude Desktop, Codex, Antigravity, OpenCode Desktop, Cursor… | Agents pilotables en arrière-plan par **ACP** : OpenCode (recommandé), Claude Code, Codex CLI, Gemini CLI… |
| Code à écrire | Aucun : documentation et configuration (aide F1, site) | Ce sprint |
| Point fort | Conversation riche, l'enseignant prépare son cours chez lui | Rien à faire changer de fenêtre au vidéoprojecteur ; une commande vocale, un résultat |

**Recommandation :** conseiller aux enseignants **un agent de bureau pour préparer** (parcours 1, déjà possible) et
**la zone de demande pour la classe** (parcours 2). Le moteur recommandé de la zone est **OpenCode** : gratuit, modèles
gratuits disponibles, protocole ACP intégré. Si l'enseignant a installé OpenCode Desktop, il faut que la commande
`opencode` soit aussi disponible (à vérifier en 05.0 : livrée avec l'application ou installée à part).

### A2. Un protocole, pas une intégration par produit : ACP

Demander « OpenCode surtout, les autres aussi » revient à choisir **l'Agent Client Protocol (ACP)** : JSON-RPC sur
stdio, standard, déjà parlé par OpenCode (`opencode acp`), Claude Code et Codex (adaptateurs ACP), Gemini CLI. Plutôt que
d'analyser la sortie texte de chaque outil (`opencode run --format json`, `claude -p` : formats différents qui changent
d'une version à l'autre), GreenBoard parle ACP à **n'importe quel** agent : un profil = une commande + des arguments.

Vérifié sur ce poste (OpenCode 2.1.2, 2026-12-05) : `initialize` répond (capacités MCP, images, sessions), et
`session/new` **accepte le serveur MCP GreenBoard passé dans la requête**. Donc :
- **Aucune modification de la configuration personnelle de l'enseignant** : GreenBoard injecte son propre serveur MCP à
  chaque session.
- La session renvoie la **liste des modèles** (dont une douzaine de modèles gratuits OpenCode) : le choix du modèle se
  fait depuis les Réglages de GreenBoard.

### A3. « Transcrire puis reformuler » : une seule étape d'IA, pas deux

Ajouter un appel d'IA rien que pour reformuler doublerait l'attente et le coût, et ajouterait une source d'erreur. À la
place :
1. **La transcription arrive dans la zone, modifiable** : l'enseignant corrige le mot mal entendu avant de lancer. C'est la
   meilleure protection contre les erreurs de reconnaissance, et c'est exactement la zone « taper ou parler » demandée.
2. **L'agent reformule lui-même**, dans la même requête : sa consigne l'oblige à commencer par une ligne
   « Je vais dessiner : … », affichée en tête de la zone avant toute pose.
3. Option dans les Réglages, **« Confirmer avant de dessiner »** : l'agent s'arrête après la reformulation, et le bouton
   devient « Dessiner ». Désactivée par défaut, parce qu'en classe la vitesse compte et qu'un mauvais dessin se retire
   d'un Ctrl+Z.

### A4. Reconnaissance vocale locale (Whisper), pas un service en ligne

| Option | Français | Hors ligne | Confidentialité | Verdict |
|---|---|---|---|---|
| **whisper.cpp via Whisper.net** (MIT) | Très bon, accents compris ; arabe et anglais en plus | Oui | Le son ne quitte pas le PC | **Retenu** |
| `Windows.Media.SpeechRecognition` | Dépend des modules de langue et d'un réglage de confidentialité en ligne | Partiel | Microsoft | Non |
| API en ligne (OpenAI, Azure…) | Bon | Non | Voix d'élèves envoyée à un tiers | Non (clé, coût, RGPD) |

Le modèle n'entre **pas** dans l'installateur (87 Mo aujourd'hui) : il est téléchargé au premier usage (modèle `base`,
environ 150 Mo, par défaut ; `small`, plus précis, en option), avec une empreinte SHA-256 vérifiée, puis tout fonctionne
hors ligne.

### A5. Micro : appuyer pour parler, jamais d'écoute permanente

Une salle de classe est bruyante et la voix des élèves est une donnée personnelle. Le micro n'écoute **que** pendant que
le bouton (ou F4) est maintenu, ou entre deux clics en mode bascule. Témoin visible pendant l'écoute, durée maximale de
60 s, son gardé en mémoire uniquement le temps de la transcription, jamais enregistré sur disque.

### A6. L'agent n'a le droit que de dessiner

Un agent comme OpenCode peut normalement lancer des commandes et modifier des fichiers : inacceptable sur le PC d'une
salle de classe. Plusieurs barrières :
- GreenBoard se déclare client **sans système de fichiers ni terminal** (`clientCapabilities` à `false`) ;
- à chaque `session/request_permission`, il **accepte uniquement les outils du serveur `greenboard`** et refuse tout le reste ;
- l'agent tourne dans un dossier dédié et vide (`%LOCALAPPDATA%\GreenBoard\agent`) avec une configuration qui refuse
  shell, édition et accès web (à valider en 05.0 : il faut vérifier que les outils intégrés d'OpenCode passent bien par la
  demande d'autorisation, sinon c'est la configuration du dossier qui doit les couper).

### A7. Une session par page, pour pouvoir enchaîner

« Ajoute une deuxième résistance », « agrandis la légende » : ces suites n'ont de sens que si l'agent se souvient de la
demande précédente. La zone garde **une session ACP par page** (onglet). Un bouton « Nouvelle conversation » remet à zéro.

## Décisions

| # | Question | Décision |
|---|---|---|
| D1 | Parcours | Parcours 1 (agents de bureau via MCP) documenté ; parcours 2 (zone de demande) construit dans ce sprint. |
| D2 | Protocole agent | ACP (JSON-RPC stdio). Profils : OpenCode (défaut, `opencode acp`), Claude Code, Codex CLI et Gemini CLI (adaptateurs), « commande personnalisée ». |
| D3 | Rendu | Le serveur MCP existant (`get_board`, `preview_svg`, `draw_svg`…), injecté par `session/new`. Aucun nouveau protocole côté tableau. |
| D4 | Reconnaissance vocale | Whisper.net hors ligne, modèle téléchargé au premier usage (empreinte vérifiée), français par défaut, détection automatique possible. |
| D5 | Capture | NAudio, 16 kHz mono, appuyer pour parler (bouton ou F4) ou bascule, 60 s au plus, rien sur disque. |
| D6 | Reformulation | Par l'agent, première ligne « Je vais dessiner : … » ; option « Confirmer avant de dessiner » (désactivée par défaut). |
| D7 | Sécurité | Allowlist `greenboard` sur les autorisations, client sans fichiers ni terminal, dossier de travail dédié. |
| D8 | Annulation | Tout ce que pose un lancement = **une** étape d'annulation (`IsGrouping` sur la durée du lancement). |
| D9 | Interface | Panneau ancré en bas du tableau, ouvert par Ctrl+K ou un bouton flottant ; Ctrl+Entrée = Lancer, Échap = Arrêter. |
| D10 | Version | 1.3.0. |

## Sous-sprints (tranches)

Chaque tranche se livre seule : à partir de 05.3, la zone sert déjà au clavier, avant même la voix.

| # | Taille | Travail | Vérifié par |
|---|---|---|---|
| 05.0 | S | **Validation technique (porte de décision).** Prototype console : `opencode acp` + MCP GreenBoard injecté + une vraie demande, puis l'illustration posée. Mesurer le temps et la qualité avec 3 modèles gratuits. Vérifier que bash et l'édition passent par `request_permission` (sinon, configuration du dossier dédié). Vérifier : la commande `opencode` est-elle livrée avec OpenCode Desktop ? Les sessions apparaissent-elles dans OpenCode Desktop ? Vérifier aussi le format de configuration MCP d'OpenCode 2.x utilisé par l'aide (F1). | Note de résultats dans ce document ; on ne continue que si la pose fonctionne. |
| 05.1 | M | **Client ACP** dans `InfiniteCanvas.Core` (net9.0) : JSON-RPC sur flux, `initialize`, `session/new` (avec mcpServers), `session/prompt`, flux `session/update` (texte, appels d'outils, plan), `session/cancel`, politique d'autorisation (allowlist), lecture des modèles (`configOptions`). | Tests xUnit avec un faux agent en mémoire : échange complet, autorisation refusée hors `greenboard`, annulation, agent qui meurt en cours de route. |
| 05.2 | S | **Profils d'agent et réglages** : `AppSettings` (profil, commande, modèle, langue, micro, mode d'écoute, confirmation), détection d'`opencode` dans le PATH, dossier `%LOCALAPPDATA%\GreenBoard\agent` et sa configuration restrictive, onglet « Assistant » dans les Réglages (choix du modèle après un test de connexion). | Tests de `Normalized()` ; test de connexion réel depuis les Réglages. |
| 05.3 | M | **Zone de demande, au clavier.** Panneau : texte multiligne, Lancer / Arrêter, ligne d'état qui affiche au fil de l'eau « Je vais dessiner : … » puis les étapes (« Lecture du tableau », « Aperçu », « Pose »), historique des dernières demandes, « Nouvelle conversation ». Préambule envoyé avec chaque demande (rôle, langue, page active et son fond, règle de reformulation). Session par page, annulation groupée. | Tests du préambule et du regroupement d'annulation ; de bout en bout avec OpenCode. |
| 05.4 | S | **Capture micro** : NAudio `WaveInEvent` 16 kHz mono, bouton micro maintenu ou bascule, F4, vumètre, coupure à 60 s, choix du périphérique, message clair si Windows bloque le micro (Paramètres › Confidentialité › Microphone). | Test du tampon et de la coupure à 60 s ; essai manuel avec un casque et le micro intégré. |
| 05.5 | M | **Reconnaissance vocale** : `ISpeechToText` (Core) ; implémentation Whisper.net dans un nouveau projet `InfiniteCanvas.Speech` ; gestionnaire de modèles (téléchargement avec progression, SHA-256, reprise, suppression), transcription dans la zone, modifiable avant Lancer. | Test sur un WAV français de référence généré par synthèse vocale Windows (correspondance approximative des mots) ; mesure de la durée sur un PC d'établissement. |
| 05.6 | S | **Confirmer avant de dessiner** : l'agent s'arrête après « Je vais dessiner : … », le bouton devient « Dessiner », puis la même session continue. | Test du flux en deux temps avec le faux agent. |
| 05.7 | S | **Robustesse** : agent absent ou non connecté (message « lancez `opencode auth login` », à partir de `authMethods`), délai dépassé, un seul lancement à la fois, GreenBoard fermé = processus de l'agent arrêté (Job object), canal MCP indisponible. | Tests unitaires des cas d'erreur ; essai : tuer l'agent pendant une pose. |
| 05.8 | S | **Aide, site, version** : onglet Assistant de l'aide (les deux parcours, recommandations par agent), onglet Raccourcis (Ctrl+K, F4, Ctrl+Entrée), mention sur le site vitrine, `AGENTS.md`, `<Version>` 1.3.0, installateur (sans modèle Whisper), release. | Lecture ; installateur 1.3.0 sur un poste neuf. |

Ordre : 05.0 → 05.1 → 05.2 → 05.3 (première livraison utile, au clavier) → 05.4 → 05.5 (la voix) → 05.6 → 05.7 → 05.8.

## Risques

| Risque | Effet | Parade |
|---|---|---|
| Les modèles gratuits dessinent mal ou lentement | Mauvaise impression en classe | Mesure en 05.0 ; modèle recommandé présélectionné ; aperçu (`preview_svg`) déjà imposé par les consignes du serveur MCP. |
| Les outils intégrés de l'agent contournent les autorisations | Commandes lancées sur le PC | Porte de décision 05.0 ; configuration restrictive du dossier dédié ; client sans terminal. |
| Whisper trop lent sur un vieux PC | Attente après la dictée | Modèle `base` par défaut ; afficher la progression ; le clavier reste toujours possible. |
| ACP évolue (protocole jeune) | Incompatibilité avec une version d'OpenCode | Version du protocole négociée dans `initialize` ; tests avec un faux agent ; version d'OpenCode testée notée dans l'aide. |
| Le micro est bloqué par Windows ou par la politique de l'établissement | Pas de dictée | Message explicite avec le chemin du réglage ; le clavier marche sans micro. |

## Hors périmètre

- Mot d'activation (« Dis GreenBoard… ») et écoute permanente : refusé pour la confidentialité (A5).
- Lecture à voix haute des réponses de l'agent.
- Reconnaissance vocale en ligne, clés d'API gérées par GreenBoard.
- Piloter les fenêtres des agents de bureau (impossible, voir A1) : ils restent sur le parcours 1.
- Agent intégré à GreenBoard (appel direct d'une API de modèle) : on s'appuie sur l'agent de l'enseignant.

## Avancement

Non démarré : sprint mis de côté le 2026-12-05 (voir le statut en tête). Seule vérification faite : la sonde ACP
`initialize` + `session/new` avec le serveur MCP GreenBoard injecté, réussie sur OpenCode 2.1.2, sans appel de modèle.
