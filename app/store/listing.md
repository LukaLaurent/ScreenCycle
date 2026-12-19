# ScreenCycle on the Microsoft Store

Everything to paste into Partner Center. Images are in `data\store\listing\`.

## 1. Product identity

Reserve the name "ScreenCycle", then open Product management, Product identity. Copy the three values into `app\store\identity.json`:

| Partner Center | identity.json |
|---|---|
| Package/Identity/Name | `name` |
| Package/Identity/Publisher | `publisher` |
| Package/Properties/PublisherDisplayName | `publisherDisplayName` |

The publisher is probably the same as Hemfold and Hindreel. Only the name needs checking. Then build:

```
powershell -ExecutionPolicy Bypass -File app\store\build-store.ps1
```

Upload `data\store\ScreenCycle-<version>.msix` in Packages. Leave it unsigned: the Store signs it.

## 2. Pricing and availability

- Price: Free
- Markets: all
- Visibility: Private audience first for a test install, then Public

## 3. Properties

- Category: Productivity. Subcategory: none
- Privacy policy: https://novafox.fr/privacy/
- Website: https://novafox.fr/apps/screencycle/
- Support contact: https://novafox.fr/contact/
- System requirements: Windows 10 version 2004 or later, 64 bit
- Product declarations: none of the boxes apply

## 4. Age ratings

Answer the questionnaire like this. Expected result: 3+ / Everyone.

- Category: Utility, productivity, communication or other
- Does the app let users interact or exchange content: No
- Does the app share the user's location: No
- Does the app allow digital purchases: No
- Is the app a web browser or search engine: No
- Does the app show unrestricted internet content: No

ScreenCycle opens websites the user types in, but inside the user's own browser (Edge, Chrome, Firefox or Brave), not in the app, so "No" is right.

## 5. Store listing, English (United States)

**Description**

Turn any screen into a display board. ScreenCycle shows your websites, apps, documents and open windows full screen, one after the other, each for the time you choose.

Made for waiting rooms, shop windows, meeting rooms and office dashboards. Websites open in their own clean browser window with no tabs or address bar, and stay signed in. Slides, PDFs, pictures and any app work too, as well as windows that are already open.

Set it up once and forget it. ScreenCycle starts with Windows if you want, keeps the display awake, reopens anything that was closed, and pauses when someone uses the PC. It waits quietly in the tray.

Free, no account, no ads. Nothing leaves your PC.

**What's new in this version**

A new look, English and French, light and dark themes, and smoother switches between screens.

**Product features**

- Websites, apps, documents and open windows, full screen in turn
- Its own time and display mode for each screen
- Smooth crossfade or fade through black
- Pause when someone uses the mouse or keyboard
- Reopens screens that were closed, keeps the display awake
- Shortcuts that work even over full screen apps
- Starts with Windows if you want, waits quietly in the tray
- English and French, light, dark or system theme

**Screenshots**: `screenshot-1.png`, `screenshot-2.png`, `screenshot-3.png` (1600 x 900)

**Store logo (1:1)**: `store-logo-300.png`

**Short description**: Shows your websites, apps and windows full screen, one after the other.

**Search terms**: digital signage, display screen, kiosk, slideshow, dashboard, rotate windows, waiting room

**Copyright**: © 2026 NovaFox

## 6. Store listing, French (France)

**Description**

Transforme n'importe quel écran en panneau d'affichage. ScreenCycle affiche tes sites, applis, documents et fenêtres ouvertes en plein écran, l'un après l'autre, chacun le temps que tu choisis.

Fait pour les salles d'attente, les vitrines, les salles de réunion et les tableaux de bord au bureau. Les sites s'ouvrent dans leur propre fenêtre de navigateur, sans onglets ni barre d'adresse, et restent connectés. Les présentations, PDF, images et toutes les applis marchent aussi, comme les fenêtres déjà ouvertes.

Tu le règles une fois et tu n'y penses plus. ScreenCycle démarre avec Windows si tu veux, garde l'écran allumé, rouvre ce qui a été fermé et se met en pause quand quelqu'un utilise le PC. Il attend discrètement dans la zone de notification.

Gratuit, sans compte, sans publicité. Rien ne quitte ton PC.

**Nouveautés de cette version**

Un nouveau look, l'anglais et le français, les thèmes clair et sombre, et des passages plus fluides d'un écran à l'autre.

**Fonctionnalités**

- Sites, applis, documents et fenêtres ouvertes, en plein écran à tour de rôle
- Une durée et un affichage propres à chaque écran
- Fondu enchaîné ou fondu au noir
- Pause quand quelqu'un utilise la souris ou le clavier
- Rouvre les écrans fermés, garde l'écran allumé
- Des raccourcis qui marchent même par-dessus le plein écran
- Démarre avec Windows si tu veux, attend discrètement dans la zone de notification
- Anglais et français, thème clair, sombre ou système

**Captures d'écran** : `screenshot-fr-1.png`, `screenshot-fr-2.png`, `screenshot-fr-3.png`

**Description courte** : Affiche tes sites, applis et fenêtres en plein écran, l'un après l'autre.

**Mots clés** : affichage dynamique, écran d'affichage, kiosque, diaporama, tableau de bord, salle d'attente

## 7. Submission options, Notes for certification

Paste this in "Notes for certification":

ScreenCycle is a desktop (Win32) app packaged as MSIX. It needs runFullTrust because it starts other apps and browsers, moves and resizes their windows to full screen, registers global keyboard shortcuts and keeps the display awake. To test: start ScreenCycle, click "Add a screen", choose Website, type https://example.com and save. Add a second screen with App or file and type notepad.exe. Click "Start rotation" and close the window: the two screens take turns full screen every 30 seconds. Ctrl+Alt+Right shows the next screen, Ctrl+Alt+P pauses, Ctrl+Alt+S opens the window again and Ctrl+Alt+Q quits. Websites open in the browser already installed on the PC (Edge, Chrome, Firefox or Brave). The app itself makes no network requests, apart from what the user's own browser loads. Start with Windows uses the windows.startupTask extension and is off by default.

**Restricted capability justification (runFullTrust)**: ScreenCycle is a Win32 desktop app. It needs full trust to launch other apps and browsers, to move and resize their windows, to register global keyboard shortcuts and to keep the display awake, which only work from a desktop process.
