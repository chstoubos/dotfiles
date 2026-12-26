// arch-hypr SDDM theme: Gruvbox, round corners, minimal.
// Based on Omarchy's SDDM theme (MIT, see LICENSE), with a user and session
// picker added and the image assets replaced by plain shapes.
//
// Click the user or session name for a menu (Up/Down, Enter and Esc work in it).
// With a single user, the name is plain text. The gear at the bottom left has
// Reboot and Power off.
//
// With a fingerprint sensor (install.sh detects it), Enter on an empty password
// starts the sensor. SDDM can only do one check at a time, so a password entered
// while the sensor is on is checked as soon as the sensor stops.

import QtQuick 2.15

Rectangle {
  id: root
  width: 1920
  height: 1080
  color: "#282828"

  // Gruvbox
  readonly property color fg:     "#d4be98"
  readonly property color bright: "#ebdbb2"
  readonly property color dim:    "#928374"
  readonly property color accent: "#7daea3"
  readonly property color red:    "#ea6962"
  readonly property string font:  "JetBrainsMono Nerd Font"

  // Scale everything with the screen height (1.0 at 1080p)
  readonly property real s: Math.max(1, height / 1080)

  property int userIndex: userModel.lastIndex >= 0 ? userModel.lastIndex : 0
  property int sessionIndex: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
  property bool loginFailed: false
  property bool busy: false

  // Line under the username. Empty shows the fingerprint hint, if there's a sensor.
  readonly property bool hasFinger: String(config.fingerprint) === "true"
  property string message: ""
  property bool messageIsError: false
  property bool fingerOn: false      // the current check is a fingerprint one
  property bool queued: false        // a password is waiting for the sensor to stop
  property bool noMatch: false       // this fingerprint check had a wrong finger
  property bool timedOut: false      // ... or no finger at all
  property string pamMessage: ""     // last text from SDDM
  property string lockout: ""        // "(10 minutes left to unlock)"
  property int fails: 0              // login failures since that text

  // Dropdown: which list it shows ("user", "session", "power" or "" when
  // closed) and the highlighted row (-1 = none)
  property string menuFor: ""
  property int menuIndex: 0
  readonly property bool menuOpen: menuFor !== ""
  readonly property bool manyUsers: users.count > 1

  ListModel {
    id: powerModel
    ListElement { name: "Reboot" }
    ListElement { name: "Power off" }
  }

  // Hidden lists that give us each user's and session's name
  Repeater { id: users;    model: userModel;    delegate: Item { property string uname: model.name } }
  Repeater { id: sessions; model: sessionModel; delegate: Item { property string sname: model.name } }

  // Re-evaluated whenever the lists finish loading or the choice changes
  readonly property string currentUser:    users.count > 0 && users.itemAt(userIndex) ? users.itemAt(userIndex).uname : ""
  readonly property string currentSession: sessions.count > 0 && sessions.itemAt(sessionIndex) ? sessions.itemAt(sessionIndex).sname : ""

  // First session whose name mentions uwsm, used when there's no saved choice
  function uwsmSession() {
    for (var i = 0; i < sessions.count; i++) {
      var it = sessions.itemAt(i)
      if (it && it.sname.toLowerCase().indexOf("uwsm") !== -1) return i
    }
    return 0
  }

  function openMenu(kind, label) {
    menuFor = kind
    if (menuList.count === 0) { closeMenu(); return }
    // Nothing is highlighted in the power menu, so a stray Enter only closes it
    menuIndex = kind === "user" ? userIndex : kind === "session" ? sessionIndex : -1
    // Below the label, or above it when there's no room
    var p = label.mapToItem(root, 0, 0)
    var below = p.y + label.height + 8 * s
    menu.x = Math.max(0, Math.min(kind === "power" ? p.x : p.x - 14 * s, width - menu.width))
    menu.y = below + menu.height <= height ? below : Math.max(0, p.y - 8 * s - menu.height)
    password.forceActiveFocus()
  }
  function closeMenu() { menuFor = "" }
  function moveMenu(step) { menuIndex = menuIndex < 0 ? (step > 0 ? 0 : menuList.count - 1) : (menuIndex + step + menuList.count) % menuList.count }
  function pick(i) {
    if (menuFor === "power") {
      if (i === 0) sddm.reboot()
      else if (i === 1) sddm.powerOff()
    }
    else if (menuFor === "session") sessionIndex = i
    else if (i !== userIndex) { userIndex = i; password.text = ""; queued = false }
    closeMenu()
    password.forceActiveFocus()
  }

  // Keys while the dropdown is open; everything else is ignored until it closes
  function menuKey(key) {
    if (key === Qt.Key_Down) moveMenu(1)
    else if (key === Qt.Key_Up) moveMenu(-1)
    else if (key === Qt.Key_Return || key === Qt.Key_Enter) pick(menuIndex)
    else if (key === Qt.Key_Escape) closeMenu()
  }

  function say(text, isError) { message = text; messageIsError = isError }

  function doLogin() {
    if (busy) {
      if (fingerOn && password.text !== "") {
        queued = true
        say("Checking your password when the sensor stops…", false)
      }
      return
    }
    busy = true
    queued = false
    fingerOn = hasFinger && password.text === ""
    noMatch = false
    timedOut = false
    pamMessage = ""
    lockout = ""
    fails = 0
    loginFailed = false
    say(" ", false)                 // hides the hint while checking
    sddm.login(currentUser, password.text, sessionIndex)
  }

  // SDDM reports a failure for every bad scan, and two in a row at the very end
  function fingerFailed() {
    if (fails < 2) {
      if (/match/i.test(pamMessage)) noMatch = true
      if (!queued) say(/match/i.test(pamMessage) ? "Fingerprint not recognized. Try again"
                                                 : "Couldn't read your finger. Try again", true)
      return
    }
    busy = false
    fingerOn = false
    if (queued) { queuedLogin.start(); return }
    if (noMatch) say("Fingerprint not recognized. Type your password, or press Enter to try again", true)
    else if (timedOut) say("No finger detected. Type your password, or press Enter to try again", true)
    else say("Fingerprint isn't working. Type your password", true)
    if (password.text === "") loginFailed = true
  }

  function passwordFailed() {
    busy = false
    password.text = ""              // clear first: editing the text resets the error
    loginFailed = true
    if (lockout !== "") say("Too many wrong passwords " + lockout, true)
    else if (pamMessage === "" || /authentication failure/i.test(pamMessage))
      say("Wrong password. Try again" + (hasFinger ? ", or press Enter to use your fingerprint" : ""), true)
    else say(pamMessage, true)      // e.g. an expired account
    password.forceActiveFocus()
  }

  // SDDM needs a moment to finish one check before it accepts the next
  Timer {
    id: queuedLogin
    interval: 700
    onTriggered: if (root.queued && password.text !== "") root.doLogin()
  }

  Connections {
    target: sddm
    function onInformationMessage(message) {
      root.pamMessage = message
      root.fails = 0
      if (/left to unlock/i.test(message)) root.lockout = message
      if (!root.fingerOn) return
      if (/timed out/i.test(message)) root.timedOut = true
      // "Place your finger…", also repeated after a bad scan: keep that error
      if (/^(place|swipe) your/i.test(message) && !/again/i.test(message) && !root.messageIsError && !root.queued)
        root.say("Touch the fingerprint sensor", false)
    }
    function onLoginFailed() {
      root.fails++
      if (root.fingerOn) root.fingerFailed()
      else if (!queuedLogin.running) root.passwordFailed()
    }
    function onLoginSucceeded() { root.loginFailed = false; root.say(" ", false) }
  }

  Column {
    id: form
    anchors.centerIn: parent
    spacing: 40 * root.s

    // Arch logo, copied in from /usr/share/pixmaps during setup
    Image {
      id: logo
      source: "logo.svg"
      sourceSize.width: 520 * root.s
      width: 520 * root.s
      height: status === Image.Ready ? Math.round(width * implicitHeight / Math.max(1, implicitWidth)) : 0
      fillMode: Image.PreserveAspectFit
      smooth: true
      anchors.horizontalCenter: parent.horizontalCenter
    }

    Column {
      anchors.horizontalCenter: parent.horizontalCenter
      spacing: 16 * root.s

      Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 15 * root.s

        // Lock icon (Nerd Font glyph)
        Text {
          text: "\uf023"
          font.family: root.font
          font.pixelSize: 30 * root.s
          color: root.loginFailed ? root.red : root.fg
          anchors.verticalCenter: parent.verticalCenter
        }

        // Password box
        Rectangle {
          id: box
          width: 286 * root.s
          height: 48 * root.s
          color: "transparent"
          radius: 12 * root.s
          border.width: 2 * root.s
          border.color: root.loginFailed ? root.red : (password.activeFocus ? root.fg : root.dim)

          Row {
            anchors.left: parent.left
            anchors.leftMargin: 20 * root.s
            anchors.verticalCenter: parent.verticalCenter
            spacing: 5 * root.s
            Repeater {
              model: Math.min(password.text.length, 21)
              Rectangle { width: 7 * root.s; height: 7 * root.s; radius: width / 2; color: root.fg }
            }
          }

          TextInput {
            id: password
            anchors.fill: parent
            anchors.leftMargin: 20 * root.s
            anchors.rightMargin: 20 * root.s
            verticalAlignment: TextInput.AlignVCenter
            echoMode: TextInput.Password
            font.family: root.font
            font.pixelSize: 24 * root.s
            color: "transparent"
            selectionColor: "transparent"
            selectedTextColor: "transparent"
            cursorDelegate: Item {}
            focus: true
            onTextChanged: {
              root.loginFailed = false
              if (!root.busy && text !== "") root.say("", false)
            }

            Keys.onPressed: function(event) {
              if (root.menuOpen) { root.menuKey(event.key); event.accepted = true }
              else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { root.doLogin(); event.accepted = true }
            }
          }
        }
      }

      // User · session (click for a menu; a single user is plain text)
      Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 12 * root.s

        Text {
          id: userLabel
          text: root.currentUser + (root.manyUsers ? " \uf0d7" : "")
          font.family: root.font
          font.pixelSize: 14 * root.s
          color: root.dim
          MouseArea { anchors.fill: parent; enabled: root.manyUsers; cursorShape: Qt.PointingHandCursor; onClicked: root.openMenu("user", userLabel) }
        }
        Text { text: "·"; font.family: root.font; font.pixelSize: 14 * root.s; color: root.dim }
        Text {
          id: sessionLabel
          text: root.currentSession + " \uf0d7"
          font.family: root.font
          font.pixelSize: 14 * root.s
          color: root.accent
          MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.openMenu("session", sessionLabel) }
        }
      }
    }
  }

  // Fingerprint hint, and what went wrong. Outside the column, so nothing moves.
  Text {
    anchors.top: form.bottom
    anchors.topMargin: 20 * root.s
    anchors.horizontalCenter: parent.horizontalCenter
    textFormat: Text.PlainText
    text: root.message !== "" ? root.message : root.hasFinger ? "Type your password, or press Enter to use your fingerprint" : ""
    font.family: root.font
    font.pixelSize: 14 * root.s
    color: root.messageIsError ? root.red : root.dim
  }

  // Power menu (gear icon, Nerd Font glyph)
  Text {
    id: gear
    anchors.left: parent.left
    anchors.leftMargin: 24 * root.s
    anchors.verticalCenter: clock.verticalCenter
    text: "\uf013"
    font.family: root.font
    font.pixelSize: 22 * root.s
    color: root.menuFor === "power" ? root.accent : (gearMouse.containsMouse ? root.fg : root.dim)
    MouseArea {
      id: gearMouse
      anchors.fill: parent
      anchors.margins: -8 * root.s
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: root.openMenu("power", gear)
    }
  }

  // Clock
  Text {
    id: clock
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    anchors.margins: 24 * root.s
    font.family: root.font
    font.pixelSize: 13 * root.s
    color: root.dim
    function tick() { text = Qt.formatDateTime(new Date(), "dddd, d MMMM yyyy · HH:mm") }
    Component.onCompleted: tick()
    Timer { interval: 10000; running: true; repeat: true; onTriggered: clock.tick() }
  }

  // Clicking anywhere outside the dropdown closes it
  MouseArea {
    anchors.fill: parent
    enabled: root.menuOpen
    onClicked: root.closeMenu()
  }

  // User / session / power menu
  Rectangle {
    id: menu
    visible: root.menuOpen
    width: menuRows.width + 2 * border.width
    height: menuList.count * 34 * root.s + 2 * border.width
    color: root.color
    radius: 8 * root.s
    border.width: 2 * root.s
    border.color: root.accent

    Column {
      id: menuRows
      x: menu.border.width
      y: menu.border.width
      width: (root.menuFor === "power" ? 150 : 300) * root.s

      Repeater {
        id: menuList
        model: root.menuFor === "user" ? userModel : root.menuFor === "session" ? sessionModel : root.menuFor === "power" ? powerModel : null
        Rectangle {
          width: menuRows.width
          height: 34 * root.s
          radius: menu.radius - menu.border.width   // follows the menu's corners
          color: index === root.menuIndex ? "#3c3836" : "transparent"
          Text {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 12 * root.s
            anchors.rightMargin: 12 * root.s
            anchors.verticalCenter: parent.verticalCenter
            text: model.name
            elide: Text.ElideRight
            font.family: root.font
            font.pixelSize: 14 * root.s
            color: root.menuFor !== "power" && index === (root.menuFor === "user" ? root.userIndex : root.sessionIndex) ? root.accent : root.fg
          }
          MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPositionChanged: root.menuIndex = index
            onClicked: root.pick(index)
          }
        }
      }
    }
  }

  Component.onCompleted: {
    if (sessionModel.lastIndex < 0) sessionIndex = uwsmSession()
    password.forceActiveFocus()
  }
}
