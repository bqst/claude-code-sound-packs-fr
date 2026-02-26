# claude-code-sound-packs-fr

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Platform: macOS](https://img.shields.io/badge/Platform-macOS-blue.svg)](#)
[![Made with Claude Code](https://img.shields.io/badge/Made%20with-Claude%20Code-blueviolet.svg)](#)
[![Langue: Français](https://img.shields.io/badge/Langue-Fran%C3%A7ais-red.svg)](#)

> **Packs de sons en français pour [Claude Code](https://docs.anthropic.com/en/docs/claude-code) hooks** — Transformez votre terminal en champ de bataille Warcraft III.

Chaque commande, chaque agent, chaque notification déclenche une réplique iconique de vos unités préférées... en VF.

---

## Packs disponibles

| Pack | Jeu | Faction | Description |
|------|-----|---------|-------------|
| `wc3-paysan-fr` | Warcraft III | Alliance | Paysan humain — *« Prêt à travailler. »* |
| `wc3-peon-fr` | Warcraft III | Horde | Péon orc — *« Travail, travail. »* |
| `wc3-acolyte-fr` | Warcraft III | Fléau | Acolyte mort-vivant — *« Les Damnés sont à vos ordres. »* |
| `wc3-wisp-fr` | Warcraft III | Sentinelles | Feu follet — *Sons éthérés* |

## Events supportés

| Event | Description | Mode |
|-------|-------------|------|
| `SessionStart` | Début de session Claude Code | sync |
| `UserPromptSubmit` | Envoi d'un prompt par l'utilisateur | sync |
| `Notification` | Notification de Claude Code | async |
| `Stop` | Arrêt d'une génération | sync |
| `SubagentStart` | Lancement d'un sous-agent (Task) | async |
| `SubagentStop` | Fin d'un sous-agent | async |
| `TaskCompleted` | Tâche terminée | async |
| `SessionEnd` | Fin de session | async |

> **sync** = le hook bloque jusqu'à la fin du son. **async** = le son joue en arrière-plan sans bloquer.

## Quick start

### 1. Cloner le repo

```bash
git clone https://github.com/bqst/claude-code-sound-packs-fr.git
cd claude-code-sound-packs-fr
```

### 2. Ajouter vos fichiers sons

Placez vos fichiers WAV dans le dossier `sounds/` du pack choisi :

```bash
ls packs/wc3-paysan-fr/sounds/
# session-start.wav  user-prompt-submit.wav  notification.wav  stop.wav
# subagent-start.wav  subagent-stop.wav  task-completed.wav  session-end.wav
```

> Les fichiers audio ne sont **pas inclus** dans ce repo (voir [Disclaimer](#disclaimer)).
> Consultez le fichier `sources.json` de chaque pack pour connaître les fichiers source attendus.

### 3. Installer les sons

```bash
./install.sh wc3-paysan-fr
```

Les sons sont copiés vers `~/.claude/hooks/sounds/wc3-paysan-fr/`.

### 4. Prévisualiser

```bash
./preview.sh wc3-paysan-fr
```

### 5. Activer le pack

```bash
./activate.sh wc3-paysan-fr
```

Les hooks sont ajoutés à `~/.claude/settings.json` sans écraser vos hooks existants.

### 6. Changer de pack

```bash
./activate.sh wc3-peon-fr
```

Le pack précédent est désactivé automatiquement.

### 7. Désactiver

```bash
./deactivate.sh
```

Seuls les hooks de sons sont retirés. Vos autres hooks restent intacts.

## Créer votre propre pack

1. Créez un dossier dans `packs/` :

```bash
mkdir -p packs/mon-pack/sounds
```

2. Créez `packs/mon-pack/pack.json` en suivant le format existant :

```json
{
  "name": "mon-pack",
  "displayName": "Mon Pack Custom",
  "description": "Description de mon pack",
  "game": "Mon Jeu",
  "faction": "Ma Faction",
  "language": "fr",
  "sounds": {
    "SessionStart":     { "file": "sounds/session-start.wav",      "label": "Son de démarrage" },
    "UserPromptSubmit": { "file": "sounds/user-prompt-submit.wav", "label": "Son de prompt" },
    "Notification":     { "file": "sounds/notification.wav",       "label": "Son de notification" },
    "Stop":             { "file": "sounds/stop.wav",               "label": "Son d'arrêt" },
    "SubagentStart":    { "file": "sounds/subagent-start.wav",     "label": "Son de sous-agent" },
    "SubagentStop":     { "file": "sounds/subagent-stop.wav",      "label": "Son de retour" },
    "TaskCompleted":    { "file": "sounds/task-completed.wav",     "label": "Son de complétion" },
    "SessionEnd":       { "file": "sounds/session-end.wav",        "label": "Son de fin" }
  }
}
```

3. Placez vos 8 fichiers WAV dans `packs/mon-pack/sounds/`.

4. Installez et activez :

```bash
./install.sh mon-pack
./activate.sh mon-pack
```

## Format WAV recommandé

Pour une compatibilité optimale avec `afplay` :

- **Codec** : PCM signed 16-bit little-endian
- **Canaux** : Mono
- **Fréquence** : 22050 Hz

Commande de conversion avec ffmpeg :

```bash
ffmpeg -i input.wav -acodec pcm_s16le -ac 1 -ar 22050 output.wav
```

> Si vous placez vos fichiers source dans un dossier `raw/` au sein du pack,
> `install.sh` les convertira automatiquement via ffmpeg.

## Fonctionnement technique

### Comment les hooks sont mergés

`activate.sh` utilise `jq` pour **ajouter** (append) les hooks de sons aux arrays existants dans `~/.claude/settings.json`, sans jamais écraser les hooks déjà en place.

```
settings.json (avant)            settings.json (après activate)
┌────────────────────────┐      ┌────────────────────────┐
│ hooks:                 │      │ hooks:                 │
│   SessionStart:        │      │   SessionStart:        │
│     - [votre hook]     │  →   │     - [votre hook]     │
│                        │      │     - [hook son] ← NEW │
└────────────────────────┘      └────────────────────────┘
```

`deactivate.sh` retire chirurgicalement les hooks dont la commande contient le chemin `~/.claude/hooks/sounds/`, en préservant tout le reste.

### Structure d'un hook son dans settings.json

```json
{
  "hooks": {
    "SessionStart": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "afplay \"~/.claude/hooks/sounds/wc3-paysan-fr/session-start.wav\"",
            "async": false
          }
        ]
      }
    ]
  }
}
```

Le champ `async` est placé sur l'objet **hook handler** (pas le matcher group), conformément à la documentation officielle Claude Code.

## Inspiration & Crédits

Ce projet est inspiré de :

- [Tweet de Jorge Castillo](https://x.com/JorgeCastilloPr/status/2023779881113579776) sur les sons dans Claude Code
- [moonshot-partners/claude-code-sound-packs](https://github.com/moonshot-partners/claude-code-sound-packs) — Le concept original de sound packs
- [samhayek-code/sc2-claude-hooks](https://github.com/samhayek-code/sc2-claude-hooks) — Sound packs StarCraft II pour Claude Code

## Disclaimer

> **Ce projet n'a aucun lien, affiliation ou rapport commercial avec Blizzard Entertainment.**
>
> Les noms « Warcraft », « Warcraft III » et les répliques associées sont des marques déposées et la propriété intellectuelle de **Blizzard Entertainment, Inc.**
>
> Ce projet est purement **fan-made** et à vocation **éducative**. Les fichiers audio ne sont **pas distribués** avec ce repo — l'utilisateur doit fournir ses propres fichiers sons.

## Contributing

Les contributions sont les bienvenues ! Vous pouvez :

- Ajouter de nouveaux packs (autres jeux, autres langues)
- Améliorer les scripts existants
- Corriger des bugs

Ouvrez une issue ou une pull request.

## License

[MIT](LICENSE)
