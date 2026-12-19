pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons as Commons
import qs.Ui as Ui

Ui.BarWidget {
  id: root
  moduleName: "io.github.yoshkin-code.lexicon"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  readonly property var host: bar
  readonly property color barForeground: host ? host.barForeground : Commons.Color.foreground
  readonly property bool opened: panel.open
  readonly property string language: Commons.I18n.language.split(/[-_]/)[0]
  readonly property string directory: Quickshell.env("HOME") + "/.lexicon/"
  readonly property string helper: decodeURIComponent(Qt.resolvedUrl("lexicon.py").toString().replace(/^file:\/\//, ""))
  readonly property var words: parse(wordFile.text, [])
  readonly property var config: parse(configFile.text, {})
  readonly property var options: {
    const data = parse(optionsFile.text, {})
    return {agent: data.agent || "", auto: !!data.agent && data.auto === true}
  }
  readonly property var notes: parse(notesFile.text, {})
  readonly property var latest: words.reduce((a, b) => !a || a.added <= b.added ? b : a, null)
  readonly property bool writing: changes.length > 0
  property var changes: []
  property string pending: ""
  property var queued: []
  property string error: ""
  property bool popoutSwitchClosing: false
  signal saved(string action, string word)

  function parse(text, fallback) {
    try {
      const data = JSON.parse(text)
      if (Array.isArray(fallback))
        return Array.isArray(data) ? data.filter(row => row && typeof row.word === "string" && typeof row.added === "string") : []
      return data && typeof data === "object" && !Array.isArray(data) ? data : fallback
    } catch (e) {
      return fallback
    }
  }

  function open() {
    root.popoutSwitchClosing = false
    root.error = ""
    root.reload()
    panel.open = true
    const body = panel.loadedContent as Vocabulary
    if (body) body.home()
  }
  function close() { panel.open = false }
  function closeForPopoutSwitch() {
    root.popoutSwitchClosing = true
    root.close()
  }
  function toggle() { if (root.opened) root.close(); else root.open() }
  onUnderFullscreenChanged: if (root.underFullscreen) root.close()

  function reload() {
    wordFile.reread()
    configFile.reread()
    optionsFile.reread()
    notesFile.reread()
  }

  function change(action, ...args) {
    root.error = ""
    root.changes = [...root.changes, [action, ...args]]
    if (root.changes.length === 1) root.nextChange()
  }

  function nextChange() {
    if (!root.changes.length) return
    const args = root.changes[0]
    writer.action = args[0]
    writer.command = ["python3", root.helper, ...args]
    writer.running = true
  }

  function explain(word, automatic = false) {
    if (!root.options.agent) return
    if (request.running || root.pending) {
      if (automatic) root.queued = [...root.queued, {word, agent: root.options.agent}]
      return
    }
    root.error = ""
    root.pending = word
    request.command = ["python3", root.helper, "explain", word, root.language, root.options.agent, automatic ? "auto" : "manual"]
    request.running = true
  }

  function nextRequest() {
    if (request.running || root.pending) return
    root.queued = root.queued.filter(item => root.options.auto && item.agent === root.options.agent
                                     && root.words.some(row => row.word === item.word))
    if (!root.queued.length) return
    const next = root.queued[0]
    root.queued = root.queued.slice(1)
    root.explain(next.word, true)
  }

  function dictate() {
    root.error = ""
    dictation.running = true
  }

  Commons.WatchedFile { id: wordFile; path: root.directory + "words.json" }
  Commons.WatchedFile { id: configFile; path: root.directory + "config.json" }
  Commons.WatchedFile { id: optionsFile; path: root.directory + "desktop.json" }
  Commons.WatchedFile { id: notesFile; path: root.directory + "notes.json" }

  Process {
    id: writer
    property string action
    onExited: {
      root.changes = root.changes.slice(1)
      if (root.changes.length) Qt.callLater(root.nextChange)
    }
    stdout: StdioCollector {
      onStreamFinished: {
        const reply = root.parse(text, {})
        if (!reply.ok) {
          root.error = reply.error || "ioError"
          return
        }
        root.reload()
        root.saved(writer.action, reply.word || "")
        if (writer.action === "set" && !root.options.auto) root.queued = []
        if (writer.action === "add" && root.options.auto)
          root.explain(reply.word, true)
      }
    }
  }
  Process {
    id: request
    onExited: Qt.callLater(root.nextRequest)
    stdout: StdioCollector {
      onStreamFinished: {
        const reply = root.parse(text, {})
        root.pending = ""
        if (!reply.ok) root.error = reply.error || "failed"
        notesFile.reread()
      }
    }
  }
  Process {
    id: dictation
    command: ["omarchy-dictation", "toggle"]
    onExited: code => { if (code !== 0) root.error = "mic" }
  }

  Ui.WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    foreground: root.barForeground
    text: root.vertical ? "" : "  " + (root.latest ? root.latest.word.slice(0, 18) + (root.latest.word.length > 18 ? "…" : "") : "Lexicon") + "  ·  " + root.words.length
    tooltipText: root.latest ? root.latest.word + "  ×" + (root.latest.used || 0) : "Lexicon Vocabulary"
    onPressed: root.toggle()
  }

  Ui.KeyboardPanel {
    id: panel
    bar: root.bar
    anchorItem: button
    owner: root
    contentWidth: Math.min(Commons.Style.space(458), Math.max(280, width - 2 * margin - 2 * padding - (root.vertical ? root.barSize : 0)))
    contentHeight: Math.min(Commons.Style.space(552), Math.max(260, height - 2 * margin - 2 * padding - root.barSize))
    focusTarget: loadedContent
    content: Vocabulary {
      store: root
      ink: Commons.Color.foreground
      accent: Commons.Color.accent
      paper: Commons.Color.background
      warning: Commons.Color.urgent
      family: root.host ? root.host.fontFamily : "monospace"
      unit: Commons.Style.space(100) / 100
      dateLocale: Commons.I18n.formatLocale
    }
  }
}
