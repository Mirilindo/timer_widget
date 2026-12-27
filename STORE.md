# store.kde.org listing — Big Timer

Category: **Plasma 6 Extensions** — this is the exact category the desktop
"Add Widgets → Get New Widgets" dialog queries (from `plasmoids.knsrc`,
`Categories=Plasma 6 Extensions`). Do NOT use "Plasma Mobile Widgets" (that is for phones).
License: **GPL-3.0-or-later**. Tags: `timer, countdown, stopwatch, clock, panel, font`.

## Title
Big Timer

## Summary (one line)
A countdown timer and stopwatch with an adjustable font size — big, readable digits anywhere.

## Description (EN)
Big Timer is a countdown timer and stopwatch for KDE Plasma 6 whose digits you can actually make big.

Unlike the built-in timer, the font (size, family and color) is fully configurable, so the
digits stay readable on the desktop, and the time fits the panel it sits in.

Features:
- Countdown and stopwatch in the same widget, started from the right-click menu or by clicking
  the digits while stopped
- Adjustable font: size, family and color of the digits
- Start / Pause / Reset, clock-based (accurate, survives system sleep); middle click on the
  widget = Start / Pause
- Mouse wheel on a digit of a stopped countdown to change it (from 1 s up to 10 h)
- Right-click menu: your countdowns in plain words ("Countdown 15 min"), any other duration,
  a countdown to a clock time ("Until a time…"), and "Start stopwatch"
- Countdown editor (hh:mm:ss, optional names, reordering)
- Remembers the mode and the last chosen duration, and keeps a running or paused countdown or
  stopwatch when Plasma restarts
- In a panel: the time, the icon with a progress ring or bar, or the icon while idle and the
  time once started
- Four button layouts, optional text, adjustable size, optional +/− buttons
- Warning color near the end of a countdown
- End of countdown: bundled beep (repeatable or off) or a custom sound, plus an optional
  notification with "+1 min" and "Restart" buttons; can keep counting after zero (−00:42)
- 26 languages (all official EU languages + Russian + Ukrainian); English and French are
  reviewed, the others are machine translations: corrections are welcome on GitHub

Upgrading from 1.2 or earlier: the widget ID changed, so remove the old Big Timer from your
desktop or panel and add it again (settings start from the new defaults).

Source code: https://github.com/Mirilindo/timer_widget

## Description (FR)
Big Timer est un minuteur et un chronomètre pour KDE Plasma 6 dont on peut enfin grossir les
chiffres. Contrairement au minuteur intégré, la police (taille, famille, couleur) est entièrement
réglable : les chiffres restent lisibles sur le bureau, et le temps s'adapte au panneau.

Fonctions : minuteur et chronomètre dans le même widget, lancés depuis le clic droit ou d'un clic
sur les chiffres à l'arrêt ; police réglable ; Démarrer/Pause/Réinitialiser calés sur l'horloge
(précis, résistent à la veille), clic milieu = Démarrer/Pause ; molette sur un chiffre d'un
minuteur à l'arrêt pour le changer (de 1 s à 10 h) ; menu clic droit avec vos minuteurs en clair
(« Minuteur 15 min »), une durée libre, un décompte jusqu'à une heure (« Jusqu'à une heure… ») et
« Lancer le chronomètre » ; éditeur de durées hh:mm:ss avec noms et ordre ; mémorise le mode et la
dernière durée, et garde un minuteur ou un chronomètre en marche ou en pause quand Plasma
redémarre ; dans un panneau : le temps, l'icône avec un anneau ou une barre de progression, ou
l'icône au repos puis le temps une fois lancé ; quatre dispositions de boutons, texte et taille réglables, boutons +/− en
option ; couleur d'alerte en fin de minuteur ; son de fin personnalisable + notification avec
boutons « +1 min » et « Relancer », et décompte qui peut continuer après zéro (−00:42) ;
26 langues (anglais et français relus, les autres traduites automatiquement : vos corrections
sont les bienvenues sur GitHub).

Mise à jour depuis la 1.2 ou avant : l'identifiant du widget a changé, retirez l'ancien Big Timer
du bureau ou du panneau et ajoutez-le de nouveau (les réglages repartent des nouveaux défauts).

## Changelog — v1.5
- New: a countdown can keep counting after zero, as a negative time (−00:42), to see how long
  ago it ended. Off by default, on the *End of countdown* page. The sound and the notification
  still come at zero; Pause freezes the time, Reset goes back to your duration, and + starts a
  new countdown of the time it adds (1 min by default).
- Changed: picking a duration in the menu, or with "Other duration…", now starts it at once.
  To prepare a countdown without starting it, pick it, then Reset. On a stopped countdown, the
  wheel and the optional + and − buttons only set the time.
- Fixed: in "Until a time…", typing now replaces the number shown. Before, the typed digits were
  refused or added to the proposed time, so the countdown could start for another time than the
  one typed. The boxes of "Other duration…" work the same way.
- Fixed: the end notification gives the real length of the countdown when time was added or
  removed, instead of the picked duration.
- Changed: no "Restart" button in the notification after an "Until a time…" countdown (it
  started your usual duration).
- Changed: a duration set with "Other duration…" or the wheel stays in the menu while it is the
  current one, so it can be picked again after the stopwatch.
- Changed: the font size setting says that it is for the desktop and the popup (in a panel, the
  digits follow the panel).
- The new texts are translated into the 26 languages (machine translations, except English
  and French).

### Changelog — v1.5 (FR)
- Nouveau : un minuteur peut continuer après zéro, en temps négatif (−00:42), pour voir depuis
  quand il est terminé. Désactivé par défaut, dans la page *End of countdown*. Le son et la
  notification arrivent toujours à zéro ; Pause fige le temps, Réinitialiser revient à votre
  durée, et + lance un nouveau décompte du temps qu'il ajoute (1 min par défaut).
- Modifié : choisir une durée dans le menu, ou avec « Autre durée… », la lance maintenant
  aussitôt. Pour préparer un minuteur sans le lancer, choisissez-le, puis Réinitialiser. Sur un
  minuteur à l'arrêt, la molette et les boutons + et − (en option) règlent seulement le temps.
- Corrigé : dans « Jusqu'à une heure… », la frappe remplace maintenant le nombre affiché. Avant,
  les chiffres tapés étaient refusés ou ajoutés à l'heure proposée : le décompte pouvait partir
  pour une autre heure que celle tapée. Les cases de « Autre durée… » marchent de la même façon.
- Corrigé : la notification de fin donne la vraie durée du décompte quand du temps a été ajouté
  ou retiré, au lieu de la durée choisie.
- Modifié : plus de bouton « Relancer » dans la notification après un décompte « Jusqu'à une
  heure… » (il lançait votre durée habituelle).
- Modifié : une durée réglée avec « Autre durée… » ou à la molette reste dans le menu tant
  qu'elle est la durée en cours, pour la reprendre après le chronomètre.
- Modifié : le réglage de la taille de police précise qu'il vaut pour le bureau et la bulle (dans
  un panneau, les chiffres suivent le panneau).
- Les nouveaux textes sont traduits dans les 26 langues (traduction automatique, sauf anglais
  et français).

## Changelog — v1.4
- New: on a stopped countdown, scroll on a digit to change it (from 1 s up to 10 h). Works on
  the desktop, in the popup, and in a horizontal panel that shows the time; in the panel, the
  tooltip says so. It can be turned off on the *Buttons* page.
- New: a running or paused countdown or stopwatch is kept when Plasma restarts. A countdown
  that ended while Plasma was not running goes back to its duration without a sound (the
  notification, if enabled, says when it ended). A running stopwatch that would then
  show 12 hours or more is reset.
- New: a middle click on the widget starts or pauses it (it can be turned off on the
  *Buttons* page).
- Fixed: on the desktop, a middle click on the widget pasted the selection as a new note.
- New: "Until a time…" in the menu: a countdown to a clock time (15:00), started at once. It
  cannot be paused; Reset goes back to your usual duration.
- New: the end notification has two buttons, "+1 min" and "Restart" (they do nothing while a
  countdown is running or paused, nor in stopwatch mode).
- New: while a countdown runs, the tooltip says when it ends.
- Changed: on the desktop, the digits are always shown as hh:mm:ss, so the widget no longer
  grows to the right when the time goes past one hour.
- Fixed: the buttons beside the digits were slightly too high.
- Fixed: the + and − buttons now stop the end sound, like Start and Reset.
- Fixed: + after a countdown ended kept the old one: nearly empty ring, warning color at once,
  and an end notification announcing the old countdown. It now counts as a new countdown of
  that time; Reset still goes back to your duration.
- The new texts are translated into the 26 languages (machine translations, except English
  and French).

### Changelog — v1.4 (FR)
- Nouveau : sur un minuteur à l'arrêt, la molette sur un chiffre le change (de 1 s à 10 h).
  Sur le bureau, dans la bulle, et dans un panneau horizontal qui affiche le temps ;
  dans le panneau, l'infobulle l'indique. Désactivable dans la page *Buttons*.
- Nouveau : un minuteur ou un chronomètre en marche ou en pause est gardé quand Plasma
  redémarre. Un minuteur terminé pendant que Plasma était arrêté revient à sa durée sans son
  (la notification, si elle est activée, dit quand il s'est terminé). Un chronomètre en marche
  qui afficherait alors 12 heures ou plus est remis à zéro.
- Nouveau : un clic milieu sur le widget le démarre ou le met en pause (désactivable dans la
  page *Buttons*).
- Corrigé : sur le bureau, un clic milieu sur le widget collait la sélection dans une nouvelle
  note.
- Nouveau : « Jusqu'à une heure… » dans le menu : un décompte jusqu'à une heure de la journée
  (15:00), lancé aussitôt. Il ne peut pas être mis en pause ; Réinitialiser revient à votre
  durée habituelle.
- Nouveau : la notification de fin a deux boutons, « +1 min » et « Relancer » (sans effet si un
  minuteur est en marche ou en pause, ni en mode chronomètre).
- Nouveau : pendant un décompte, l'infobulle indique l'heure de fin.
- Modifié : sur le bureau, les chiffres sont toujours affichés en hh:mm:ss, pour que le widget
  ne grandisse plus vers la droite quand le temps passe une heure.
- Corrigé : les boutons à côté des chiffres étaient un peu trop hauts.
- Corrigé : les boutons + et − coupent maintenant le son de fin, comme Démarrer et Réinitialiser.
- Corrigé : + après la fin d'un minuteur gardait l'ancien : anneau presque vide, couleur d'alerte
  tout de suite, et une notification de fin qui annonçait l'ancien minuteur. C'est maintenant
  un nouveau décompte de ce temps ; Réinitialiser revient toujours à votre durée.
- Les nouveaux textes sont traduits dans les 26 langues (traduction automatique, sauf anglais
  et français).

## Changelog — v1.3.2
Fixes only.
- Fixed: Reset, Start, picking a countdown or starting the stopwatch now stops the end sound.
- Fixed: if your own sound cannot be played (file moved, drive unplugged), the bundled beep
  plays instead of nothing.
- Fixed: the "Other duration…" window no longer blocks the panels and the desktop while it is
  open. Escape closes it, Enter confirms.
- Fixed: a “&” in a countdown name disappeared from the menu.
- Fixed: with some fonts, the width of the widget changed every second.
- Fixed: a timer name containing “$” was shown wrongly in the end notification.
- Smaller fixes: pausing at the very last instant now ends the countdown normally; picking
  another countdown no longer changes a notification still on screen; the ring is redrawn
  after a theme change while paused.

### Changelog — v1.3.2 (FR)
Corrections seulement.
- Corrigé : Réinitialiser, Démarrer, choisir un minuteur ou lancer le chronomètre coupe
  maintenant le son de fin.
- Corrigé : si votre son ne peut pas être joué (fichier déplacé, clé débranchée), le bip intégré
  sonne à la place, au lieu de rien.
- Corrigé : la fenêtre « Autre durée… » ne bloque plus les panneaux et le bureau tant qu'elle est
  ouverte. Échap la ferme, Entrée valide.
- Corrigé : un « & » dans le nom d'un minuteur disparaissait du menu.
- Corrigé : avec certaines polices, la largeur du widget changeait à chaque seconde.
- Corrigé : un nom de minuteur contenant « $ » s'affichait mal dans la notification de fin.
- Petites corrections : une pause au tout dernier instant termine maintenant le minuteur
  normalement ; choisir un autre minuteur ne modifie plus une notification encore affichée ;
  l'anneau est redessiné après un changement de thème quand le minuteur est en pause.

## Changelog — v1.3.1
Small improvements and fixes.
- **Centered tooltip** over the widget (icon or digits).
- **Shorter menu entry**: "Countdown… (other duration)" becomes "Other duration…", so the
  menu is no wider than needed.
- **Units in the duration fields**: "h", "min" and "s" in the "Other duration…" window and
  above the list in the *Countdowns* settings.
- **New defaults**: a ring around the icon instead of the progress bar, and countdowns of 5,
  10, 15, 30 min and 1 h (45 min removed). If you never changed these settings, you will see
  the new ones.
- Fixed: after the + button, Reset went back to the raised duration instead of the chosen one.
- Fixed: a half-typed color code no longer breaks the color of the digits.
- Fixed a warning in the logs at each Plasma start, and a possible memory leak of the menu
  opened by clicking the digits.

### Changelog — v1.3.1 (FR)
Petites améliorations et corrections.
- **Infobulle centrée** au survol du widget (icône ou chiffres).
- **Entrée de menu plus courte** : « Minuteur… (autre durée) » devient « Autre durée… », le
  menu n'est plus élargi pour rien.
- **Unités dans les champs de durée** : « h », « min » et « s » dans la fenêtre « Autre
  durée… » et au-dessus de la liste dans les réglages *Countdowns*.
- **Nouveaux défauts** : un anneau autour de l'icône au lieu de la barre de progression, et
  des minuteurs de 5, 10, 15, 30 min et 1 h (45 min retiré). Si vous n'aviez jamais modifié
  ces réglages, vous verrez les nouveaux.
- Corrigé : après le bouton +, Réinitialiser revenait à la durée augmentée au lieu de la durée
  choisie.
- Corrigé : un code couleur à moitié tapé ne casse plus la couleur des chiffres.
- Corrigé : un avertissement dans le journal à chaque démarrage de Plasma, et une possible fuite
  mémoire du menu ouvert d'un clic sur les chiffres.

## Changelog — v1.3
Stopwatch mode, and a simpler widget.
- **Stopwatch**: "Start stopwatch" in the right-click menu counts up from zero. Picking a
  countdown switches back. With the "icon with progress" panel view, the ring or bar turns
  once per minute.
- **Right-click menu** rewritten: your countdowns in plain words ("Countdown 15 min",
  "Countdown 1 h"), "Countdown… (other duration)", then "Start stopwatch", separated from
  Plasma's own entries.
- **Click the digits while stopped** to pick a countdown or start the stopwatch (the
  right-click menu without Start/Reset).
- **In a panel, the time is shown by default**, sized to the panel (it also fits vertical
  panels). Click it to open the full timer in the standard Plasma popup. Two other choices:
  the icon with progress, or the icon while idle and the time once started.
- **Reset always does the same thing**: back to the chosen duration, or to zero for the
  stopwatch. The widget remembers the mode and the last chosen duration.
- **Settings reorganized**, from 41 to 21: *Appearance*, *Panel*, *Buttons* (four layouts
  instead of per-button settings), *Countdowns*, *End of countdown*.
- Removed: the "default duration", the second-Reset-click option and the three display modes
  of 1.2 (Normal / Compact / Compact + click-to-switch).
- Buttons without text by default (the name shows as a tooltip).
- **New widget ID** (`io.github.mirilindo.bigtimer`): remove the old Big Timer and add it again.

### Changelog — v1.3 (FR)
Mode chronomètre, et un widget plus simple.
- **Chronomètre** : « Lancer le chronomètre » dans le clic droit compte à partir de zéro. Choisir
  un minuteur repasse en minuteur. Avec l'affichage « icône avec la progression » du panneau,
  l'anneau ou la barre fait un tour par minute.
- **Menu clic droit** refait : vos minuteurs en clair (« Minuteur 15 min », « Minuteur 1 h »),
  « Minuteur… (autre durée) », puis « Lancer le chronomètre », séparés des entrées de Plasma.
- **Clic sur les chiffres à l'arrêt** : choisir un minuteur ou lancer le chronomètre (le menu
  clic droit, sans Démarrer/Réinitialiser).
- **Dans un panneau, le temps est affiché par défaut**, à la taille du panneau (y compris
  vertical). Un clic ouvre le minuteur complet dans la bulle standard de Plasma. Deux autres
  choix : l'icône avec la progression, ou l'icône au repos puis le temps une fois lancé.
- **Réinitialiser fait toujours la même chose** : retour à la durée choisie, ou à zéro pour le
  chronomètre. Le widget mémorise le mode et la dernière durée choisie.
- **Réglages réorganisés**, de 41 à 21, en cinq pages (titres en anglais) : *Appearance*,
  *Panel*, *Buttons* (quatre dispositions au lieu des réglages par bouton), *Countdowns*,
  *End of countdown*.
- Supprimés : la « durée par défaut », l'option du 2ᵉ clic sur Réinitialiser et les trois modes
  d'affichage de la 1.2 (Normal / Compact / Compact avec clic pour basculer).
- Boutons sans texte par défaut (le nom s'affiche en infobulle).
- **Nouvel identifiant** (`io.github.mirilindo.bigtimer`) : retirez l'ancien Big Timer et
  ajoutez-le de nouveau.

## Changelog — v1.2
Button overhaul and three display modes.
- **Per-button configuration** for Start/Pause, Reset, **+1 min** and **−1 min**: show,
  position (4 sides), label, **size** and **order**.
- New **+1 / −1 min** quick buttons with a **configurable step** (in seconds).
- Option to lay the **side buttons in a row** instead of stacked.
- Option: a **second Reset click** returns to the default duration (toggleable).
- **3 display modes**: *Normal* (digits always shown), *Compact* (logo + ring/bar), and
  *Compact + click-to-switch* (click the logo to reveal the timer inline in the panel — no
  popup; click again to go back to the logo).
- In the compact modes: **just the logo when idle**, ring or bar progress **while running**.
- **Custom rectangular logo** support (keeps its aspect ratio; the applet follows the
  image shape, except the ring which stays square).
- **End notification** now shows the duration's name (if any) and how long it was.
- New **defaults**: compact click-to-switch, 15 min, font size 32, durations
  5/10/15/30/45/60 min, progress bar, end-color warning enabled.
- 62 i18n keys across all 26 languages.

### Changelog — v1.2 (FR)
- **Configuration par bouton** pour Démarrer/Pause, Réinitialiser, **+1 min** et **−1 min** :
  afficher, position (4 côtés), texte, **taille** et **ordre**.
- Nouveaux boutons rapides **+1 / −1 min** avec **pas réglable** (en secondes).
- Option **« boutons latéraux en ligne »** (au lieu d'empilés).
- Option : **2ᵉ clic sur Réinitialiser** → durée par défaut (activable).
- **3 modes d'affichage** : *Normal* (chiffres toujours visibles), *Compact* (logo +
  anneau/barre) et *Compact avec clic pour basculer* (clic sur le logo → minuteur inline
  dans le panneau, sans fenêtre ; reclic → retour au logo).
- En mode compact : **logo seul au repos**, anneau ou barre **pendant le décompte**.
- Prise en charge des **logos personnalisés rectangulaires** (ratio respecté).
- **Notification de fin** : nom de la durée + durée écoulée.
- Nouveaux **défauts** : compact clic-pour-basculer, 15 min, police 32, durées
  5/10/15/30/45/60 min, barre, alerte de fin activée.

## Changelog — v1.1
Compact panel mode and a few refinements.
- Optional **compact representation in panels**: a logo with the progress shown as a
  ring around it or as a bar below it (click to open the full timer). Off by default,
  so the inline big digits stay the default everywhere.
- Ring/bar can **empty** (time left) or **fill** (time elapsed); adjustable icon size.
- **Custom logo image** for the compact mode (square recommended for the ring style).
- Fills the full panel thickness in thick panels (`CanFillArea`).
- "Set a time…" dialog now opens at 00:00:00.
- Compact-mode labels translated into all 26 languages.

## Changelog — v1.0
First public release.
- Adjustable digit font (size, family, color)
- Start / Pause / Reset with a clock-based countdown (accurate, sleep-safe)
- Buttons on 4 sides, hideable, optional text labels
- Right-click menu with configurable preset durations and a free "Set a time…" dialog
- hh:mm:ss duration editor with optional names and reordering
- Warning color near the end (configurable threshold)
- Custom end sound (MP3) and end-of-countdown notification
- 26 languages (EU + Russian + Ukrainian)

## Screenshots to attach (in screenshots/) — the Store allows 5 images
1. `widget.png` — widget on the desktop with big digits
2. `menu.png` — right-click menu (countdowns + stopwatch)
3. `popup.png` — the full timer opened from the panel
4. `settings.png` — settings (Panel page)
5. `settings_duration.png` — settings (Countdowns editor)

`panel.png` and `compact.png` are shown in the README only.
