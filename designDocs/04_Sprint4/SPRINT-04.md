# Sprint 04 : site vitrine, 500 numéros de série, version 1.2.0

## Objectif

Donner à GreenBoard une vitrine publique sur le web (Render), un vrai système de numéros de série (impossible à
fabriquer à partir du code public), et publier la version **1.2.0** téléchargeable depuis le site. Modèle :
l'espace de travail `D:\05_Payroll_Calculator_Lazhar` (PayrollCalculator + site + dossier de licences).

**Terminé quand :** le site Render sert l'accueil, la page de téléchargement, le contact et les mentions légales ;
le bouton « Télécharger » récupère `GreenBoard-Setup.exe` 1.2.0 depuis la release GitHub du dépôt du site ; la
1.2.0 n'accepte que les 500 numéros générés ; un push sur `main` du dépôt du site le redéploie.

## Décisions

| # | Question | Décision |
|---|---|---|
| D1 | Organisation | **Trois dossiers** dans `D:\55_GreenBoard_InfiniteCanvas_Project\` (dossier de travail, pas un dépôt) : `GreenBoard\` = ce dépôt (application, public `feridHelali/GreenBoard`), `greenboard-website\` = nouveau dépôt public `feridHelali/greenboard-website`, `GreenBoard-licensing\` = **pas un dépôt**, registre privé des numéros. Lancer Claude Code depuis le dossier parent. |
| D2 | Numéros de série | Format `GB-XXXXX-XXXXX-XXXXX-XXXXX` : 20 caractères Crockford base 32 (100 bits aléatoires, `RandomNumberGenerator`). L'application ne contient que leurs **SHA-256** (`"GreenBoard.serial.v1:" + 20 caractères`), ressource incorporée `Licensing/serials.sha256`. Saisie tolérante : tirets/espaces ignorés, préfixe `GB` facultatif, I/L → 1, O → 0. |
| D3 | Anciennes clés | Les 1 000 clés à somme de contrôle (`installer/cles_licences.txt`) étaient publiques dans le dépôt et fabricables par n'importe qui : **elles sont révoquées**. Le fichier et `gen-cles.ps1` sont supprimés (ils restent dans l'historique git : c'est pourquoi on change d'algorithme, pas seulement de liste). Un poste qui n'a qu'une ancienne clé repasse en mode d'essai (date du premier lancement conservée). |
| D4 | Installateur | La page « Clé de licence » vérifie le numéro contre la même liste d'empreintes (`serials.sha256` embarqué `dontcopy`, `GetSHA256OfString`). Il écrit `licence.json` au format exact que lit l'application (`Key`, dates `null`) : corrige le bogue où la clé saisie à l'installation était ignorée (`"key"` minuscule + dates vides). |
| D5 | Site | **Astro 100 % statique** (comme le site PayrollCalculator), en français, polices auto-hébergées (`@fontsource`), aucun script tiers, CSP à empreintes. Moment fort : **un petit tableau vert interactif** dans la page (craie, couleurs, gomme, fonds quadrillé/ligné) pour « essayer » sans installer. |
| D6 | Téléchargements | **Release GitHub du dépôt du site** (`v1.2.0`), fichiers renommés sans numéro de version (`GreenBoard-Setup.exe`, `SHA256SUMS.txt`) pour que `releases/latest/download/…` vise toujours la dernière. Aucun binaire commité. |
| D7 | Accès | Essai gratuit 30 jours, puis numéro de série demandé par WhatsApp / e-mail. Pas de prix affiché. |
| D8 | Hébergement | Service statique Render créé avec la CLI (`render services create --type static_site`), build `npm ci && npm test && npm run build`, publication `dist`. En-têtes de sécurité (HSTS, X-Frame-Options, nosniff, Referrer-Policy, Permissions-Policy) ; `render.yaml` les documente. |
| D9 | Version | `1.2.0` (csproj `<Version>`), installateur reconstruit par `installer\build-installer.ps1`. |

## Sous-sprints (tranches)

| # | Travail | Vérifié par |
|---|---|---|
| 04.1 | **Espace de travail.** Dépôt déplacé dans `GreenBoard\`, `README.md` du dossier parent, enregistrement MCP mis à jour. | `git status` propre, `claude mcp get greenboard` |
| 04.2 | **Numéros de série.** `tools\generate-serials.ps1` (500 numéros → `..\GreenBoard-licensing\serials-500.csv`, empreintes → `src\InfiniteCanvas.App\Licensing\serials.sha256`) ; `serials*.csv` ignoré par git ; anciennes clés supprimées. | 500 numéros uniques, 500 empreintes |
| 04.3 | **Application.** `LicenseManager` : normalisation + empreinte + liste incorporée ; lecture tolérante de `licence.json` ; `LicenceKeyWindow` accepte la saisie libre. | Tests xUnit (empreinte connue, normalisation, ancienne clé refusée, 500 empreintes valides, JSON de l'installateur relu) |
| 04.4 | **Installateur.** Validation par empreinte dans `GreenBoard.iss`, `licence.json` au bon format. | Compilation ISCC + installation manuelle |
| 04.5 | **Version 1.2.0.** `<Version>` 1.2.0, `build-installer.ps1` (tests → publication → Inno Setup), SHA-256. | `dist\GreenBoard-Setup-1.2.0.exe` |
| 04.6 | **Site : socle.** Astro, `src/config.ts` (site, release, contact, éditeur), `tools/make-brand.mjs` (icônes + `og.jpg` depuis `GreenBoard.png`), thème « tableau vert / craie / ambre » de l'icône. | `npm run build` |
| 04.7 | **Site : pages.** Accueil (héros, chiffres, fonctionnalités, tableau interactif, assistant IA, export, confidentialité, étapes, FAQ, équipe), Télécharger (bouton, SmartScreen, étapes, SHA-256), Contact, Mentions légales, 404. | `npm test` (logique de config/liens), lecture à 360 px |
| 04.8 | **Dépôt + release.** `gh repo create feridHelali/greenboard-website --public`, push, `gh release create v1.2.0 GreenBoard-Setup.exe SHA256SUMS.txt --latest`. Tag `v1.2.0` sur le dépôt de l'application. | `curl -I` des liens `latest/download` |
| 04.9 | **Render.** Service statique créé par la CLI, en-têtes posés, premier déploiement. | L'URL publique répond 200 avec les en-têtes |

## Hors périmètre

- Captures d'écran réelles de l'application (le héros dessine un tableau en SVG/HTML), vidéo de démonstration.
- Prix, paiement, activation en ligne, formulaire tiers, version anglaise du site.
- Signature de code de l'installateur (SmartScreen reste affiché et expliqué).
- Suppression du projet `InfiniteCanvas.Api` (code mort depuis l'abandon du cloud) : sprint suivant.

## Avancement

Sprint terminé le 2026-12-05.

- 04.1 : dépôt déplacé dans `GreenBoard\`, `README.md` du dossier de travail, serveur MCP `greenboard` ré-enregistré
  (chemin Debug sous `GreenBoard\`).
- 04.2 : 500 numéros (`..\GreenBoard-licensing\serials-500.csv`), 500 empreintes dans `serials.sha256`.
  `installer/cles_licences.txt` et `gen-cles.ps1` supprimés.
- 04.3 : `SerialKey` + `LicenseManager` réécrits ; 20 tests ajoutés (`LicenseTests`), dont la vérification des
  500 numéros du registre privé quand il est présent. Corrigé aussi : à la fin de l'essai, le numéro saisi n'était
  pas enregistré et la fermeture du dialogue pouvait arrêter l'application (`ShutdownMode`).
- 04.4 : `GreenBoard.iss` vérifie le numéro par empreinte (`GetSHA256OfString`) et écrit `licence.json` au format de
  l'application ; script enregistré en UTF-8 avec BOM.
- 04.5 : `dist\GreenBoard-Setup-1.2.0.exe`, 87,3 Mo, SHA-256
  `4f87a6c907cddedc102297d3e65862b4f6777d60d4fdd23362eb48eb995a9d33` ; 61 tests verts.
- 04.6–04.7 : site Astro (`greenboard-website`), 5 pages, tableau à la craie interactif (pression du stylet, gomme par
  trait, annuler, fonds tableau vert / quadrillage / Seyès), 7 tests `node --test`. E-mail non publié (masqué tant que
  `contact.email` est vide).
- 04.8 : dépôt public `feridHelali/greenboard-website`, release `v1.2.0` (`GreenBoard-Setup.exe`, `SHA256SUMS.txt`) ;
  liens `latest/download` vérifiés (200).
- 04.9 : service statique Render `greenboard-app` (`srv-dca0kfm8bjmc738i62vg`), en ligne sur
  <https://greenboard-app.onrender.com> (le sous-domaine `greenboard` était pris), en-têtes de sécurité posés via l'API.
  Un premier service `greenboard` (`srv-dca0kb8jo6nc739qss7g`, URL `greenboard-9pmt`) créé par erreur de nom reste
  à supprimer.

À vérifier à la main : une installation réelle de la 1.2.0 avec un numéro du registre (page de licence de
l'installateur), puis le démarrage de l'application sans redemande du numéro.
