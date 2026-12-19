# Lexicon Vocabulary

Save a word from the Omarchy bar and see how often your AI assistant uses it in conversation. The bar shows the latest word and your vocabulary size. Click the book to search, add a phrase, or revisit words you rarely see.

<p>
  <img src="preview.png" width="32%" alt="Vocabulary list sorted by newest, with a mention count for each word">
  <img src="screenshots/details.png" width="32%" alt="A short explanation of lucid, with rename and delete controls">
  <img src="screenshots/settings.png" width="32%" alt="Settings for mention frequency, chat or voice, and optional AI explanations">
</p>

## Installation

Requires Omarchy Quattro with the Quickshell bar, Git for installation, and Python 3.8+ (`python3`, standard library only). You can save, search, and edit words offline.

```sh
omarchy plugin add https://github.com/Yoshkin-Code/omarchy-lexicon.git
omarchy plugin enable io.github.yoshkin-code.lexicon
```

The default placement is beside the center of the bar (`centerEnd`). The widget follows your Omarchy theme and display language. Labels are available in English and Russian, with English as the fallback.

## Using the widget

- **Add or open:** Type a word or phrase and press **Enter**. An exact match opens the existing entry. New entries are lowercased and trimmed of surrounding punctuation and extra spaces.
- **Browse:** Press **↓** to enter the results, **↑/↓** to move, and **Enter** to open a word. **Esc** goes back, clears the search, or closes the panel. Sort by date, alphabet, or mention count.
- **Edit:** Renaming keeps the date and mention count but clears the old explanation. Deleting a word requires confirmation. In **Settings**, you can review and remove entries older than 30 days together.
- **Dictate (optional):** Configure a dictation backend in Omarchy. The microphone button runs `omarchy-dictation toggle` with the search field focused. Press it again to stop recording.

## Optional AI features

**Mentions in conversation.** Install the [Lexicon skill](https://github.com/Yoshkin-Code/lexicon#install) in your assistant using its setup guide. The assistant reads your vocabulary and updates the counts when it uses your words. In **Settings**, choose how often to include a word (1–100%) and where (Chat, Voice, or Both). Opening a word in the widget does not increase its count.

**Explanations.** These are off by default and work independently of the skill. Install and sign in to one supported CLI on your shell's `PATH`: Codex (`codex`), OpenCode (`opencode`), Claude Code (`claude`), or Gemini CLI (`gemini`). Choose it in **Settings**, open a word, and click **Ask**. The widget requests a translation if needed and a short definition in your Omarchy language.

Each request passes the entry and language to the selected CLI, which uses its own provider, permissions, and account settings. **Auto-explain new words** sends each new entry added through this widget. Changing the agent turns this option off. Choose **Off** to stop new requests.

## Local files

The widget uses the same JSON format as the [Lexicon widget for Omalauncher](https://github.com/Yoshkin-Code/omalauncher-lexicon-widget). Files live in `~/.lexicon/` and are created as needed:

| File | Contents |
| --- | --- |
| `words.json` | Saved words, dates, and mention counts |
| `notes.json` | Cached explanations and their language |
| `config.json` | Mention frequency and chat/voice mode for the skill |
| `desktop.json` | Desktop CLI choice and auto-explain preference |

The widget watches these files for changes. A short-lived Python helper serializes desktop writes with `.desktop.lock` and replaces each JSON file atomically. Devices with separate home directories need their own sync setup.

## Removal

```sh
omarchy plugin remove io.github.yoshkin-code.lexicon
```

Your vocabulary, settings, and cached explanations stay in `~/.lexicon/` so the skill and other Lexicon clients can keep using them.

## License

[MIT](LICENSE)
