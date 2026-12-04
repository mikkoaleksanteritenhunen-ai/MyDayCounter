import QtQuick 2.0
import Sailfish.Silica 1.0
import "../Database.js" as Database

Page {
    id: page

    property bool loadingSettings: true
    property bool databaseInitialized: false
    property string statusMessage: ""
    property string latestBackupText: qsTr("No backup")
    property int backupCount: 0

    property string slot1Text: qsTr("Next upcoming event")
    property string slot2Text: qsTr("Not pinned")
    property string slot3Text: qsTr("Not pinned")
    property bool slot1IsSelected: false
    property bool slot2HasEvent: false
    property bool slot3HasEvent: false

    allowedOrientations: Orientation.All

    function stringToBoolean(value, defaultValue) {
        if (value === undefined || value === null) return defaultValue
        var text = String(value).toLowerCase()
        if (value === true || value === 1 || text === "1" || text === "true") return true
        if (value === false || value === 0 || text === "0" || text === "false") return false
        return defaultValue
    }

    function safeString(value) {
        return value === undefined || value === null ? "" : String(value)
    }

    function eventName(eventData) {
        if (!eventData) return ""
        var name = safeString(eventData.name)
        if (name.length === 0) name = safeString(eventData.eventName)
        return name.length > 0 ? name : qsTr("Unnamed event")
    }

    function showStatus(message) {
        statusMessage = safeString(message)
        statusTimer.restart()
    }

    function goHome() {
        pageStack.pop(null)
    }

    function openAboutPage() {
        pageStack.push(Qt.resolvedUrl("AboutPage.qml"))
    }

    function nextUpcomingEventText() {
        var data = null

        try {
            data = Database.getHomeEvent()
        } catch (error) {
            console.log("Settingspage: Could not load next upcoming event: " + error)
            return qsTr("Next upcoming event is unavailable")
        }

        if (!data) {
            return qsTr("No upcoming events")
        }

        var name = eventName(data)
        var dateValue = safeString(data.eventDate)
        if (dateValue.length === 0) dateValue = safeString(data.event_date)

        var timeValue = safeString(data.eventTime)
        if (timeValue.length === 0) timeValue = safeString(data.event_time)

        var dateAndTime = dateValue
        if (timeValue.length > 0) {
            dateAndTime += (dateAndTime.length > 0 ? " " : "") + timeValue
        }

        return dateAndTime.length > 0
                ? qsTr("Next: %1 (%2)").arg(name).arg(dateAndTime)
                : qsTr("Next: %1").arg(name)
    }

    function pinnedEventText(slotNumber) {
        var eventId = parseInt(
                    Database.getSetting(
                        "homeEventSlot" + slotNumber + "EventId",
                        "-1"), 10)

        if (isNaN(eventId) || eventId < 0) return qsTr("Not pinned")

        var data = null
        try {
            data = Database.getEvent(eventId)
        } catch (error) {
            console.log("Settingspage: Could not load slot " + slotNumber + ": " + error)
        }

        if (!data) {
            Database.setSetting("homeEventSlot" + slotNumber + "EventId", "-1")
            if (slotNumber === 1) Database.setSetting("homeEventSlot1Mode", "next")
            return qsTr("Not pinned")
        }

        return eventName(data)
    }

    function updateHomeEventSlotInformation() {
        var mode = safeString(
                    Database.getSetting(
                        "homeEventSlot1Mode",
                        "next"))

        slot1IsSelected = mode === "selected"

        if (slot1IsSelected) {
            var selectedText = pinnedEventText(1)

            if (selectedText === qsTr("Not pinned")) {
                // Invalid or deleted selection. Return slot 1 to automatic mode.
                Database.setSetting("homeEventSlot1Mode", "next")
                Database.setSetting("homeEventSlot1EventId", "-1")
                Database.setSetting("homeEventMode", "next")
                Database.setSetting("selectedHomeEventId", "-1")
                slot1IsSelected = false
                slot1Text = nextUpcomingEventText()
            } else {
                slot1Text = qsTr("Pinned: %1").arg(selectedText)
            }
        } else {
            // Keep both the new and legacy setting keys synchronized.
            Database.setSetting("homeEventSlot1Mode", "next")
            Database.setSetting("homeEventSlot1EventId", "-1")
            Database.setSetting("homeEventMode", "next")
            Database.setSetting("selectedHomeEventId", "-1")
            slot1Text = nextUpcomingEventText()
        }

        var second = pinnedEventText(2)
        var third = pinnedEventText(3)

        slot2HasEvent = second !== qsTr("Not pinned")
        slot3HasEvent = third !== qsTr("Not pinned")

        slot2Text = slot2HasEvent
                ? qsTr("Pinned: %1").arg(second)
                : qsTr("Not pinned")

        slot3Text = slot3HasEvent
                ? qsTr("Pinned: %1").arg(third)
                : qsTr("Not pinned")
    }

    function migrateOldHomeEventSetting() {
        var newMode = safeString(Database.getSetting("homeEventSlot1Mode", ""))
        if (newMode.length > 0) return

        var oldMode = safeString(Database.getSetting("homeEventMode", "next"))
        var oldEventId = parseInt(Database.getSetting("selectedHomeEventId", "-1"), 10)

        if (oldMode === "selected" && !isNaN(oldEventId) && oldEventId >= 0) {
            Database.setSetting("homeEventSlot1Mode", "selected")
            Database.setSetting("homeEventSlot1EventId", String(oldEventId))
        } else {
            Database.setSetting("homeEventSlot1Mode", "next")
            Database.setSetting("homeEventSlot1EventId", "-1")
        }
    }

    function useNextUpcomingEvent() {
        // New three-slot settings.
        Database.setSetting("homeEventSlot1Mode", "next")
        Database.setSetting("homeEventSlot1EventId", "-1")

        // Legacy settings still used by older Database.getHomeEvent implementations.
        Database.setSetting("homeEventMode", "next")
        Database.setSetting("selectedHomeEventId", "-1")

        Database.setSetting("showNextEvent", "true")
        showNextEventSwitch.checked = true
        slot1IsSelected = false

        updateHomeEventSlotInformation()
        showStatus(qsTr("Slot 1 now shows the actual next upcoming event"))
    }

    function removePinnedEvent(slotNumber) {
        if (slotNumber < 1 || slotNumber > 3) return

        Database.setSetting("homeEventSlot" + slotNumber + "EventId", "-1")
        if (slotNumber === 1) {
            Database.setSetting("homeEventSlot1Mode", "next")
            Database.setSetting("homeEventMode", "next")
            Database.setSetting("selectedHomeEventId", "-1")
        }
        updateHomeEventSlotInformation()

        showStatus(slotNumber === 1
                   ? qsTr("Slot 1 now shows the next upcoming event")
                   : qsTr("Pinned event removed from slot %1").arg(slotNumber))
    }

    function loadSettings() {
        loadingSettings = true

        migrateOldHomeEventSetting()

        showNextEventSwitch.checked = stringToBoolean(
                    Database.getSetting("showNextEvent", "true"), true)
        showEventCountSwitch.checked = stringToBoolean(
                    Database.getSetting("showEventCount", "true"), true)
        showPastEventsSwitch.checked = stringToBoolean(
                    Database.getSetting("showPastEvents", "true"), true)
        includeTodaySwitch.checked = stringToBoolean(
                    Database.getSetting("includeToday", "false"), false)
        showSecondsSwitch.checked = stringToBoolean(
                    Database.getSetting("showSeconds", "true"), true)

        var timeMode = safeString(Database.getSetting("timeDisplayMode", "both"))
        timeDisplayCombo.currentIndex = timeMode === "days" ? 0
                                      : timeMode === "detailed" ? 1 : 2

        updateHomeEventSlotInformation()
        loadingSettings = false
    }

    function updateBackupInformation() {
        var backups = Database.getBackups()
        backupCount = backups && backups.length !== undefined ? backups.length : 0

        var backupDate = Database.getLatestBackupDate()
        if (!backupDate || safeString(backupDate).length === 0) {
            latestBackupText = qsTr("No backup")
            return
        }

        var parsedDate = new Date(backupDate)
        latestBackupText = isNaN(parsedDate.getTime())
                ? safeString(backupDate)
                : Qt.formatDateTime(parsedDate, "d MMMM yyyy HH:mm")
    }

    function restoreLatestBackupSafely() {
        var backup = Database.getLatestBackup()
        if (!backup) {
            showStatus(qsTr("No backup available"))
            return
        }

        var backupData = safeString(backup.backupData)
        Database.createInternalBackup()

        if (Database.restoreBackupJson(backupData)) {
            loadSettings()
            updateBackupInformation()
            showStatus(qsTr("Backup restored successfully"))
        } else {
            showStatus(qsTr("Could not restore backup"))
        }
    }

    Component.onCompleted: {
        try {
            Database.initialize()
            databaseInitialized = true
            loadSettings()
            updateBackupInformation()
        } catch (error) {
            databaseInitialized = false
            loadingSettings = false
            showStatus(qsTr("Unable to open database"))
            console.log("Settingspage: Initialization failed: " + error)
        }
    }

    onStatusChanged: {
        if (status === PageStatus.Active && databaseInitialized) {
            loadSettings()
            updateBackupInformation()
        }
    }

    Timer {
        id: statusTimer
        interval: 4000
        repeat: false
        onTriggered: page.statusMessage = ""
    }

    SilicaFlickable {
        id: settingsFlickable
        anchors.fill: parent
        contentHeight: settingsColumn.height + Theme.paddingLarge

        PullDownMenu {
            MenuItem {
                text: qsTr("About application")
                onClicked: page.openAboutPage()
            }
            MenuItem {
                text: qsTr("Go to home page")
                onClicked: page.goHome()
            }
        }

        VerticalScrollDecorator { }

        Column {
            id: settingsColumn
            width: page.width
            spacing: Theme.paddingMedium

            PageHeader {
                title: qsTr("Settings")
                description: qsTr("MyDays Counter")
            }

            Label {
                visible: page.statusMessage.length > 0
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                text: page.statusMessage
                color: Theme.highlightColor
                font.pixelSize: Theme.fontSizeSmall
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }

            SectionHeader { text: qsTr("Home page and cover") }

            TextSwitch {
                id: showNextEventSwitch
                width: parent.width
                text: qsTr("Show event cards")
                description: qsTr("Show slot 1 and other pinned events on the home page. The cover uses slot 1.")
                onCheckedChanged: {
                    if (!page.loadingSettings) {
                        Database.setSetting("showNextEvent", checked ? "true" : "false")
                    }
                }
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                text: qsTr("Slot 1 can show the next upcoming event or a selected event. Slots 2 and 3 contain selected pinned events.")
                color: Theme.secondaryColor
                font.pixelSize: Theme.fontSizeSmall
                wrapMode: Text.WordWrap
            }

            DetailItem {
                label: qsTr("Slot 1 status")
                value: page.slot1Text
            }

            BackgroundItem {
                id: useNextEventItem
                width: parent.width
                height: Theme.itemSizeLarge
                onClicked: page.useNextUpcomingEvent()

                Row {
                    anchors {
                        left: parent.left
                        right: parent.right
                        verticalCenter: parent.verticalCenter
                        leftMargin: Theme.horizontalPageMargin
                        rightMargin: Theme.horizontalPageMargin
                    }
                    spacing: Theme.paddingMedium

                    Label {
                        width: parent.width - useNextArrow.width - parent.spacing
                        text: qsTr("Use actual next upcoming event in slot 1")
                        color: useNextEventItem.highlighted
                               ? Theme.highlightColor : Theme.primaryColor
                        font.pixelSize: Theme.fontSizeMedium
                        wrapMode: Text.WordWrap
                    }

                    Icon {
                        id: useNextArrow
                        anchors.verticalCenter: parent.verticalCenter
                        source: "image://theme/icon-m-right"
                        color: Theme.secondaryColor
                    }
                }
            }

            BackgroundItem {
                id: removeSlot1Item
                visible: page.slot1IsSelected
                width: parent.width
                height: Theme.itemSizeLarge
                onClicked: page.removePinnedEvent(1)

                Label {
                    anchors {
                        left: parent.left
                        verticalCenter: parent.verticalCenter
                        leftMargin: Theme.horizontalPageMargin
                    }
                    text: qsTr("Remove selected event from slot 1")
                    color: removeSlot1Item.highlighted
                           ? Theme.highlightColor : Theme.errorColor
                }
            }

            DetailItem {
                label: qsTr("Slot 2 status")
                value: page.slot2Text
            }

            BackgroundItem {
                id: removeSlot2Item
                visible: page.slot2HasEvent
                width: parent.width
                height: Theme.itemSizeLarge
                onClicked: page.removePinnedEvent(2)

                Label {
                    anchors {
                        left: parent.left
                        verticalCenter: parent.verticalCenter
                        leftMargin: Theme.horizontalPageMargin
                    }
                    text: qsTr("Remove event from slot 2")
                    color: removeSlot2Item.highlighted
                           ? Theme.highlightColor : Theme.errorColor
                }
            }

            DetailItem {
                label: qsTr("Slot 3 status")
                value: page.slot3Text
            }

            BackgroundItem {
                id: removeSlot3Item
                visible: page.slot3HasEvent
                width: parent.width
                height: Theme.itemSizeLarge
                onClicked: page.removePinnedEvent(3)

                Label {
                    anchors {
                        left: parent.left
                        verticalCenter: parent.verticalCenter
                        leftMargin: Theme.horizontalPageMargin
                    }
                    text: qsTr("Remove event from slot 3")
                    color: removeSlot3Item.highlighted
                           ? Theme.highlightColor : Theme.errorColor
                }
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                text: qsTr("To pin an event, open a folder and press and hold the event. Then choose slot 1, 2 or 3.")
                color: Theme.secondaryColor
                font.pixelSize: Theme.fontSizeSmall
                wrapMode: Text.WordWrap
            }

            TextSwitch {
                id: showEventCountSwitch
                width: parent.width
                text: qsTr("Show event count")
                description: qsTr("Show how many events each folder contains.")
                onCheckedChanged: {
                    if (!page.loadingSettings) {
                        Database.setSetting("showEventCount", checked ? "true" : "false")
                    }
                }
            }

            TextSwitch {
                id: showPastEventsSwitch
                width: parent.width
                text: qsTr("Show past events")
                description: qsTr("Include one-time events that have already occurred.")
                onCheckedChanged: {
                    if (!page.loadingSettings) {
                        Database.setSetting("showPastEvents", checked ? "true" : "false")
                    }
                }
            }

            SectionHeader { text: qsTr("Date and time") }

            ComboBox {
                id: timeDisplayCombo
                width: parent.width
                label: qsTr("Time display")

                menu: ContextMenu {
                    MenuItem { text: qsTr("Days only") }
                    MenuItem { text: qsTr("Years, months and days") }
                    MenuItem { text: qsTr("Both") }
                }

                onCurrentIndexChanged: {
                    if (!page.loadingSettings) {
                        var mode = currentIndex === 0 ? "days"
                                 : currentIndex === 1 ? "detailed" : "both"
                        Database.setSetting("timeDisplayMode", mode)
                    }
                }
            }

            TextSwitch {
                id: showSecondsSwitch
                width: parent.width
                text: qsTr("Show seconds")
                description: qsTr("Update detailed countdowns every second. When disabled, countdowns use minute accuracy.")
                onCheckedChanged: {
                    if (!page.loadingSettings) {
                        Database.setSetting("showSeconds", checked ? "true" : "false")
                        page.showStatus(checked
                                        ? qsTr("Seconds enabled")
                                        : qsTr("Seconds disabled"))
                    }
                }
            }

            TextSwitch {
                id: includeTodaySwitch
                width: parent.width
                text: qsTr("Include today")
                description: qsTr("Include the current day in elapsed and remaining day calculations.")
                onCheckedChanged: {
                    if (!page.loadingSettings) {
                        Database.setSetting("includeToday", checked ? "true" : "false")
                    }
                }
            }

            SectionHeader { text: qsTr("Example content") }

            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("Restore example content")
                onClicked: {
                    if (Database.restoreExamples()) {
                        page.showStatus(qsTr("Example content restored"))
                    } else {
                        page.showStatus(qsTr("Could not restore example content"))
                    }
                }
            }

            SectionHeader { text: qsTr("Backup") }

            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("Create local backup")
                onClicked: {
                    var backupId = Database.createInternalBackup()
                    if (backupId >= 0) {
                        page.updateBackupInformation()
                        page.showStatus(qsTr("Backup created successfully"))
                    } else {
                        page.showStatus(qsTr("Could not create backup"))
                    }
                }
            }

            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                enabled: page.backupCount > 0
                text: qsTr("Restore latest backup")
                onClicked: restoreBackupRemorse.execute(
                               qsTr("Restoring latest backup"),
                               function() { page.restoreLatestBackupSafely() })
            }

            DetailItem {
                label: qsTr("Latest backup")
                value: page.latestBackupText
            }

            DetailItem {
                label: qsTr("Stored backups")
                value: qsTr("%1 of 5").arg(page.backupCount)
            }

            BackgroundItem {
                id: deleteBackupsItem
                enabled: page.backupCount > 0
                opacity: enabled ? 1.0 : 0.45
                width: parent.width
                height: Theme.itemSizeLarge
                onClicked: deleteBackupsRemorse.execute(
                               qsTr("Deleting all local backups"),
                               function() {
                                   if (Database.deleteAllBackups()) {
                                       page.updateBackupInformation()
                                       page.showStatus(qsTr("All local backups deleted"))
                                   } else {
                                       page.showStatus(qsTr("Could not delete backups"))
                                   }
                               })

                Label {
                    anchors {
                        left: parent.left
                        verticalCenter: parent.verticalCenter
                        leftMargin: Theme.horizontalPageMargin
                    }
                    text: qsTr("Delete all local backups")
                    color: deleteBackupsItem.highlighted
                           ? Theme.highlightColor : Theme.errorColor
                }
            }

            SectionHeader { text: qsTr("Data management") }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                text: qsTr("These actions can permanently remove folders, events or settings.")
                color: Theme.errorColor
                font.pixelSize: Theme.fontSizeSmall
                wrapMode: Text.WordWrap
            }

            BackgroundItem {
                id: deleteEventsItem
                width: parent.width
                height: Theme.itemSizeLarge
                onClicked: deleteEventsRemorse.execute(
                               qsTr("Deleting all events"),
                               function() {
                                   Database.deleteAllEvents()
                                   page.updateHomeEventSlotInformation()
                                   page.showStatus(qsTr("All events deleted"))
                               })

                Label {
                    anchors {
                        left: parent.left
                        verticalCenter: parent.verticalCenter
                        leftMargin: Theme.horizontalPageMargin
                    }
                    text: qsTr("Delete all events")
                    color: deleteEventsItem.highlighted
                           ? Theme.highlightColor : Theme.errorColor
                }
            }

            BackgroundItem {
                id: deleteAllItem
                width: parent.width
                height: Theme.itemSizeLarge
                onClicked: deleteAllRemorse.execute(
                               qsTr("Deleting folders, events and settings"),
                               function() {
                                   Database.deleteAllData()
                                   page.loadSettings()
                                   page.showStatus(qsTr("Folders, events and settings deleted"))
                               })

                Label {
                    anchors {
                        left: parent.left
                        verticalCenter: parent.verticalCenter
                        leftMargin: Theme.horizontalPageMargin
                    }
                    text: qsTr("Delete folders, events and settings")
                    color: deleteAllItem.highlighted
                           ? Theme.highlightColor : Theme.errorColor
                }
            }

            BackgroundItem {
                id: resetApplicationItem
                width: parent.width
                height: Theme.itemSizeLarge
                onClicked: resetApplicationRemorse.execute(
                               qsTr("Resetting application"),
                               function() {
                                   Database.resetApplication()
                                   page.loadSettings()
                                   page.updateBackupInformation()
                                   page.showStatus(qsTr("Application reset and example content restored"))
                               })

                Label {
                    anchors {
                        left: parent.left
                        verticalCenter: parent.verticalCenter
                        leftMargin: Theme.horizontalPageMargin
                    }
                    text: qsTr("Reset and restore examples")
                    color: resetApplicationItem.highlighted
                           ? Theme.highlightColor : Theme.errorColor
                }
            }

            SectionHeader { text: qsTr("Application") }

            BackgroundItem {
                id: aboutItem
                width: parent.width
                height: Theme.itemSizeLarge
                onClicked: page.openAboutPage()

                Label {
                    anchors {
                        left: parent.left
                        verticalCenter: parent.verticalCenter
                        leftMargin: Theme.horizontalPageMargin
                    }
                    text: qsTr("About application")
                    color: aboutItem.highlighted
                           ? Theme.highlightColor : Theme.primaryColor
                }
            }

            Item {
                width: parent.width
                height: Theme.paddingLarge
            }
        }
    }

    RemorsePopup { id: restoreBackupRemorse }
    RemorsePopup { id: deleteBackupsRemorse }
    RemorsePopup { id: deleteEventsRemorse }
    RemorsePopup { id: deleteAllRemorse }
    RemorsePopup { id: resetApplicationRemorse }
}
