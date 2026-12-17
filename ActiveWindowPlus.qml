import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

// U Active Window: the focused window's app icon, app name and title in a soft,
// theme-aware pill. It reads only the Wayland toplevel manager and the scoped
// PluginBarApi facade (root.bar); it starts no timers or processes.
BarWidget {
  id: root
  moduleName: "io.github.ulisesqg.u-active-window"

  // --- Settings (shell.json layout entry, defaults in manifest.json) -------
  readonly property int maxLabelWidth: Math.max(80, Number(setting("maxWidth", 320)) || 320)
  readonly property bool showIcon: setting("showIcon", true) !== false
  readonly property bool showAppName: setting("showAppName", true) !== false
  readonly property bool showPill: setting("pill", true) !== false

  // --- Window state --------------------------------------------------------
  readonly property var toplevel: ToplevelManager.activeToplevel
  readonly property string appId: toplevel ? Model.plainText(toplevel.appId) : ""
  readonly property string rawTitle: toplevel ? Model.plainText(toplevel.title) : ""
  readonly property bool isWebApp: Model.webAppKey(appId) !== null
  // Web app windows are matched to their launcher by host first: a fuzzy
  // lookup on "brave-chatgpt.com__-Default" finds nothing, or the browser.
  readonly property var desktopEntry: {
    if (!appId) return null
    var values = DesktopEntries.applications.values
    if (isWebApp) {
      var list = []
      for (var i = 0; i < values.length; i++)
        list.push({ startupClass: values[i].startupClass, exec: values[i].execString })
      var index = Model.webAppEntryIndex(appId, list)
      if (index >= 0) return values[index]
    }
    return DesktopEntries.heuristicLookup(appId)
  }
  readonly property string appName: Model.prettyAppName(appId, desktopEntry ? desktopEntry.name : "")
  readonly property string title: {
    var t = showAppName ? Model.trimAppSuffix(rawTitle, appName) : rawTitle
    return t || appName
  }
  // Icon URLs in the order to try them: the icon files in the XDG icon
  // folders first, then the themed lookup. Qt caches the icon theme when the
  // shell starts, so an icon installed later (a new web app's favicon) is
  // missing from it, and image://icon/ draws a placeholder rather than
  // failing. A missing file does fail, and the image steps to the next one.
  readonly property var iconCandidates: {
    var name = desktopEntry && desktopEntry.icon ? String(desktopEntry.icon) : appId
    if (!name) return []
    if (name.indexOf("/") === 0) return ["file://" + name]
    var home = Quickshell.env("HOME") || ""
    var dataHome = Quickshell.env("XDG_DATA_HOME") || (home ? home + "/.local/share" : "")
    var out = Model.iconFileCandidates(name, dataHome, home)
    var themed = Quickshell.iconPath(name, true)
    if (themed) out.push(themed)
    return out
  }
  property int iconIndex: 0
  onIconCandidatesChanged: iconIndex = 0
  readonly property string iconSource: iconIndex < iconCandidates.length ? iconCandidates[iconIndex] : ""
  readonly property string fallbackGlyph: String.fromCodePoint(isWebApp ? 0xF059F : 0xF08C6) // md-web : md-application
  readonly property bool hasWindow: !!toplevel && (title !== "" || appName !== "")

  // --- Bar state -----------------------------------------------------------
  readonly property color fg: bar ? bar.barForeground : Commons.Color.foreground
  readonly property string fontFamily: bar && bar.fontFamily ? bar.fontFamily : Style.font.family
  readonly property bool animate: !!bar && bar.foregroundAnimationEnabled && !bar.barHidden
    && !bar.sessionLocked && !underFullscreen
  readonly property bool hovered: mouseArea.containsMouse
  readonly property int iconPx: Style.bar.iconCanvas
  readonly property int pillHeight: Math.max(iconPx + Style.space(4), barSize - Style.space(8))

  property bool popupOpen: false
  function close() { popupOpen = false }

  visible: hasWindow
  implicitWidth: !hasWindow ? 0
    : vertical ? barSize
    : Math.min(maxLabelWidth, content.implicitWidth) + Style.spacing.controlPaddingX * 2
  implicitHeight: !hasWindow ? 0 : vertical ? pillHeight + Style.space(6) : barSize

  Behavior on implicitWidth {
    enabled: root.animate && !root.vertical
    NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic }
  }

  // A short settle when focus moves to a different window (not on every
  // title change, which terminals and browsers do constantly).
  onToplevelChanged: if (animate && hasWindow) settle.restart()
  SequentialAnimation {
    id: settle
    PropertyAction { target: content; property: "opacity"; value: 0.35 }
    PropertyAction { target: content; property: "slide"; value: Style.space(4) }
    ParallelAnimation {
      NumberAnimation { target: content; property: "opacity"; to: 1; duration: Style.duration(180); easing.type: Easing.OutCubic }
      NumberAnimation { target: content; property: "slide"; to: 0; duration: Style.duration(180); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
    }
  }

  // --- Pill ----------------------------------------------------------------
  Rectangle {
    id: pill
    visible: root.showPill || root.hovered || root.popupOpen
    anchors.centerIn: parent
    width: root.vertical ? root.pillHeight : parent.width - Style.space(4)
    height: root.pillHeight
    radius: height / 2
    color: root.popupOpen ? Style.selectedFillFor(root.fg, Commons.Color.accent)
      : root.hovered ? Style.hoverFillFor(root.fg, Commons.Color.accent)
      : Style.normalFillFor(root.fg, Commons.Color.accent)
    border.width: Style.spacing.hairline
    border.color: Qt.alpha(Commons.Color.accent, root.hovered || root.popupOpen ? 0.55 : 0.22)
    Behavior on color {
      enabled: root.animate
      ColorAnimation { duration: Style.duration(140) }
    }
  }

  // --- Content -------------------------------------------------------------
  Item {
    id: content
    property real slide: 0
    anchors.fill: parent
    anchors.leftMargin: root.vertical ? 0 : Style.spacing.controlPaddingX
    anchors.rightMargin: root.vertical ? 0 : Style.spacing.controlPaddingX
    clip: !root.vertical
    implicitWidth: row.implicitWidth

    Row {
      id: row
      spacing: Style.spacing.md
      x: (root.vertical ? (parent.width - iconBox.width) / 2
          : root.fixedEdge === "end" ? Math.min(0, parent.width - implicitWidth)
          : root.fixedEdge === "start" ? 0
          : Math.min(0, (parent.width - implicitWidth) / 2)) + content.slide
      anchors.verticalCenter: parent.verticalCenter

      Item {
        id: iconBox
        visible: root.showIcon || root.vertical
        width: root.iconPx
        height: root.iconPx
        anchors.verticalCenter: parent.verticalCenter

        Image {
          id: appIcon
          anchors.fill: parent
          source: root.iconSource
          fillMode: Image.PreserveAspectFit
          asynchronous: true
          smooth: true
          mipmap: true
          sourceSize.width: Math.round(root.iconPx * 2)
          sourceSize.height: Math.round(root.iconPx * 2)
          visible: status === Image.Ready
          onStatusChanged: if (status === Image.Error && root.iconIndex < root.iconCandidates.length) root.iconIndex++
        }
        Text {
          anchors.centerIn: parent
          visible: appIcon.status !== Image.Ready
          textFormat: Text.PlainText
          text: root.fallbackGlyph
          color: Commons.Color.accent
          font.family: root.fontFamily
          font.pixelSize: Style.bar.iconFont
        }
      }

      Text {
        id: appLabel
        visible: !root.vertical && root.showAppName && root.appName !== ""
          && root.appName !== root.title
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: root.appName
        color: Commons.Color.accent
        font.family: root.fontFamily
        font.pixelSize: Style.font.bodySmall
        font.weight: Font.DemiBold
        font.letterSpacing: 0.3
      }

      Rectangle {
        visible: appLabel.visible
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(2, Style.space(3))
        height: width
        radius: width / 2
        color: root.fg
        opacity: 0.35
      }

      Text {
        id: titleLabel
        visible: !root.vertical
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: root.title
        color: root.fg
        opacity: root.hovered ? 1 : 0.88
        font.family: root.fontFamily
        font.pixelSize: Style.font.body
        elide: Text.ElideRight
        // Leave room for the icon and app name inside maxWidth.
        width: Math.min(implicitWidth, Math.max(Style.space(40),
          root.maxLabelWidth - (iconBox.visible ? iconBox.width + row.spacing : 0)
          - (appLabel.visible ? appLabel.implicitWidth + row.spacing * 2 + Style.space(3) : 0)))
      }
    }
  }

  // --- Input ---------------------------------------------------------------
  MouseArea {
    id: mouseArea
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
    cursorShape: Qt.PointingHandCursor

    onClicked: function(mouse) {
      if (!root.toplevel) return
      if (mouse.button === Qt.MiddleButton) {
        root.popupOpen = false
        root.toplevel.close()
      } else {
        root.popupOpen = !root.popupOpen
      }
    }
    onEntered: if (root.bar && !root.popupOpen) root.bar.showTooltip(root, Model.escapeMarkup(
      root.appName && root.appName !== root.rawTitle ? root.appName + " — " + root.rawTitle : root.rawTitle))
    onExited: if (root.bar) root.bar.hideTooltip(root)
  }

  onPopupOpenChanged: if (popupOpen && bar) bar.hideTooltip(root)
  onHasWindowChanged: if (!hasWindow) popupOpen = false

  // --- Details card --------------------------------------------------------
  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(320))
    contentHeight: popup.fittedContentHeight(card.implicitHeight)

    Column {
      id: card
      width: parent.width
      spacing: Style.spacing.lg

      Row {
        width: parent.width
        spacing: Style.spacing.xl

        Rectangle {
          id: heroBox
          width: Style.space(44)
          height: width
          radius: Style.space(12)
          color: Style.normalFillFor(Commons.Color.popups.text, Commons.Color.accent)
          border.width: Style.spacing.hairline
          border.color: Qt.alpha(Commons.Color.accent, 0.35)

          Image {
            id: heroIcon
            anchors.centerIn: parent
            width: Style.space(30)
            height: width
            source: popup.visible ? root.iconSource : ""
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            mipmap: true
            sourceSize.width: Style.space(60)
            sourceSize.height: Style.space(60)
            visible: status === Image.Ready
          }
          Text {
            anchors.centerIn: parent
            visible: heroIcon.status !== Image.Ready
            textFormat: Text.PlainText
            text: root.fallbackGlyph
            color: Commons.Color.accent
            font.family: Style.font.family
            font.pixelSize: Style.font.display
          }
        }

        Column {
          anchors.verticalCenter: heroBox.verticalCenter
          width: parent.width - heroBox.width - parent.spacing
          spacing: Style.spacing.xxs

          Text {
            width: parent.width
            textFormat: Text.PlainText
            text: strings.t("popup.app")
            color: Commons.Color.popups.text
            opacity: 0.6
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
          }
          Text {
            width: parent.width
            textFormat: Text.PlainText
            text: root.appName
            color: Commons.Color.accent
            font.family: Style.font.family
            font.pixelSize: Style.font.heading
            font.bold: true
            elide: Text.ElideRight
          }
        }
      }

      Rectangle {
        width: parent.width
        height: Style.spacing.hairline
        color: Commons.Color.popups.text
        opacity: 0.12
      }

      Column {
        width: parent.width
        spacing: Style.spacing.xxs
        Text {
          textFormat: Text.PlainText
          text: strings.t("popup.title")
          color: Commons.Color.popups.text
          opacity: 0.6
          font.family: Style.font.family
          font.pixelSize: Style.font.caption
        }
        Text {
          width: parent.width
          textFormat: Text.PlainText
          text: root.rawTitle
          color: Commons.Color.popups.text
          font.family: Style.font.family
          font.pixelSize: Style.font.body
          wrapMode: Text.Wrap
          maximumLineCount: 4
          elide: Text.ElideRight
        }
      }

      Column {
        width: parent.width
        spacing: Style.spacing.xxs
        visible: root.appId !== ""
        Text {
          textFormat: Text.PlainText
          text: strings.t("popup.id")
          color: Commons.Color.popups.text
          opacity: 0.6
          font.family: Style.font.family
          font.pixelSize: Style.font.caption
        }
        Text {
          width: parent.width
          textFormat: Text.PlainText
          text: root.appId
          color: Commons.Color.popups.text
          opacity: 0.85
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
          elide: Text.ElideMiddle
        }
      }

      Text {
        width: parent.width
        textFormat: Text.PlainText
        text: strings.t("popup.hint")
        color: Commons.Color.popups.text
        opacity: 0.45
        font.family: Style.font.family
        font.pixelSize: Style.font.caption
        wrapMode: Text.Wrap
      }
    }
  }
}
