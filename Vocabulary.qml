pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic as Controls

FocusScope {
  id: view
  required property var store
  required property color ink
  required property color accent
  required property color paper
  required property color warning
  required property string family
  required property real unit
  required property string dateLocale

  readonly property bool ru: store.language === "ru"
  readonly property color muted: Qt.alpha(ink, 0.67)
  readonly property color surface: Qt.alpha(ink, 0.055)
  readonly property color line: Qt.alpha(ink, 0.14)
  readonly property var sorting: ru ? ["Новые", "А–Я", "Редкие", "Частые"] : ["Newest", "A–Z", "Least used", "Most used"]
  readonly property var agents: ["", "codex", "opencode", "claude", "gemini"]
  readonly property var errors: ({
    invalidWord: ru ? "Введите слово или фразу" : "Enter a word or phrase",
    duplicate: ru ? "Уже в словаре" : "Already saved",
    changed: ru ? "Список изменился. Проверьте выбор." : "List changed. Check your selection.",
    invalidFile: ru ? "Проверьте JSON в ~/.lexicon" : "Check the JSON files in ~/.lexicon",
    selectAgent: ru ? "Выберите ИИ в настройках" : "Select an agent in Settings",
    missingAgent: ru ? "Команда ИИ не найдена" : "Agent not found on PATH",
    timeout: ru ? "Время ожидания истекло" : "The request timed out",
    failed: ru ? "Нет ответа. Проверьте вход в ИИ." : "No reply. Check your agent sign-in.",
    mic: ru ? "Настройте диктовку в Omarchy" : "Set up dictation in Omarchy first"
  })

  property string page: "list"
  property string selected: ""
  property int order: 0
  property var toRemove: []
  property string today: Qt.formatDate(new Date(), "yyyy-MM-dd")
  readonly property string cutoff: {
    const d = new Date(today + "T12:00:00")
    d.setDate(d.getDate() - 30)
    return Qt.formatDate(d, "yyyy-MM-dd")
  }
  readonly property string query: search.text.trim().toLowerCase().replace(/\s+/g, " ")
  readonly property var entry: store.words.find(row => row.word === selected)
  readonly property var note: store.notes[selected]
  readonly property bool hasNote: !!note && note.lang === store.language && !!note.text
  readonly property var oldWords: store.words.filter(row => row.added < cutoff).map(row => row.word)
  readonly property var results: {
    let rows = store.words.slice().reverse().filter(row => row.word.toLowerCase().includes(query))
    return rows.sort((a, b) => {
      if (order === 1) return a.word.localeCompare(b.word)
      if (order >= 2) {
        const diff = (a.used || 0) - (b.used || 0)
        if (diff) return order === 2 ? diff : -diff
      }
      return b.added.localeCompare(a.added)
    })
  }
  readonly property bool exact: results.some(row => row.word.toLowerCase() === query)

  function px(n) { return Math.round(n * unit) }
  function dateLabel(added) {
    return new Date(added + "T12:00:00").toLocaleDateString(Qt.locale(dateLocale), "d MMM yyyy")
  }
  function home() {
    today = Qt.formatDate(new Date(), "yyyy-MM-dd")
    search.clear()
    backToList()
  }
  function backToList() {
    page = "list"
    selected = ""
    toRemove = []
    store.error = ""
    search.forceActiveFocus()
  }
  function showWord(word) {
    selected = word
    page = "details"
    store.error = ""
    view.forceActiveFocus()
  }
  function goBack() {
    if (toRemove.length) toRemove = []
    else if (page === "edit") showWord(selected)
    else if (page !== "list") backToList()
    else if (search.text) search.clear()
    else store.close()
  }
  Keys.onEscapePressed: goBack()

  Connections {
    target: view.store
    function onSaved(action, word) {
      if (action === "add" || action === "rename") {
        search.clear()
        if (action === "rename" || view.store.options.auto) view.showWord(word)
        else view.backToList()
      } else if (action === "delete" || action === "prune") view.home()
    }
  }

  component Label: Text {
    textFormat: Text.PlainText
    color: view.ink
    font.family: view.family
    font.pixelSize: view.px(14)
    verticalAlignment: Text.AlignVCenter
    elide: Text.ElideRight
  }
  component Chip: Controls.Button {
    id: chip
    property bool chosen: false
    property bool danger: false
    padding: view.px(9)
    implicitHeight: view.px(34)
    opacity: enabled ? 1 : 0.48
    background: Rectangle {
      color: chip.chosen ? view.accent : chip.hovered || chip.down ? Qt.alpha(view.accent, 0.16) : view.surface
      border.color: chip.visualFocus ? view.accent : "transparent"
      radius: view.px(6)
    }
    contentItem: Label {
      text: chip.text
      horizontalAlignment: Text.AlignHCenter
      color: chip.chosen ? view.paper : chip.danger ? view.warning : view.ink
      font.pixelSize: view.px(13)
      font.bold: chip.chosen
    }
  }
  component Field: Controls.TextField {
    id: field
    Layout.fillWidth: true
    implicitHeight: view.px(42)
    maximumLength: 240
    selectByMouse: true
    font.family: view.family
    font.pixelSize: view.px(14)
    leftPadding: view.px(12)
    color: view.ink
    placeholderTextColor: view.muted
    selectionColor: view.accent
    selectedTextColor: view.paper
    background: Rectangle {
      color: view.surface
      border.color: field.activeFocus ? view.accent : view.line
      radius: view.px(7)
    }
  }
  component Hint: Label {
    Layout.fillWidth: true
    color: view.muted
    font.pixelSize: view.px(13)
    wrapMode: Text.Wrap
    elide: Text.ElideNone
  }

  ColumnLayout {
    anchors.fill: parent
    spacing: view.px(13)
    RowLayout {
      spacing: view.px(10)
      Chip {
        visible: view.page !== "list"
        text: "←"
        Accessible.name: view.ru ? "Назад" : "Back"
        onClicked: view.goBack()
      }
      Label {
        Layout.fillWidth: true
        text: view.page === "settings" ? (view.ru ? "Настройки" : "Settings") : (view.ru ? "Лексикон" : "Lexicon")
        font.family: "serif"
        font.pixelSize: view.px(28)
        font.bold: true
      }
      Label {
        visible: view.page === "list"
        text: (view.ru ? "Слов: " : "Words: ") + view.store.words.length
        color: view.accent
      }
      Chip {
        visible: view.page !== "settings"
        text: "⚙"
        Accessible.name: view.ru ? "Настройки" : "Settings"
        onClicked: {
          view.toRemove = []
          view.page = "settings"
          view.store.error = ""
          view.forceActiveFocus()
        }
      }
      Chip {
        text: "×"
        Accessible.name: view.ru ? "Закрыть" : "Close"
        onClicked: view.store.close()
      }
    }
    Hint {
      visible: !!view.store.error
      text: view.errors[view.store.error] || (view.ru ? "Не удалось записать файл" : "Could not save changes")
      color: view.warning
    }

    ColumnLayout {
      visible: view.page === "list"
      Layout.fillWidth: true
      Layout.fillHeight: true
      spacing: view.px(12)
      RowLayout {
        spacing: view.px(8)
        Field {
          id: search
          focus: true
          readOnly: view.store.writing
          placeholderText: view.ru ? "Найти или добавить слово" : "Find or add a word"
          onTextEdited: view.store.error = ""
          onAccepted: {
            if (view.store.writing) return
            if (view.exact) view.showWord(view.results.find(row => row.word.toLowerCase() === view.query).word)
            else if (view.query) view.store.change("add", text)
          }
          Keys.onDownPressed: if (list.count) { list.forceActiveFocus(); list.currentIndex = 0 }
        }
        Chip {
          text: ""
          Accessible.name: view.ru ? "Диктовка" : "Toggle dictation"
          onClicked: { search.forceActiveFocus(); view.store.dictate() }
        }
        Chip {
          text: view.exact ? (view.ru ? "Открыть" : "Open") : (view.ru ? "+ Слово" : "+ Add")
          chosen: true
          enabled: !!view.query && !view.store.writing
          onClicked: search.accepted()
        }
      }
      RowLayout {
        spacing: view.px(5)
        Repeater {
          model: view.sorting
          Chip {
            required property string modelData
            required property int index
            text: modelData
            Layout.fillWidth: true
            chosen: view.order === index
            onClicked: view.order = index
          }
        }
      }
      RowLayout {
        Label {
          text: view.ru ? "МОИ СЛОВА" : "MY WORDS"
          color: view.muted
          font.pixelSize: view.px(11)
          font.letterSpacing: 1
          Layout.fillWidth: true
        }
        Label {
          text: view.ru ? "УПОМИНАНИЯ" : "MENTIONS"
          color: view.muted
          font.pixelSize: view.px(11)
          font.letterSpacing: 1
        }
      }
      ListView {
        id: list
        Layout.fillHeight: true
        Layout.fillWidth: true
        clip: true
        spacing: view.px(6)
        model: view.results
        boundsBehavior: Flickable.StopAtBounds
        Controls.ScrollBar.vertical: Controls.ScrollBar {}
        Keys.onReturnPressed: if (currentItem) view.showWord(currentItem.modelData.word)
        Keys.onUpPressed: if (currentIndex <= 0) search.forceActiveFocus(); else decrementCurrentIndex()
        delegate: Rectangle {
          id: row
          required property var modelData
          width: list.width - view.px(6)
          height: view.px(62)
          radius: view.px(8)
          color: hover.hovered || (list.activeFocus && ListView.isCurrentItem) ? Qt.alpha(view.accent, 0.15) : view.surface
          HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
          TapHandler { onTapped: view.showWord(row.modelData.word) }
          RowLayout {
            anchors.fill: parent
            anchors.leftMargin: view.px(15)
            anchors.rightMargin: view.px(14)
            ColumnLayout {
              Layout.fillWidth: true
              spacing: view.px(2)
              Label {
                text: row.modelData.word
                font.family: "serif"
                font.bold: true
                font.pixelSize: view.px(19)
                Layout.fillWidth: true
              }
              Label {
                text: view.dateLabel(row.modelData.added) + (row.modelData.added < view.cutoff ? (view.ru ? "  ·  30+ дней" : "  ·  30+ days") : "")
                color: view.muted
                font.pixelSize: view.px(12)
              }
            }
            Rectangle {
              implicitWidth: countLabel.implicitWidth + view.px(22)
              implicitHeight: view.px(28)
              color: Qt.alpha(view.accent, 0.12)
              radius: view.px(6)
              Label {
                id: countLabel
                anchors.centerIn: parent
                text: "×" + (row.modelData.used || 0)
                color: view.accent
                font.bold: true
              }
            }
            Label { text: "›"; color: view.muted; font.pixelSize: view.px(19) }
          }
        }
        Hint {
          anchors.centerIn: parent
          width: parent.width - view.px(36)
          horizontalAlignment: Text.AlignHCenter
          visible: !list.count
          text: view.query ? (view.ru ? "Совпадений нет" : "No matches") :
                (view.ru ? "Введите первое слово и нажмите Enter." : "Type your first word and press Enter.")
        }
      }
      Hint {
        text: view.ru ? "Enter  Добавить или открыть    ↓  Список    Esc  Назад" : "Enter  Add or open     ↓  Browse     Esc  Back"
        font.pixelSize: view.px(12)
      }
    }

    Controls.ScrollView {
      visible: view.page !== "list"
      Layout.fillWidth: true
      Layout.fillHeight: true
      contentWidth: availableWidth
      clip: true
      ColumnLayout {
        width: parent.width - view.px(10)
        spacing: view.px(15)
        ColumnLayout {
          visible: view.page === "settings"
          Layout.fillWidth: true
          spacing: view.px(12)
          Label { text: view.ru ? "Частота упоминаний" : "Mention frequency"; font.bold: true }
          RowLayout {
            Controls.Slider {
              id: rate
              Layout.fillWidth: true
              from: 1
              to: 100
              stepSize: 1
              value: view.store.config.rate || 2
              palette.highlight: view.accent
              onPressedChanged: if (!pressed) view.store.change("set", "rate", String(Math.round(value)))
            }
            Label { text: Math.round(rate.value) + "%"; color: view.accent }
          }
          RowLayout {
            Repeater {
              model: view.ru ? ["Чат", "Голос", "Везде"] : ["Chat", "Voice", "Both"]
              Chip {
                required property int index
                required property string modelData
                readonly property string mode: ["chat", "voice", "both"][index]
                text: modelData
                Layout.fillWidth: true
                chosen: (view.store.config.mode || "both") === mode
                onClicked: view.store.change("set", "mode", mode)
              }
            }
          }
          Hint {
            text: view.ru ? "Частота и режим применяются к ответам ассистента со скиллом Lexicon." :
                            "Frequency and mode apply to replies from an assistant with the Lexicon skill."
          }
          Chip {
            text: view.ru ? "Открыть инструкцию ↗" : "Open skill setup guide ↗"
            onClicked: Qt.openUrlExternally("https://github.com/Yoshkin-Code/lexicon#install")
          }
          Label { text: view.ru ? "Объяснения" : "Explanations"; font.bold: true }
          Flow {
            Layout.fillWidth: true
            spacing: view.px(5)
            Repeater {
              model: view.agents
              Chip {
                required property string modelData
                text: modelData || (view.ru ? "Выкл." : "Off")
                chosen: (view.store.options.agent || "") === modelData
                onClicked: view.store.change("set", "agent", modelData)
              }
            }
          }
          Hint {
            text: view.ru ? "Запрос отправляет слово выбранному ИИ. Автообъяснения отправляют каждое новое слово." :
                            "Requests send the word to the selected CLI and its provider. Auto-explain sends each new word."
          }
          Chip {
            enabled: !!view.store.options.agent
            chosen: !!view.store.options.auto
            text: (chosen ? "✓  " : "○  ") + (view.ru ? "Объяснять новые слова" : "Auto-explain new words")
            onClicked: view.store.change("set", "auto", String(!view.store.options.auto))
          }
          Chip {
            visible: view.oldWords.length > 0 && !view.toRemove.length
            danger: true
            text: (view.ru ? "Удалить старше 30 дней" : "Remove older than 30 days") + " (" + view.oldWords.length + ")"
            onClicked: view.toRemove = view.oldWords.slice()
          }
        }
        ColumnLayout {
          visible: view.page === "details" || view.page === "edit"
          Layout.fillWidth: true
          spacing: view.px(14)
          Label {
            Layout.fillWidth: true
            text: view.selected
            elide: Text.ElideNone
            wrapMode: Text.Wrap
            font.family: "serif"
            font.pixelSize: view.px(26)
            font.bold: true
          }
          Hint {
            text: view.entry ? view.dateLabel(view.entry.added) + "   ·   " + (view.ru ? "Упоминания: " : "Mentions: ") + (view.entry.used || 0) : ""
          }
          RowLayout {
            visible: view.page === "edit"
            enabled: !view.store.writing
            Field {
              id: rename
              onAccepted: view.store.change("rename", view.selected, text)
            }
            Chip { text: view.ru ? "Сохранить" : "Save"; chosen: true; onClicked: rename.accepted() }
          }
          Label {
            Layout.fillWidth: true
            visible: view.hasNote
            text: view.hasNote ? view.note.text : ""
            wrapMode: Text.Wrap
            elide: Text.ElideNone
            lineHeight: 1.3
          }
          Chip {
            visible: !view.hasNote && view.page === "details" && !view.toRemove.length
            chosen: true
            enabled: !view.store.pending
            text: view.store.pending ? (view.ru ? "Запрос…" : "Asking…") :
                  view.store.options.agent ? (view.ru ? "Спросить " : "Ask ") + view.store.options.agent :
                  (view.ru ? "Выбрать ИИ" : "Choose an agent")
            onClicked: {
              if (view.store.options.agent) view.store.explain(view.selected)
              else view.page = "settings"
            }
          }
          RowLayout {
            visible: view.page === "details" && !view.toRemove.length
            Chip {
              text: view.ru ? "Изменить" : "Rename"
              onClicked: {
                view.page = "edit"
                rename.text = view.selected
                rename.forceActiveFocus()
                rename.selectAll()
              }
            }
            Chip { text: view.ru ? "Удалить" : "Delete"; danger: true; onClicked: view.toRemove = [view.selected] }
          }
        }
        Hint {
          visible: !!view.toRemove.length
          text: (view.ru ? "Удалить из словаря: " : "Remove from your vocabulary: ") + view.toRemove.join(", ") + "?"
        }
        RowLayout {
          visible: !!view.toRemove.length
          Chip { text: view.ru ? "Отмена" : "Cancel"; onClicked: view.toRemove = [] }
          Chip {
            text: view.ru ? "Удалить" : "Delete"
            danger: true
            enabled: !view.store.writing
            onClicked: {
              if (view.page === "settings") view.store.change("prune", JSON.stringify(view.toRemove))
              else view.store.change("delete", view.selected)
            }
          }
        }
      }
    }
  }
}
