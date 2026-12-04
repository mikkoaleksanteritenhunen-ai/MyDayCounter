import QtQuick 2.0
import Sailfish.Silica 1.0
import "../Database.js" as Database

Page {
    id: page

    property int eventId: -1
    property int folderId: -1

    property string eventName: ""
    property string eventDate: ""
    property string eventTime: ""
    property string detailedText: ""

    property string folderName: ""
    property string folderIcon: ""

    property string eventImagePath: ""
    property bool eventImageAvailable: false
    property bool imageLoadingFailed: false

    property bool repeatYearly: false
    property string calculationMode: "both"

    property double originalTimestamp: 0
    property double targetTimestamp: 0
    property double currentTimestamp: new Date().getTime()

    property string countdownPrecision: "automatic"
    property bool eventLoaded: false

    allowedOrientations: Orientation.All

    Timer {
        id: countdownTimer

        interval: page.timerInterval()
        repeat: true

        running: Qt.application.active
                 && page.status === PageStatus.Active
                 && page.eventLoaded

        onTriggered: {
            page.currentTimestamp = new Date().getTime()
        }
    }

    function safeString(value) {
        return value === undefined || value === null
                ? ""
                : String(value)
    }

    function eventValue(data, camelName, databaseName) {
        if (!data)
            return ""

        var value = data[camelName]

        if (value === undefined
                || value === null
                || String(value).length === 0) {
            value = data[databaseName]
        }

        return value
    }

    function firstEventValue(data, names) {
        if (!data || !names)
            return ""

        for (var i = 0; i < names.length; i += 1) {
            var value = data[names[i]]

            if (value !== undefined
                    && value !== null
                    && String(value).length > 0) {
                return value
            }
        }

        return ""
    }

    function isValidDate(value) {
        return value !== null
                && value !== undefined
                && typeof value.getTime === "function"
                && !isNaN(value.getTime())
    }

    function pad2(value) {
        var numberValue = Number(value)

        if (isNaN(numberValue))
            return "00"

        return numberValue < 10
                ? "0" + numberValue
                : String(numberValue)
    }

    function normalizedCountdownPrecision(value) {
        var precision = safeString(value).toLowerCase()

        if (precision === "minutes")
            return "minutes"

        if (precision === "seconds")
            return "seconds"

        return "automatic"
    }

    function normalizedCalculationMode(value) {
        var mode = safeString(value)

        if (mode === "until"
                || mode === "since"
                || mode === "both") {
            return mode
        }

        return "both"
    }

    function hasEventTime() {
        return eventTime.length > 0
    }

    function timerInterval() {
        if (!hasEventTime())
            return 60000

        if (countdownPrecision === "seconds")
            return 1000

        if (countdownPrecision === "minutes")
            return 60000

        if (targetTimestamp > 0
                && Math.abs(
                    targetTimestamp
                    - currentTimestamp) < 3600000) {
            return 1000
        }

        return 60000
    }

    function totalOriginalSeconds() {
        if (originalTimestamp <= 0)
            return 0

        return Math.floor(
                    Math.abs(
                        currentTimestamp
                        - originalTimestamp) / 1000)
    }

    function totalOriginalDays() {
        if (originalTimestamp <= 0)
            return 0

        var originalDate = new Date(originalTimestamp)
        var currentDate = new Date(currentTimestamp)

        return Math.abs(
                    Database.daysBetween(
                        Database.startOfDay(originalDate),
                        Database.startOfDay(currentDate)))
    }

    function totalTargetSeconds() {
        if (targetTimestamp <= 0)
            return 0

        return Math.floor(
                    Math.abs(
                        targetTimestamp
                        - currentTimestamp) / 1000)
    }

    function targetDays() {
        if (targetTimestamp <= 0)
            return 0

        var targetDate = new Date(targetTimestamp)
        var currentDate = new Date(currentTimestamp)

        return Math.abs(
                    Database.daysBetween(
                        Database.startOfDay(currentDate),
                        Database.startOfDay(targetDate)))
    }

    function targetHours() {
        return Math.floor(
                    (totalTargetSeconds() % 86400) / 3600)
    }

    function targetMinutes() {
        return Math.floor(
                    (totalTargetSeconds() % 3600) / 60)
    }

    function targetSeconds() {
        return totalTargetSeconds() % 60
    }

    function mainTimestamp() {
        if (repeatYearly
                && calculationMode !== "until"
                && originalTimestamp > 0) {
            return originalTimestamp
        }

        return targetTimestamp
    }

    function mainDayNumber() {
        if (mainTimestamp() <= 0)
            return "\u2014"

        if (repeatYearly
                && calculationMode !== "until"
                && originalTimestamp > 0) {
            return String(totalOriginalDays())
        }

        var firstDate = new Date(currentTimestamp)
        var secondDate = new Date(mainTimestamp())

        return String(
                    Math.abs(
                        Database.daysBetween(
                            Database.startOfDay(firstDate),
                            Database.startOfDay(secondDate))))
    }

    function mainDirectionText() {
        var timestamp = mainTimestamp()

        if (timestamp <= 0)
            return ""

        return timestamp >= currentTimestamp
                ? qsTr("DAYS REMAINING")
                : qsTr("DAYS ELAPSED")
    }

    function calendarDifferenceText() {
        if (originalTimestamp <= 0)
            return ""

        var originalDate = new Date(originalTimestamp)
        var currentDate = new Date(currentTimestamp)

        return Database.detailedDifferenceText(
                    Database.startOfDay(originalDate),
                    Database.startOfDay(currentDate))
    }

    function preciseTimeText() {
        if (!hasEventTime() || targetTimestamp <= 0)
            return ""

        var days = targetDays()
        var hours = targetHours()
        var minutes = targetMinutes()
        var seconds = targetSeconds()

        if (countdownPrecision === "seconds") {
            if (days >= 1) {
                return qsTr("%1 d %2 h %3 min %4 s")
                        .arg(days)
                        .arg(pad2(hours))
                        .arg(pad2(minutes))
                        .arg(pad2(seconds))
            }

            if (hours >= 1) {
                return qsTr("%1 h %2 min %3 s")
                        .arg(hours)
                        .arg(pad2(minutes))
                        .arg(pad2(seconds))
            }

            return qsTr("%1 min %2 s")
                    .arg(minutes)
                    .arg(pad2(seconds))
        }

        if (countdownPrecision === "minutes") {
            if (days >= 1) {
                return qsTr("%1 d %2 h %3 min")
                        .arg(days)
                        .arg(pad2(hours))
                        .arg(pad2(minutes))
            }

            if (hours >= 1) {
                return qsTr("%1 h %2 min")
                        .arg(hours)
                        .arg(pad2(minutes))
            }

            return qsTr("%1 min").arg(minutes)
        }

        if (days >= 30)
            return ""

        if (days >= 1) {
            return qsTr("%1 d %2 h")
                    .arg(days)
                    .arg(pad2(hours))
        }

        if (hours >= 1) {
            return qsTr("%1 h %2 min")
                    .arg(hours)
                    .arg(pad2(minutes))
        }

        return qsTr("%1 min %2 s")
                .arg(minutes)
                .arg(pad2(seconds))
    }

    function preciseTimeStatusText() {
        var value = preciseTimeText()

        if (value.length === 0)
            return ""

        return targetTimestamp >= currentTimestamp
                ? qsTr("%1 remaining").arg(value)
                : qsTr("%1 elapsed").arg(value)
    }

    function formatDateValue(dateValue, timeValue) {
        var rawDate = safeString(dateValue)
        var rawTime = safeString(timeValue)

        if (rawDate.length === 0)
            return ""

        var parsed = null

        try {
            parsed = Database.parseDate(rawDate)
        } catch (error) {
            return rawDate
        }

        if (!isValidDate(parsed))
            return rawDate

        var value = Qt.formatDate(
                    parsed,
                    "d MMMM yyyy")

        if (rawTime.length > 0)
            value += " " + rawTime

        return value
    }

    function formattedOriginalDate() {
        return formatDateValue(
                    eventDate,
                    eventTime)
    }

    function formattedNextOccurrence() {
        if (!repeatYearly || targetTimestamp <= 0)
            return ""

        var date = new Date(targetTimestamp)

        if (!isValidDate(date))
            return ""

        var value = Qt.formatDate(
                    date,
                    "d MMMM yyyy")

        if (eventTime.length > 0) {
            value += " "
                    + pad2(date.getHours())
                    + ":"
                    + pad2(date.getMinutes())
        }

        return value
    }

    function anniversaryNumber() {
        if (!repeatYearly
                || originalTimestamp <= 0
                || targetTimestamp <= 0) {
            return -1
        }

        var originalDate = new Date(originalTimestamp)
        var occurrenceDate = new Date(targetTimestamp)

        var years = occurrenceDate.getFullYear()
                - originalDate.getFullYear()

        return years >= 0 ? years : -1
    }

    function anniversaryText() {
        var number = anniversaryNumber()

        if (number < 0)
            return ""

        if (number === 1)
            return qsTr("1 year")

        return qsTr("%1 years").arg(number)
    }

    function folderDescription() {
        var values = []

        if (folderIcon.length > 0)
            values.push(folderIcon)

        if (folderName.length > 0)
            values.push(folderName)

        return values.join(" ")
    }

    function imageSource() {
        var path = safeString(eventImagePath)
                .replace(/^\s+|\s+$/g, "")

        if (path.length === 0)
            return ""

        if (path.indexOf("file://") === 0
                || path.indexOf("qrc:") === 0
                || path.indexOf("image://") === 0) {
            return path
        }

        if (path.charAt(0) === "/")
            return "file://" + path

        return path
    }

    function loadFolder() {
        folderName = ""
        folderIcon = ""

        if (folderId < 0)
            return

        var folder = null

        try {
            folder = Database.getFolder(folderId)
        } catch (error) {
            console.log(
                        "Event details: Could not load folder: "
                        + error)
        }

        if (folder) {
            folderName = safeString(
                        eventValue(
                            folder,
                            "folderName",
                            "name"))

            folderIcon = safeString(
                        eventValue(
                            folder,
                            "folderIcon",
                            "icon"))

            return
        }

        var folders = null

        try {
            folders = Database.getFolders()
        } catch (folderError) {
            console.log(
                        "Event details: Could not load folders: "
                        + folderError)
            return
        }

        if (!folders || folders.length === undefined)
            return

        for (var i = 0; i < folders.length; i += 1) {
            var itemFolderId = parseInt(
                        folders[i].folderId,
                        10)

            if (itemFolderId === folderId) {
                folderName = safeString(
                            folders[i].folderName)

                folderIcon = safeString(
                            folders[i].folderIcon)

                return
            }
        }
    }

    function calculateOriginalTimestamp() {
        var parsed = null

        try {
            parsed = Database.parseDateTime(
                        eventDate,
                        eventTime)
        } catch (error) {
            console.log(
                        "Event details: Original date parsing failed: "
                        + error)
        }

        return isValidDate(parsed)
                ? parsed.getTime()
                : 0
    }

    function calculateTargetTimestamp() {
        if (originalTimestamp <= 0)
            return 0

        if (!repeatYearly)
            return originalTimestamp

        var originalDate = new Date(originalTimestamp)
        var currentDate = new Date(currentTimestamp)

        var occurrence = Database.yearlyOccurrence(
                    originalDate,
                    currentDate.getFullYear())

        if (occurrence.getTime() < currentDate.getTime()) {
            occurrence = Database.yearlyOccurrence(
                        originalDate,
                        currentDate.getFullYear() + 1)
        }

        return occurrence.getTime()
    }

    function loadEvent() {
        eventLoaded = false
        imageLoadingFailed = false
        eventImageAvailable = false

        if (eventId < 0)
            return

        var data = null

        try {
            data = Database.getEvent(eventId)
        } catch (error) {
            console.log(
                        "Event details: Could not load event: "
                        + error)
            return
        }

        if (!data)
            return

        eventName = safeString(
                    eventValue(
                        data,
                        "eventName",
                        "name"))

        if (eventName.length === 0)
            eventName = qsTr("Unnamed event")

        eventDate = safeString(
                    eventValue(
                        data,
                        "eventDate",
                        "event_date"))

        eventTime = safeString(
                    eventValue(
                        data,
                        "eventTime",
                        "event_time"))

        detailedText = safeString(
                    eventValue(
                        data,
                        "detailedText",
                        "notes"))

        eventImagePath = safeString(
                    firstEventValue(
                        data,
                        [
                            "imagePath",
                            "image_path",
                            "photoPath",
                            "photo_path"
                        ]))

        repeatYearly = Number(
                    eventValue(
                        data,
                        "repeatYearly",
                        "repeat_yearly")) === 1

        calculationMode =
                normalizedCalculationMode(
                    eventValue(
                        data,
                        "calculationMode",
                        "calculation_mode"))

        var loadedFolderId = parseInt(
                    eventValue(
                        data,
                        "folderId",
                        "folder_id"),
                    10)

        if (!isNaN(loadedFolderId))
            folderId = loadedFolderId

        countdownPrecision =
                normalizedCountdownPrecision(
                    Database.getSetting(
                        "countdownPrecision",
                        "automatic"))

        currentTimestamp = new Date().getTime()
        originalTimestamp = calculateOriginalTimestamp()
        targetTimestamp = calculateTargetTimestamp()

        loadFolder()

        eventImageAvailable =
                eventImagePath.length > 0

        eventLoaded = true
    }

    function editEvent() {
        if (eventId < 0 || folderId < 0)
            return

        pageStack.push(
                    Qt.resolvedUrl(
                        "Eventeditorpage.qml"),
                    {
                        eventId: eventId,
                        folderId: folderId
                    })
    }

    function editNotes() {
        editEvent()
    }

    function deleteCurrentEvent() {
        if (eventId < 0)
            return

        deleteRemorse.execute(
                    qsTr("Deleting %1").arg(eventName),
                    function() {
            if (Database.deleteEvent(eventId))
                pageStack.pop()
        })
    }

    Component.onCompleted: {
        try {
            Database.initialize()
            loadEvent()
        } catch (error) {
            console.log(
                        "Event details: Initialization failed: "
                        + error)
        }
    }

    onStatusChanged: {
        if (status === PageStatus.Active)
            loadEvent()
    }

    RemorsePopup {
        id: deleteRemorse
    }

    SilicaFlickable {
        id: flickable

        anchors.fill: parent

        contentHeight:
            contentColumn.height
            + Theme.paddingLarge

        PullDownMenu {
            MenuItem {
                text: qsTr("Delete event")
                enabled: page.eventLoaded
                onClicked: page.deleteCurrentEvent()
            }

            MenuItem {
                text: qsTr("Edit event")

                enabled:
                    page.eventLoaded
                    && page.folderId >= 0

                onClicked: page.editEvent()
            }
        }

        Column {
            id: contentColumn

            width: parent.width
            spacing: Theme.paddingLarge

            Item {
                id: heroArea

                width: parent.width
                height: page.eventImageAvailable
                        && !page.imageLoadingFailed
                        ? Math.round(page.width * 0.55)
                        : normalPageHeader.height

                clip: true

                Image {
                    id: heroImage

                    anchors.fill: parent

                    source: page.imageSource()

                    visible:
                        page.eventImageAvailable
                        && !page.imageLoadingFailed

                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: true

                    onStatusChanged: {
                        if (status === Image.Ready) {
                            page.eventImageAvailable = true
                            page.imageLoadingFailed = false
                        } else if (status === Image.Error) {
                            page.eventImageAvailable = false
                            page.imageLoadingFailed = true

                            console.log(
                                        "Event details: Could not load image: "
                                        + page.eventImagePath)
                        }
                    }
                }

                Rectangle {
                    anchors.fill: parent

                    visible:
                        heroImage.visible
                        && heroImage.status === Image.Ready

                    gradient: Gradient {
                        GradientStop {
                            position: 0.0
                            color: "#11000000"
                        }

                        GradientStop {
                            position: 0.45
                            color: "#22000000"
                        }

                        GradientStop {
                            position: 0.72
                            color: "#77000000"
                        }

                        GradientStop {
                            position: 1.0
                            color: "#DD000000"
                        }
                    }
                }

                PageHeader {
                    id: normalPageHeader

                    visible:
                        !page.eventImageAvailable
                        || page.imageLoadingFailed

                    width: parent.width

                    title:
                        page.eventName.length > 0
                        ? page.eventName
                        : qsTr("Event details")

                    description:
                        page.folderDescription()
                }

                Column {
                    visible:
                        heroImage.visible
                        && heroImage.status === Image.Ready

                    anchors {
                        left: parent.left
                        right: parent.right
                        bottom: parent.bottom

                        leftMargin:
                            Theme.horizontalPageMargin

                        rightMargin:
                            Theme.horizontalPageMargin

                        bottomMargin:
                            Theme.paddingLarge
                    }

                    spacing: Theme.paddingSmall

                    Label {
                        width: parent.width

                        text:
                            page.eventName.length > 0
                            ? page.eventName
                            : qsTr("Event details")

                        color: "white"

                        font.pixelSize:
                            Theme.fontSizeExtraLarge

                        horizontalAlignment:
                            Text.AlignRight

                        wrapMode: Text.WordWrap
                    }

                    Label {
                        visible:
                            page.folderDescription().length > 0

                        width: parent.width

                        text: page.folderDescription()

                        color: "#DDFFFFFF"

                        font.pixelSize:
                            Theme.fontSizeSmall

                        horizontalAlignment:
                            Text.AlignRight

                        truncationMode:
                            TruncationMode.Fade
                    }
                }
            }

            Column {
                width: parent.width
                spacing: Theme.paddingSmall

                Label {
                    width: parent.width

                    text: page.mainDayNumber()

                    color: Theme.highlightColor

                    font.pixelSize:
                        Theme.fontSizeHuge

                    horizontalAlignment:
                        Text.AlignHCenter
                }

                Label {
                    width: parent.width

                    text: page.mainDirectionText()

                    color:
                        Theme.secondaryHighlightColor

                    font.pixelSize:
                        Theme.fontSizeSmall

                    horizontalAlignment:
                        Text.AlignHCenter
                }

                Label {
                    visible:
                        !page.hasEventTime()
                        && page.calendarDifferenceText().length > 0

                    x: Theme.horizontalPageMargin

                    width:
                        parent.width
                        - 2 * Theme.horizontalPageMargin

                    text: page.calendarDifferenceText()

                    color: Theme.primaryColor

                    font.pixelSize:
                        Theme.fontSizeMedium

                    horizontalAlignment:
                        Text.AlignHCenter

                    wrapMode: Text.WordWrap
                }

                Label {
                    visible:
                        page.hasEventTime()
                        && page.preciseTimeStatusText().length > 0

                    x: Theme.horizontalPageMargin

                    width:
                        parent.width
                        - 2 * Theme.horizontalPageMargin

                    text: page.preciseTimeStatusText()

                    color: Theme.primaryColor

                    font.pixelSize:
                        Theme.fontSizeMedium

                    horizontalAlignment:
                        Text.AlignHCenter

                    wrapMode: Text.WordWrap
                }
            }

            SectionHeader {
                text: qsTr("Event information")
            }

            DetailItem {
                visible:
                    page.formattedOriginalDate().length > 0

                label:
                    page.repeatYearly
                    ? qsTr("Original date")
                    : qsTr("Date")

                value:
                    page.formattedOriginalDate()
            }

            DetailItem {
                visible:
                    page.repeatYearly
                    && page.formattedNextOccurrence().length > 0

                label: qsTr("Next occurrence")
                value: page.formattedNextOccurrence()
            }

            DetailItem {
                visible:
                    page.repeatYearly
                    && page.anniversaryText().length > 0

                label: qsTr("Anniversary")
                value: page.anniversaryText()
            }

            DetailItem {
                visible:
                    page.folderName.length > 0

                label: qsTr("Folder")
                value: page.folderDescription()
            }

            DetailItem {
                visible: page.repeatYearly
                label: qsTr("Repeats")
                value: qsTr("Yearly")
            }

            SectionHeader {
                text: qsTr("Notes")
            }

            BackgroundItem {
                id: notesItem

                width: parent.width

                height:
                    Math.max(
                        notesColumn.height
                        + 2 * Theme.paddingMedium,
                        Theme.itemSizeLarge)

                enabled:
                    page.eventLoaded
                    && page.folderId >= 0

                onClicked: page.editNotes()

                Column {
                    id: notesColumn

                    anchors {
                        left: parent.left
                        right: parent.right
                        verticalCenter:
                            parent.verticalCenter

                        leftMargin:
                            Theme.horizontalPageMargin

                        rightMargin:
                            Theme.horizontalPageMargin
                    }

                    spacing: Theme.paddingSmall

                    Label {
                        width: parent.width

                        text:
                            page.detailedText.length > 0
                            ? page.detailedText
                            : qsTr("No notes yet")

                        color:
                            notesItem.highlighted
                            ? Theme.highlightColor
                            : page.detailedText.length > 0
                              ? Theme.primaryColor
                              : Theme.secondaryColor

                        font.pixelSize:
                            Theme.fontSizeMedium

                        wrapMode: Text.WordWrap
                    }

                    Label {
                        width: parent.width

                        text:
                            page.detailedText.length > 0
                            ? qsTr("Tap to edit notes")
                            : qsTr("Tap to add a memory or note")

                        color: Theme.secondaryColor

                        font.pixelSize:
                            Theme.fontSizeSmall

                        wrapMode: Text.WordWrap
                    }
                }
            }

            BackgroundItem {
                visible:
                    page.eventImagePath.length === 0

                width: parent.width
                height: Theme.itemSizeLarge

                enabled:
                    page.eventLoaded
                    && page.folderId >= 0

                onClicked: page.editEvent()

                Row {
                    anchors {
                        left: parent.left
                        right: parent.right
                        verticalCenter:
                            parent.verticalCenter

                        leftMargin:
                            Theme.horizontalPageMargin

                        rightMargin:
                            Theme.horizontalPageMargin
                    }

                    spacing: Theme.paddingMedium

                    Icon {
                        anchors.verticalCenter:
                            parent.verticalCenter

                        source:
                            "image://theme/icon-m-image"

                        color:
                            Theme.secondaryHighlightColor
                    }

                    Column {
                        width:
                            parent.width
                            - Theme.iconSizeMedium
                            - Theme.paddingMedium

                        spacing: Theme.paddingSmall

                        Label {
                            width: parent.width

                            text: qsTr("Add a memory photo")

                            color: Theme.primaryColor

                            font.pixelSize:
                                Theme.fontSizeMedium
                        }

                        Label {
                            width: parent.width

                            text:
                                qsTr("Choose a photo in the event editor")

                            color: Theme.secondaryColor

                            font.pixelSize:
                                Theme.fontSizeSmall

                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }

            Item {
                width: 1
                height: Theme.paddingLarge
            }
        }

        VerticalScrollDecorator {
        }
    }
}
