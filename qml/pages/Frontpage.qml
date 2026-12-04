import QtQuick 2.0
import Sailfish.Silica 1.0
import "../Database.js" as Database

Page {
    id: page

    property int homeEventSlotCount: 3
    property double currentTimestamp: new Date().getTime()

    property bool showHomeEventCards: true
    property bool showEventCount: true

    // automatic = tarkkuus vaihtuu tapahtuman etäisyyden mukaan
    // minutes = päivät, tunnit ja minuutit
    // seconds = päivät, tunnit, minuutit ja sekunnit
    property string countdownPrecision: "automatic"

    property bool databaseInitialized: false
    property bool foldersLoaded: false
    property string pinStatusMessage: ""

    // Paikan 1 tiedot CoverPagea varten.
    property int nextEventId: -1
    property int nextEventFolderId: -1
    property string nextEventName: qsTr("No upcoming events")
    property string nextEventDate: ""
    property string nextEventTime: ""
    property string nextEventDetailedText: ""
    property double nextEventTimestamp: 0
    property bool hasNextEvent: false

    allowedOrientations: Orientation.All

    ListModel {
        id: folderModel
    }

    ListModel {
        id: homeEventModel
    }

    ListModel {
        id: availableEventModel
    }

    Timer {
        id: pinStatusTimer

        interval: 4000
        repeat: false

        onTriggered: page.pinStatusMessage = ""
    }

    Timer {
        id: countdownTimer

        interval: page.countdownTimerInterval()
        repeat: true

        running: Qt.application.active
                 && page.status === PageStatus.Active
                 && homeEventModel.count > 0

        onTriggered: {
            page.currentTimestamp = new Date().getTime()

            /*
             * Päivitetään automaattinen ensimmäinen paikka,
             * kun seuraava tapahtuma on saavutettu.
             */
            if (page.slotOneMode() === "next"
                    && page.nextEventTimestamp > 0
                    && page.currentTimestamp
                       >= page.nextEventTimestamp) {
                page.loadHomeEvents()
            }
        }
    }

    function safeString(value) {
        return value === undefined || value === null
                ? ""
                : String(value)
    }

    function settingToBoolean(value, defaultValue) {
        var text = safeString(value).toLowerCase()

        if (value === true
                || value === 1
                || text === "1"
                || text === "true") {
            return true
        }

        if (value === false
                || value === 0
                || text === "0"
                || text === "false") {
            return false
        }

        return defaultValue
    }

    function valueToBoolean(value, defaultValue) {
        var text = safeString(value).toLowerCase()

        if (value === true
                || value === 1
                || text === "1"
                || text === "true") {
            return true
        }

        if (value === false
                || value === 0
                || text === "0"
                || text === "false") {
            return false
        }

        return defaultValue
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

    function normalizedCalculationMode(value) {
        var mode = safeString(value)

        if (mode === "until"
                || mode === "since"
                || mode === "both") {
            return mode
        }

        return "both"
    }

    function normalizedCountdownPrecision(value) {
        var precision = safeString(value).toLowerCase()

        if (precision === "minutes")
            return "minutes"

        if (precision === "seconds")
            return "seconds"

        return "automatic"
    }

    function loadCountdownPrecision() {
        var savedPrecision = safeString(
                    Database.getSetting(
                        "countdownPrecision",
                        ""))

        if (savedPrecision.length > 0) {
            countdownPrecision =
                    normalizedCountdownPrecision(
                        savedPrecision)

            return
        }

        var oldShowSeconds = safeString(
                    Database.getSetting(
                        "showSeconds",
                        ""))

        if (oldShowSeconds.length > 0) {
            countdownPrecision =
                    settingToBoolean(
                        oldShowSeconds,
                        false)
                    ? "seconds"
                    : "minutes"
        } else {
            countdownPrecision = "automatic"
        }

        Database.setSetting(
                    "countdownPrecision",
                    countdownPrecision)
    }

    function countdownTimerInterval() {
        if (countdownPrecision === "seconds")
            return 1000

        if (countdownPrecision === "minutes")
            return 60000

        /*
         * Automatic-tilassa sekuntipäivitys tehdään vain,
         * kun jokin kotisivun tapahtuma on alle tunnin päässä.
         */
        for (var i = 0;
             i < homeEventModel.count;
             i += 1) {
            var timestamp = Number(
                        homeEventModel.get(i)
                        .targetTimestamp)

            if (!isNaN(timestamp)
                    && timestamp > 0
                    && Math.abs(
                        timestamp
                        - currentTimestamp) < 3600000) {
                return 1000
            }
        }

        return 60000
    }

    function durationText(fromTimestamp, toTimestamp) {
        var first = Number(fromTimestamp)
        var second = Number(toTimestamp)

        if (isNaN(first)
                || isNaN(second)
                || first <= 0
                || second <= 0) {
            return qsTr("Time unavailable")
        }

        var totalSeconds = Math.floor(
                    Math.abs(second - first) / 1000)

        var days = Math.floor(
                    totalSeconds / 86400)

        var hours = Math.floor(
                    (totalSeconds % 86400) / 3600)

        var minutes = Math.floor(
                    (totalSeconds % 3600) / 60)

        var seconds = totalSeconds % 60

        if (countdownPrecision === "seconds") {
            return qsTr("%1 d %2 h %3 min %4 s")
                    .arg(days)
                    .arg(pad2(hours))
                    .arg(pad2(minutes))
                    .arg(pad2(seconds))
        }

        if (countdownPrecision === "minutes") {
            return qsTr("%1 d %2 h %3 min")
                    .arg(days)
                    .arg(pad2(hours))
                    .arg(pad2(minutes))
        }

        // Automatic
        if (days >= 30) {
            return days === 1
                    ? qsTr("1 day")
                    : qsTr("%1 days").arg(days)
        }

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

    function countdownText(targetTimestamp) {
        var timestamp = Number(targetTimestamp)

        if (isNaN(timestamp) || timestamp <= 0)
            return qsTr("Time unavailable")

        var value = durationText(
                    currentTimestamp,
                    timestamp)

        return timestamp >= currentTimestamp
                ? qsTr("%1 remaining").arg(value)
                : qsTr("%1 elapsed").arg(value)
    }

    function elapsedCalendarText(originalTimestamp) {
        var timestamp = Number(originalTimestamp)

        if (isNaN(timestamp) || timestamp <= 0)
            return ""

        var originalDate = new Date(timestamp)
        var currentDate = new Date(currentTimestamp)

        if (!isValidDate(originalDate)
                || !isValidDate(currentDate)
                || originalDate.getTime()
                   > currentDate.getTime()) {
            return ""
        }

        var value = ""

        try {
            value = Database.detailedDifferenceText(
                        Database.startOfDay(originalDate),
                        Database.startOfDay(currentDate))
        } catch (error) {
            console.log(
                        "Frontpage: Calendar difference failed: "
                        + error)

            return ""
        }

        return value.length > 0
                ? qsTr("%1 elapsed").arg(value)
                : ""
    }

    function remainingToOccurrenceText(targetTimestamp) {
        var timestamp = Number(targetTimestamp)

        if (isNaN(timestamp) || timestamp <= 0)
            return ""

        return countdownText(timestamp)
    }

    function primaryCounterText(
            targetTimestamp,
            originalTimestamp,
            repeatYearly,
            calculationMode) {

        var mode =
                normalizedCalculationMode(
                    calculationMode)

        if (mode === "since") {
            var elapsed = elapsedCalendarText(
                        originalTimestamp)

            return elapsed.length > 0
                    ? elapsed
                    : countdownText(targetTimestamp)
        }

        if (mode === "until")
            return remainingToOccurrenceText(
                        targetTimestamp)

        if (repeatYearly)
            return remainingToOccurrenceText(
                        targetTimestamp)

        return countdownText(targetTimestamp)
    }

    function secondaryCounterText(
            targetTimestamp,
            originalTimestamp,
            repeatYearly,
            calculationMode) {

        if (!repeatYearly)
            return ""

        var mode =
                normalizedCalculationMode(
                    calculationMode)

        if (mode === "until")
            return ""

        if (mode === "since") {
            return remainingToOccurrenceText(
                        targetTimestamp)
        }

        return elapsedCalendarText(
                    originalTimestamp)
    }

    function nextOccurrenceDateText(
            targetTimestamp,
            eventTime) {

        var timestamp = Number(targetTimestamp)

        if (isNaN(timestamp) || timestamp <= 0)
            return ""

        var date = new Date(timestamp)

        if (!isValidDate(date))
            return ""

        var result = Qt.formatDate(
                    date,
                    "d MMMM yyyy")

        if (safeString(eventTime).length > 0) {
            result += " "
                    + pad2(date.getHours())
                    + ":"
                    + pad2(date.getMinutes())
        }

        return qsTr("Next: %1").arg(result)
    }

    function formattedDate(dateText, timeText) {
        var rawDate = safeString(dateText)
        var rawTime = safeString(timeText)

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

        var result = Qt.formatDate(
                    parsed,
                    "d MMMM yyyy")

        return rawTime.length > 0
                ? result + " " + rawTime
                : result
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

    function normalizeEvent(data, slotNumber, slotMode) {
        if (!data)
            return null

        var eventId = parseInt(
                    eventValue(
                        data,
                        "eventId",
                        "id"),
                    10)

        var folderId = parseInt(
                    eventValue(
                        data,
                        "folderId",
                        "folder_id"),
                    10)

        if (isNaN(eventId) || eventId < 0)
            return null

        if (isNaN(folderId))
            folderId = -1

        var name = safeString(
                    eventValue(
                        data,
                        "eventName",
                        "name"))

        var dateText = safeString(
                    eventValue(
                        data,
                        "eventDate",
                        "event_date"))

        var originalDateText = safeString(
                    eventValue(
                        data,
                        "originalDate",
                        "event_date"))

        if (originalDateText.length === 0)
            originalDateText = dateText

        var timeText = safeString(
                    eventValue(
                        data,
                        "eventTime",
                        "event_time"))

        var notes = safeString(
                    eventValue(
                        data,
                        "notes",
                        "notes"))

        var details = safeString(
                    eventValue(
                        data,
                        "detailedText",
                        "notes"))

        if (notes.length > 0)
            details = notes

        var repeatYearly = valueToBoolean(
                    eventValue(
                        data,
                        "repeatYearly",
                        "repeat_yearly"),
                    false)

        var calculationMode =
                normalizedCalculationMode(
                    eventValue(
                        data,
                        "calculationMode",
                        "calculation_mode"))

        var timestamp = Number(
                    eventValue(
                        data,
                        "targetTimestamp",
                        "target_timestamp"))

        if (name.length === 0)
            name = qsTr("Unnamed event")

        var originalDate = null

        try {
            originalDate = Database.parseDateTime(
                        originalDateText,
                        timeText)
        } catch (originalError) {
            console.log(
                        "Frontpage: Original date parsing failed: "
                        + originalError)
        }

        var originalTimestamp =
                isValidDate(originalDate)
                ? originalDate.getTime()
                : 0

        /*
         * Tavallisilla tietokantariveillä ei välttämättä ole
         * valmista targetTimestamp-arvoa. Toistuvalle tapahtumalle
         * lasketaan tällöin seuraava vuosittainen esiintymä.
         */
        if (isNaN(timestamp) || timestamp <= 0) {
            if (isValidDate(originalDate)) {
                if (repeatYearly) {
                    var now =
                            new Date(currentTimestamp)

                    var nextOccurrence =
                            Database.yearlyOccurrence(
                                originalDate,
                                now.getFullYear())

                    if (nextOccurrence.getTime()
                            < now.getTime()) {
                        nextOccurrence =
                                Database.yearlyOccurrence(
                                    originalDate,
                                    now.getFullYear() + 1)
                    }

                    timestamp =
                            nextOccurrence.getTime()

                    dateText =
                            Database.formatIsoDate(
                                nextOccurrence)
                } else {
                    timestamp =
                            originalDate.getTime()
                }
            } else {
                timestamp = 0
            }
        }

        return {
            slotNumber: slotNumber,
            slotMode: slotMode,

            eventId: eventId,
            folderId: folderId,

            eventName: name,
            eventDate: dateText,
            originalDate: originalDateText,
            eventTime: timeText,

            notes: notes,
            detailedText: details,

            repeatYearly: repeatYearly,
            calculationMode: calculationMode,

            originalTimestamp: originalTimestamp,
            targetTimestamp: timestamp
        }
    }

    function appendHomeEvent(data, slotNumber, slotMode) {
        var item = normalizeEvent(
                    data,
                    slotNumber,
                    slotMode)

        if (!item)
            return false

        homeEventModel.append(item)
        return true
    }

    function slotOneMode() {
        var mode = safeString(
                    Database.getSetting(
                        "homeEventSlot1Mode",
                        "next"))

        return mode === "selected"
                ? "selected"
                : "next"
    }

    function loadSelectedSlot(slotNumber) {
        var settingName =
                "homeEventSlot"
                + slotNumber
                + "EventId"

        var eventId = parseInt(
                    Database.getSetting(
                        settingName,
                        "-1"),
                    10)

        if (isNaN(eventId) || eventId < 0)
            return false

        var data = null

        try {
            data = Database.getEvent(eventId)
        } catch (error) {
            console.log(
                        "Frontpage: Could not load slot "
                        + slotNumber
                        + ": "
                        + error)
        }

        if (!data) {
            Database.setSetting(
                        settingName,
                        "-1")

            if (slotNumber === 1) {
                Database.setSetting(
                            "homeEventSlot1Mode",
                            "next")
            }

            return false
        }

        return appendHomeEvent(
                    data,
                    slotNumber,
                    "selected")
    }

    function updateCoverProperties() {
        hasNextEvent = homeEventModel.count > 0

        if (!hasNextEvent) {
            nextEventId = -1
            nextEventFolderId = -1
            nextEventName = qsTr("No upcoming events")
            nextEventDate = ""
            nextEventTime = ""
            nextEventDetailedText = ""
            nextEventTimestamp = 0
            return
        }

        var first = homeEventModel.get(0)

        nextEventId = first.eventId
        nextEventFolderId = first.folderId
        nextEventName = first.eventName
        nextEventDate = first.eventDate
        nextEventTime = first.eventTime
        nextEventDetailedText = first.detailedText
        nextEventTimestamp = first.targetTimestamp
    }

    function loadHomeEvents() {
        homeEventModel.clear()

        if (!databaseInitialized)
            return

        showHomeEventCards = settingToBoolean(
                    Database.getSetting(
                        "showNextEvent",
                        "true"),
                    true)

        if (!showHomeEventCards) {
            updateCoverProperties()
            return
        }

        if (slotOneMode() === "selected") {
            loadSelectedSlot(1)
        } else {
            var nextData = null

            try {
                nextData =
                        Database.getHomeEvent()
            } catch (error) {
                console.log(
                            "Frontpage: Could not load next event: "
                            + error)
            }

            appendHomeEvent(
                        nextData,
                        1,
                        "next")
        }

        for (var slot = 2;
             slot <= homeEventSlotCount;
             slot += 1) {
            loadSelectedSlot(slot)
        }

        currentTimestamp = new Date().getTime()
        updateCoverProperties()
    }

    function pinEventToSlot(eventId, slotNumber) {
        var selectedEventId = parseInt(eventId, 10)
        var selectedSlot = parseInt(slotNumber, 10)

        if (isNaN(selectedEventId)
                || selectedEventId < 0
                || isNaN(selectedSlot)
                || selectedSlot < 1
                || selectedSlot > homeEventSlotCount) {
            return false
        }

        for (var slot = 1;
             slot <= homeEventSlotCount;
             slot += 1) {
            if (slot !== selectedSlot
                    && eventInSlot(slot)
                       === selectedEventId) {
                Database.setSetting(
                            "homeEventSlot"
                            + slot
                            + "EventId",
                            "-1")

                if (slot === 1) {
                    Database.setSetting(
                                "homeEventSlot1Mode",
                                "next")
                }
            }
        }

        Database.setSetting(
                    "homeEventSlot"
                    + selectedSlot
                    + "EventId",
                    String(selectedEventId))

        if (selectedSlot === 1) {
            Database.setSetting(
                        "homeEventSlot1Mode",
                        "selected")
        }

        Database.setSetting(
                    "showNextEvent",
                    "true")

        pinStatusMessage =
                qsTr("Event pinned to slot %1")
                .arg(selectedSlot)

        pinStatusTimer.restart()
        loadHomeEvents()

        return true
    }

    function removeHomeEventSlot(slotNumber) {
        var slot = parseInt(slotNumber, 10)

        if (isNaN(slot)
                || slot < 1
                || slot > homeEventSlotCount) {
            return
        }

        Database.setSetting(
                    "homeEventSlot"
                    + slot
                    + "EventId",
                    "-1")

        if (slot === 1) {
            Database.setSetting(
                        "homeEventSlot1Mode",
                        "next")
        }

        loadHomeEvents()
    }

    function useNextEventInFirstSlot() {
        Database.setSetting(
                    "homeEventSlot1Mode",
                    "next")

        Database.setSetting(
                    "homeEventSlot1EventId",
                    "-1")

        loadHomeEvents()
    }

    function eventInSlot(slotNumber) {
        var slot = parseInt(slotNumber, 10)

        if (isNaN(slot)
                || slot < 1
                || slot > homeEventSlotCount) {
            return -1
        }

        var eventId = parseInt(
                    Database.getSetting(
                        "homeEventSlot"
                        + slot
                        + "EventId",
                        "-1"),
                    10)

        return isNaN(eventId)
                ? -1
                : eventId
    }

    function slotForEvent(selectedEventId) {
        var eventId = parseInt(
                    selectedEventId,
                    10)

        if (isNaN(eventId) || eventId < 0)
            return -1

        for (var slot = 1;
             slot <= homeEventSlotCount;
             slot += 1) {
            if (eventInSlot(slot) === eventId)
                return slot
        }

        return -1
    }

    function firstFreeSlot() {
        /*
         * Paikka 1 on varattu automaattiselle tapahtumalle.
         * Automaattinen ensimmäisen vapaan paikan valinta
         * käyttää paikkoja 2 ja 3.
         */
        for (var slot = 2;
             slot <= homeEventSlotCount;
             slot += 1) {
            if (eventInSlot(slot) < 0)
                return slot
        }

        return -1
    }

    function pinEventToFirstFreeSlot(selectedEventId) {
        var existingSlot =
                slotForEvent(selectedEventId)

        if (existingSlot >= 1) {
            pinStatusMessage =
                    qsTr("Event is already pinned to slot %1")
                    .arg(existingSlot)

            pinStatusTimer.restart()
            return true
        }

        var freeSlot = firstFreeSlot()

        if (freeSlot < 0) {
            pinStatusMessage = qsTr(
                        "No free slots. Choose slot 1, 2 or 3 to replace its event.")

            pinStatusTimer.restart()
            return false
        }

        return pinEventToSlot(
                    selectedEventId,
                    freeSlot)
    }

    function removeEventFromAllSlots(selectedEventId) {
        var eventId = parseInt(
                    selectedEventId,
                    10)

        if (isNaN(eventId) || eventId < 0)
            return false

        var removed = false

        for (var slot = 1;
             slot <= homeEventSlotCount;
             slot += 1) {
            if (eventInSlot(slot) === eventId) {
                Database.setSetting(
                            "homeEventSlot"
                            + slot
                            + "EventId",
                            "-1")

                if (slot === 1) {
                    Database.setSetting(
                                "homeEventSlot1Mode",
                                "next")
                }

                removed = true
            }
        }

        if (removed) {
            pinStatusMessage =
                    qsTr("Event removed from home page")

            pinStatusTimer.restart()
            loadHomeEvents()
        }

        return removed
    }

    function loadAvailableEvents() {
        availableEventModel.clear()

        for (var folderIndex = 0;
             folderIndex < folderModel.count;
             folderIndex += 1) {
            var folder =
                    folderModel.get(folderIndex)

            var events = null

            try {
                events = Database.getEvents(
                            folder.folderId)
            } catch (error) {
                console.log(
                            "Frontpage: Could not load folder events: "
                            + error)

                continue
            }

            if (!events || events.length === undefined)
                continue

            for (var eventIndex = 0;
                 eventIndex < events.length;
                 eventIndex += 1) {
                var data = events[eventIndex]

                var normalized = normalizeEvent(
                            data,
                            0,
                            "available")

                if (!normalized)
                    continue

                availableEventModel.append({
                    eventId: normalized.eventId,

                    folderId:
                        normalized.folderId >= 0
                        ? normalized.folderId
                        : folder.folderId,

                    eventName:
                        normalized.eventName,

                    eventDate:
                        normalized.eventDate,

                    originalDate:
                        normalized.originalDate,

                    eventTime:
                        normalized.eventTime,

                    notes:
                        normalized.notes,

                    detailedText:
                        normalized.detailedText,

                    repeatYearly:
                        normalized.repeatYearly,

                    calculationMode:
                        normalized.calculationMode,

                    originalTimestamp:
                        normalized.originalTimestamp,

                    targetTimestamp:
                        normalized.targetTimestamp,

                    folderName:
                        folder.folderName
                })
            }
        }
    }

    function loadFolders() {
        foldersLoaded = false
        folderModel.clear()

        var folders = Database.getFolders()

        if (folders
                && folders.length !== undefined) {
            for (var i = 0;
                 i < folders.length;
                 i += 1) {
                var data = folders[i]

                var loadedFolderId = parseInt(
                            data.folderId,
                            10)

                if (isNaN(loadedFolderId)
                        || loadedFolderId < 0) {
                    continue
                }

                var count = parseInt(
                            data.eventCount,
                            10)

                if (isNaN(count) || count < 0)
                    count = 0

                folderModel.append({
                    folderId:
                        loadedFolderId,

                    folderName:
                        safeString(data.folderName)
                        || qsTr("Unnamed folder"),

                    folderIcon:
                        safeString(data.folderIcon),

                    eventCount:
                        count
                })
            }
        }

        loadCountdownPrecision()

        showEventCount = settingToBoolean(
                    Database.getSetting(
                        "showEventCount",
                        "true"),
                    true)

        foldersLoaded = true

        loadAvailableEvents()
        loadHomeEvents()
    }

    function openFolderEditor(folderId) {
        pageStack.push(
                    Qt.resolvedUrl(
                        "Foldereditorpage.qml"),
                    {
                        folderId: folderId
                    })
    }

    function openFolder(
            folderId,
            folderName,
            folderIcon) {
        pageStack.push(
                    Qt.resolvedUrl(
                        "Folderpage.qml"),
                    {
                        folderId: folderId,
                        folderName: folderName,
                        folderIcon: folderIcon
                    })
    }

    function addEvent(folderId) {
        if (folderId < 0)
            return

        pageStack.push(
                    Qt.resolvedUrl(
                        "Eventeditorpage.qml"),
                    {
                        eventId: -1,
                        folderId: folderId
                    })
    }

    function createNewEvent() {
        if (folderModel.count === 0) {
            openFolderEditor(-1)
            return
        }

        addEvent(
                    parseInt(
                        folderModel.get(0).folderId,
                        10))
    }

    function openEventDetails(eventId, folderId) {
        var selectedEventId =
                parseInt(eventId, 10)

        var selectedFolderId =
                parseInt(folderId, 10)

        if (isNaN(selectedEventId)
                || selectedEventId < 0) {
            return
        }

        pageStack.push(
                    Qt.resolvedUrl(
                        "Eventdetailpage.qml"),
                    {
                        eventId: selectedEventId,

                        folderId:
                            isNaN(selectedFolderId)
                            ? -1
                            : selectedFolderId
                    })
    }

    function editEvent(eventId, folderId) {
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

    function openQuickCalculation() {
        pageStack.push(
                    Qt.resolvedUrl(
                        "Quickcalculationpage.qml"))
    }

    Component.onCompleted: {
        try {
            Database.initialize()
            databaseInitialized = true
            loadFolders()
        } catch (error) {
            foldersLoaded = true

            console.log(
                        "Frontpage: Initialization failed: "
                        + error)
        }
    }

    onStatusChanged: {
        if (status === PageStatus.Active
                && databaseInitialized) {
            loadFolders()
        }
    }

    SilicaListView {
        id: folderList

        anchors.fill: parent
        model: folderModel

        PullDownMenu {
            MenuItem {
                text: qsTr("About application")

                onClicked: {
                    pageStack.push(
                                Qt.resolvedUrl(
                                    "AboutPage.qml"))
                }
            }

            MenuItem {
                text: qsTr("Settings")

                onClicked: {
                    pageStack.push(
                                Qt.resolvedUrl(
                                    "Settingspage.qml"))
                }
            }

            MenuItem {
                text: qsTr("Quick calculation")

                onClicked:
                    page.openQuickCalculation()
            }

            MenuItem {
                text: qsTr("Create new event")
                enabled: page.foldersLoaded

                onClicked:
                    page.createNewEvent()
            }

            MenuItem {
                text: qsTr("Add folder")

                onClicked:
                    page.openFolderEditor(-1)
            }
        }

        header: Column {
            width: page.width
            spacing: Theme.paddingMedium

            PageHeader {
                title: qsTr("MyDays Counter")
                description: qsTr("Your important days")
            }

            Label {
                visible:
                    page.pinStatusMessage.length > 0

                x: Theme.horizontalPageMargin

                width:
                    parent.width
                    - 2 * Theme.horizontalPageMargin

                text: page.pinStatusMessage
                color: Theme.highlightColor

                font.pixelSize:
                    Theme.fontSizeSmall

                horizontalAlignment:
                    Text.AlignHCenter

                wrapMode: Text.WordWrap
            }

            Column {
                width: page.width
                visible: page.showHomeEventCards

                SectionHeader {
                    text: qsTr("Home page events")
                }

                Repeater {
                    model: homeEventModel

                    delegate: ListItem {
                        id: eventItem

                        width: page.width

                        contentHeight:
                            eventColumn.height
                            + 2 * Theme.paddingLarge

                        menu: ContextMenu {
                            MenuItem {
                                text: qsTr("View details")

                                onClicked: {
                                    page.openEventDetails(
                                                eventId,
                                                folderId)
                                }
                            }

                            MenuItem {
                                text: qsTr("Edit event")
                                enabled: folderId >= 0

                                onClicked: {
                                    page.editEvent(
                                                eventId,
                                                folderId)
                                }
                            }

                            MenuItem {
                                text: qsTr("Pin to slot 1")

                                visible:
                                    slotNumber !== 1
                                    || slotMode === "next"

                                onClicked: {
                                    page.pinEventToSlot(
                                                eventId,
                                                1)
                                }
                            }

                            MenuItem {
                                text: qsTr("Pin to slot 2")
                                visible: slotNumber !== 2

                                onClicked: {
                                    page.pinEventToSlot(
                                                eventId,
                                                2)
                                }
                            }

                            MenuItem {
                                text: qsTr("Pin to slot 3")
                                visible: slotNumber !== 3

                                onClicked: {
                                    page.pinEventToSlot(
                                                eventId,
                                                3)
                                }
                            }

                            MenuItem {
                                text: qsTr(
                                          "Use next event in slot 1")

                                visible:
                                    slotNumber === 1
                                    && slotMode === "selected"

                                onClicked:
                                    page.useNextEventInFirstSlot()
                            }

                            MenuItem {
                                text: qsTr(
                                          "Remove from home page")

                                visible:
                                    slotMode === "selected"

                                onClicked: {
                                    page.removeHomeEventSlot(
                                                slotNumber)
                                }
                            }
                        }

                        onClicked: {
                            page.openEventDetails(
                                        eventId,
                                        folderId)
                        }

                        Column {
                            id: eventColumn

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
                                    slotNumber === 1
                                    && slotMode === "next"
                                    ? qsTr("Next event")
                                    : qsTr("Pinned event %1")
                                      .arg(slotNumber)

                                color:
                                    Theme.secondaryHighlightColor

                                font.pixelSize:
                                    Theme.fontSizeTiny
                            }

                            Label {
                                width: parent.width
                                text: eventName

                                color:
                                    eventItem.highlighted
                                    ? Theme.highlightColor
                                    : Theme.primaryColor

                                font.pixelSize:
                                    Theme.fontSizeLarge

                                truncationMode:
                                    TruncationMode.Fade
                            }

                            Label {
                                width: parent.width

                                text:
                                    page.primaryCounterText(
                                        targetTimestamp,
                                        originalTimestamp,
                                        repeatYearly,
                                        calculationMode)

                                color: Theme.highlightColor

                                font.pixelSize:
                                    Theme.fontSizeExtraLarge

                                wrapMode: Text.WordWrap
                            }

                            Label {
                                visible:
                                    page.secondaryCounterText(
                                        targetTimestamp,
                                        originalTimestamp,
                                        repeatYearly,
                                        calculationMode).length > 0

                                width: parent.width

                                text:
                                    page.secondaryCounterText(
                                        targetTimestamp,
                                        originalTimestamp,
                                        repeatYearly,
                                        calculationMode)

                                color:
                                    Theme.secondaryHighlightColor

                                font.pixelSize:
                                    Theme.fontSizeMedium

                                wrapMode: Text.WordWrap
                            }

                            Label {
                                visible:
                                    repeatYearly
                                    && page.nextOccurrenceDateText(
                                        targetTimestamp,
                                        eventTime).length > 0

                                width: parent.width

                                text:
                                    page.nextOccurrenceDateText(
                                        targetTimestamp,
                                        eventTime)

                                color: Theme.secondaryColor

                                font.pixelSize:
                                    Theme.fontSizeSmall

                                wrapMode: Text.WordWrap
                            }

                            Label {
                                visible:
                                    detailedText.length > 0

                                width: parent.width
                                text: detailedText

                                color:
                                    Theme.secondaryHighlightColor

                                font.pixelSize:
                                    Theme.fontSizeSmall

                                wrapMode: Text.WordWrap
                            }

                            Label {
                                visible:
                                    !repeatYearly
                                    && eventDate.length > 0

                                width: parent.width

                                text:
                                    page.formattedDate(
                                        eventDate,
                                        eventTime)

                                color: Theme.secondaryColor

                                font.pixelSize:
                                    Theme.fontSizeSmall
                            }

                            Label {
                                width: parent.width

                                text: qsTr(
                                          "Tap for details. Press and hold for options.")

                                color: Theme.secondaryColor

                                font.pixelSize:
                                    Theme.fontSizeTiny

                                wrapMode: Text.WordWrap
                            }
                        }
                    }
                }

                Label {
                    visible:
                        homeEventModel.count === 0

                    x: Theme.horizontalPageMargin

                    width:
                        parent.width
                        - 2 * Theme.horizontalPageMargin

                    text:
                        folderModel.count === 0
                        ? qsTr(
                              "Create a folder and add your first event.")
                        : qsTr(
                              "Add an event or pin an event to the home page.")

                    color: Theme.secondaryColor

                    font.pixelSize:
                        Theme.fontSizeSmall

                    horizontalAlignment:
                        Text.AlignHCenter

                    wrapMode: Text.WordWrap
                }
            }

            SectionHeader {
                visible:
                    availableEventModel.count > 0

                text: qsTr("All events")
            }

            Repeater {
                model: availableEventModel

                delegate: ListItem {
                    id: availableItem

                    width: page.width

                    contentHeight:
                        availableColumn.height
                        + 2 * Theme.paddingMedium

                    menu: ContextMenu {
                        MenuItem {
                            text: qsTr("View details")

                            onClicked: {
                                page.openEventDetails(
                                            eventId,
                                            folderId)
                            }
                        }

                        MenuItem {
                            text: {
                                var currentSlot =
                                        page.slotForEvent(
                                            eventId)

                                return currentSlot >= 1
                                        ? qsTr(
                                              "Pinned to slot %1")
                                          .arg(currentSlot)
                                        : qsTr(
                                              "Pin to first free slot")
                            }

                            onClicked: {
                                page.pinEventToFirstFreeSlot(
                                            eventId)
                            }
                        }

                        MenuItem {
                            text: qsTr("Pin to slot 1")

                            onClicked: {
                                page.pinEventToSlot(
                                            eventId,
                                            1)
                            }
                        }

                        MenuItem {
                            text: qsTr("Pin to slot 2")

                            onClicked: {
                                page.pinEventToSlot(
                                            eventId,
                                            2)
                            }
                        }

                        MenuItem {
                            text: qsTr("Pin to slot 3")

                            onClicked: {
                                page.pinEventToSlot(
                                            eventId,
                                            3)
                            }
                        }

                        MenuItem {
                            visible:
                                page.slotForEvent(
                                    eventId) >= 1

                            text: qsTr(
                                      "Remove from home page")

                            onClicked: {
                                page.removeEventFromAllSlots(
                                            eventId)
                            }
                        }

                        MenuItem {
                            text: qsTr("Edit event")

                            onClicked: {
                                page.editEvent(
                                            eventId,
                                            folderId)
                            }
                        }
                    }

                    onClicked: {
                        page.openEventDetails(
                                    eventId,
                                    folderId)
                    }

                    Column {
                        id: availableColumn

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
                            text: eventName

                            color:
                                availableItem.highlighted
                                ? Theme.highlightColor
                                : Theme.primaryColor

                            font.pixelSize:
                                Theme.fontSizeMedium

                            truncationMode:
                                TruncationMode.Fade
                        }

                        Label {
                            width: parent.width

                            text:
                                qsTr("%1 | %2")
                                .arg(folderName)
                                .arg(
                                    page.formattedDate(
                                        originalDate,
                                        eventTime))

                            color: Theme.secondaryColor

                            font.pixelSize:
                                Theme.fontSizeSmall

                            truncationMode:
                                TruncationMode.Fade
                        }

                        Label {
                            visible: repeatYearly
                            width: parent.width

                            text:
                                page.secondaryCounterText(
                                    targetTimestamp,
                                    originalTimestamp,
                                    repeatYearly,
                                    calculationMode)

                            color:
                                Theme.secondaryHighlightColor

                            font.pixelSize:
                                Theme.fontSizeSmall

                            wrapMode: Text.WordWrap
                        }

                        Label {
                            width: parent.width

                            text: {
                                var currentSlot =
                                        page.slotForEvent(
                                            eventId)

                                return currentSlot >= 1
                                        ? qsTr(
                                              "Pinned to slot %1. Tap for details.")
                                          .arg(currentSlot)
                                        : qsTr(
                                              "Tap for details. Press and hold to pin.")
                            }

                            color:
                                page.slotForEvent(
                                    eventId) >= 1
                                ? Theme.highlightColor
                                : Theme.secondaryColor

                            font.pixelSize:
                                Theme.fontSizeTiny

                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }

            SectionHeader {
                text: qsTr("My folders")
            }
        }

        delegate: ListItem {
            id: folderItem

            width: folderList.width

            contentHeight:
                folderRow.height
                + 2 * Theme.paddingMedium

            menu: ContextMenu {
                MenuItem {
                    text: qsTr("Open")

                    onClicked: {
                        page.openFolder(
                                    folderId,
                                    folderName,
                                    folderIcon)
                    }
                }

                MenuItem {
                    text: qsTr("Add event")

                    onClicked:
                        page.addEvent(folderId)
                }

                MenuItem {
                    text: qsTr("Edit folder")

                    onClicked:
                        page.openFolderEditor(folderId)
                }

                MenuItem {
                    text: qsTr("Delete folder")

                    onClicked: {
                        var selectedId = folderId
                        var selectedName = folderName

                        folderItem.remorseAction(
                                    qsTr("Deleting %1")
                                    .arg(selectedName),
                                    function() {
                            Database.deleteFolder(selectedId)
                            page.loadFolders()
                        })
                    }
                }
            }

            onClicked: {
                page.openFolder(
                            folderId,
                            folderName,
                            folderIcon)
            }

            Row {
                id: folderRow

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

                spacing: Theme.paddingLarge

                Label {
                    width: Theme.itemSizeLarge

                    anchors.verticalCenter:
                        folderText.verticalCenter

                    text:
                        folderIcon.length > 0
                        ? folderIcon
                        : "\u25a1"

                    color:
                        folderItem.highlighted
                        ? Theme.highlightColor
                        : Theme.secondaryHighlightColor

                    horizontalAlignment:
                        Text.AlignHCenter

                    font.pixelSize:
                        Theme.fontSizeExtraLarge
                }

                Column {
                    id: folderText

                    width:
                        folderRow.width
                        - Theme.itemSizeLarge
                        - Theme.paddingLarge

                    spacing: Theme.paddingSmall

                    Label {
                        width: parent.width
                        text: folderName

                        color:
                            folderItem.highlighted
                            ? Theme.highlightColor
                            : Theme.primaryColor

                        font.pixelSize:
                            Theme.fontSizeLarge

                        truncationMode:
                            TruncationMode.Fade
                    }

                    Label {
                        visible:
                            page.showEventCount

                        width: parent.width

                        text:
                            eventCount === 1
                            ? qsTr("1 event")
                            : qsTr("%1 events")
                              .arg(eventCount)

                        color: Theme.secondaryColor

                        font.pixelSize:
                            Theme.fontSizeSmall
                    }
                }
            }
        }

        footer: Column {
            width: page.width
            spacing: Theme.paddingMedium

            Item {
                width: 1
                height: Theme.paddingMedium
            }

            Button {
                anchors.horizontalCenter:
                    parent.horizontalCenter

                text: qsTr("Add folder")

                onClicked:
                    page.openFolderEditor(-1)
            }

            Item {
                width: 1
                height: Theme.paddingLarge
            }
        }

        ViewPlaceholder {
            enabled:
                page.foldersLoaded
                && folderModel.count === 0

            text: qsTr("No folders")

            hintText:
                qsTr("Pull down to add your first folder.")
        }

        VerticalScrollDecorator {
        }
    }
}
