<p align="center">
  <img src="assets/banner.svg" alt="SayPrompt — Parle en vrac, obtiens un prompt parfait." width="100%">
</p>

<p align="center">
  <b>Appuie sur une touche, parle comme ça vient, rappuie.<br>Un prompt propre et structuré s'écrit directement dans Claude, ChatGPT, Cursor, VS Code… là où est ton curseur.</b>
</p>

<p align="center">
  <a href="LICENSE"><img alt="Licence : MIT" src="https://img.shields.io/badge/licence-MIT-c86bfa"></a>
  <img alt="macOS Apple Silicon" src="https://img.shields.io/badge/macOS-Apple%20Silicon-1b1730?logo=apple">
  <img alt="100 % local" src="https://img.shields.io/badge/100%25-local%20%26%20hors%20ligne-ff7a59">
  <img alt="Sans clé API" src="https://img.shields.io/badge/cl%C3%A9%20API-inutile-2ea44f">
</p>

<p align="center"><a href="README.md">🇬🇧 English version</a></p>

---

## Pourquoi

Les meilleures réponses d'une IA viennent de prompts bien écrits : du contexte, un objectif clair, des contraintes, le format attendu. Mais tout taper prend du temps, et parler est bien plus rapide qu'écrire.

Une dictée classique te donne un pavé de « euh… en fait… genre… ». **SayPrompt** te donne le prompt que tu *voulais* écrire.

- 🎙 **Partout, en un raccourci** : `⌥ Espace` pour commencer, `⌥ Espace` pour arrêter, `Échap` pour annuler.
- ✨ **Reformulé, pas juste transcrit** : les hésitations disparaissent, tes idées sont rangées en *Contexte · Objectif · Contraintes · Format attendu*, rien n'est inventé.
- ⌨️ **Écrit là où est ton curseur** : app Claude, Claude Code / VS Code, ChatGPT, Cursor, navigateur, Notion, Slack… sans copier-coller.
- 🌍 **Multilingue** : la langue est détectée automatiquement. Tu parles français, tu obtiens un prompt en français ; en anglais, en anglais. Jamais traduit.
- 🔒 **100 % local et privé** : ta voix ne quitte jamais ton Mac. Pas de compte, pas de clé API, pas d'abonnement. Fonctionne hors ligne.
- 🪶 **Mode brut** : `⌥ ⇧ Espace` écrit la transcription telle quelle.
- 🛠 **Personnalisable** : les instructions de reformulation sont un simple fichier texte, et tu peux utiliser n'importe quel modèle Ollama.

## 🖤 Le widget

Une petite pilule noire apparaît pendant que tu parles : l'onde suit ta voix en direct, le chrono tourne, et un ✓ s'affiche quand le prompt est écrit. Clique dessus pour arrêter, `Échap` pour annuler.

<p align="center"><img src="assets/widget.svg" alt="Widget SayPrompt : écoute, rédaction du prompt, terminé" width="100%"></p>

## 🚀 Installation

Il faut un Mac **Apple Silicon** (M1 ou plus récent), macOS 13+, et ~12 Go d'espace libre.

```sh
curl -fsSL https://raw.githubusercontent.com/Nextroozz/sayprompt/main/install.sh | zsh
```

L'installateur s'occupe de tout et choisit le modèle selon la mémoire de ton Mac. Il reste **une étape manuelle imposée par macOS** :

1. Active **Hammerspoon** dans *Réglages Système → Confidentialité et sécurité → Accessibilité* (la fenêtre s'ouvre toute seule).
2. Autorise l'accès au **micro** quand macOS le demande.

C'est fini : l'icône 🎙 apparaît dans la barre des menus.

## 🎯 Utilisation

| Raccourci | Effet |
|---|---|
| `⌥ Espace` | Démarre l'enregistrement · rappuie pour arrêter → le **prompt propre** s'écrit |
| `⌥ ⇧ Espace` | Pareil, mais écrit la **transcription brute** |
| `Échap` | Annule l'enregistrement en cours |

Clique d'abord dans un champ de texte. La pilule en bas de l'écran montre ce qui se passe (pour la mettre en haut : `widgetPosition = "top"`). Ton presse-papiers est remis en place juste après.

## 🧠 Comment ça marche

<p align="center"><img src="assets/how-it-works.svg" alt="Fonctionnement de SayPrompt : raccourci, sox, whisper.cpp, Ollama, Hammerspoon" width="100%"></p>

Tout tourne sur ta machine, rien n'est envoyé sur Internet.

**Vitesse (estimations, 30 à 60 s de parole) :** ~15–25 s avec `gemma3:12b` (Mac 16 Go et plus), ~6–10 s avec `gemma3:4b` (Mac 8 Go), ~2–4 s en mode brut.

## ⚙️ Réglages

Tout est dans `~/.sayprompt/` (accessible aussi depuis le menu 🎙) :

- `config.sh` : modèle de reformulation, modèle Whisper, langue forcée ;
- `system-prompt.txt` : les instructions de reformulation, à adapter à ta façon de travailler ;
- `~/.hammerspoon/sayprompt.lua` : raccourcis, sons, icône (bloc `CONFIG` en haut).

## ❓ Problèmes fréquents

- **Rien ne s'écrit** → active Hammerspoon dans *Accessibilité*, puis menu 🔨 → *Reload Config*.
- **« Nothing heard » à chaque fois** → autorise Hammerspoon dans *Micro*, et vérifie l'entrée dans *Son*.
- **Trop lent** → passe à `gemma3:4b` dans `config.sh` (`ollama pull gemma3:4b` d'abord).
- **Mauvaise langue détectée** → force-la dans `config.sh` : `LANGUAGE="fr"`.

## 🗑 Désinstallation

```sh
zsh uninstall.sh          # retire SayPrompt
zsh uninstall.sh --all    # retire aussi les outils et les modèles
```

## 🤝 Contribuer

Les contributions sont les bienvenues : voir [CONTRIBUTING.md](CONTRIBUTING.md).

## 📄 Licence

[MIT](LICENSE) © Maxandre Severin — si SayPrompt te fait gagner du temps, une ⭐ aide d'autres personnes à le trouver.
