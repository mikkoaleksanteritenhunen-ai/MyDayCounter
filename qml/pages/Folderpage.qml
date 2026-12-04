import QtQuick 2.0
import Sailfish.Silica 1.0
import "../Database.js" as Database

Page {
    id: page

    property int folderId: -1
    property string folderName: ""
    property string folderIcon: ""
    property string statusMessage: ""
    property double currentTimestamp: new Date().getTime()
    property bool databaseInitialized: false
    property bool eventsLoaded: false

    allowedOrientations: Orientation.All

    ListModel {
        id: eventModel
    }

    Timer {
        id: countdownTimer

        interval: 1000
        repeat: true

        running: Qt.application.active
                 && page.status === PageStatus.Active
                 && eventModel.count > 0

        onTriggered: {
            page.currentTimestamp = new Date().getTime()
        }
    }

    Timer {
        id: statusTimer

        interval: 3000
        repeat: false

        onTriggered: {
            page.statusMessage = ""
        }
    }

    function showStatus(message) {
        page.statusMessage = String(message || "")

        if (page.statusMessage.length > 0) {
            statusTimer.restart()
        } else {
            statusTimer.stop()
        }
    }

    function safeString(value) {
        if (value === undefined || value === null) {
            return ""
        }

        return String(value)
    }

    function isValidDate(value) {
        return value !== null
                && value !== undefined
                && typeof value.getTime === "function"
                && !isNaN(value.getTime())
    }

    function cloneDate(value) {
        if (!isValidDate(value)) {
            return null
        }

        return new Date(value.getTime())
    }

    function pad2(value) {
        return value < 10 ? "0" + value : String(value)
    }

    function settingToBoolean(value, defaultValue) {
        if (value === undefined || value === null) {
            return defaultValue
        }

        var text = String(value).toLowerCase()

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

    function normalizedDisplayMode(value) {
        var mode = safeString(value)

        if (mode === "days"
                || mode === "detailed"
                || mode === "both") {
            return mode
        }

        return "both"
    }

    function normalizedCalculationMode(value) {
        var mode = safeString(value)

        if (mode === "since"
                || mode === "until"
                || mode === "both") {
            return mode
        }

        return "both"
    }

    function dateExists(year, month, day) {
        /*
         * Päivämäärä muodostetaan ensin vuodelle 2000.
         * setFullYear()-kutsu estää vuosien 0–99 tulkitsemisen
         * vuosiksi 1900–1999.
         */
        var value = new Date(
                    2000,
                    month,
                    day,
                    12,
                    0,
                    0,
                    0)

        value.setFullYear(year)

        return value.getFullYear() === year
                && value.getMonth() === month
                && value.getDate() === day
    }

    function createDate(year,
                        month,
                        day,
                        hours,
                        minutes,
                        seconds,
                        milliseconds) {
        /*
         * Turvallinen Date-olion muodostaminen myös vanhoille vuosille.
         */
        var value = new Date(
                    2000,
                    month,
                    1,
                    hours,
                    minutes,
                    seconds,
                    milliseconds)

        value.setFullYear(year)
        value.setDate(day)

        return value
    }

    function yearlyOccurrence(originalDate, year) {
        if (!isValidDate(originalDate)) {
            return null
        }

        var month = originalDate.getMonth()
        var day = originalDate.getDate()
        var hours = originalDate.getHours()
        var minutes = originalDate.getMinutes()
        var seconds = originalDate.getSeconds()

        if (dateExists(year, month, day)) {
            return createDate(
                        year,
                        month,
                        day,
                        hours,
                        minutes,
                        seconds,
                        0)
        }

        /*
         * Helmikuun 29. päivän vuosittainen tapahtuma
         * näytetään muina vuosina helmikuun 28. päivänä.
         */
        if (month === 1 && day === 29) {
            return createDate(
                        year,
                        1,
                        28,
                        hours,
                        minutes,
                        seconds,
                        0)
        }

        return null
    }

    function nextOccurrence(originalDate, repeatYearly, now) {
        if (!isValidDate(originalDate)
                || !isValidDate(now)) {
            return null
        }

        if (!repeatYearly) {
            return cloneDate(originalDate)
        }

        var result = yearlyOccurrence(
                    originalDate,
                    now.getFullYear())

        if (result !== null
                && result.getTime() < now.getTime()) {
            result = yearlyOccurrence(
                        originalDate,
                        now.getFullYear() + 1)
        }

        return result
    }

    function previousOccurrence(originalDate, repeatYearly, now) {
        if (!isValidDate(originalDate)
                || !isValidDate(now)) {
            return null
        }

        if (!repeatYearly) {
            return cloneDate(originalDate)
        }

        var result = yearlyOccurrence(
                    originalDate,
                    now.getFullYear())

        if (result !== null
                && result.getTime() > now.getTime()) {
            result = yearlyOccurrence(
                        originalDate,
                        now.getFullYear() - 1)
        }

        return result
    }

    function parseEventDateTime(eventData) {
        if (!eventData) {
            return null
        }

        /*
         * Päivämäärä luetaan itse, jotta myös esimerkiksi
         * 1900-01-01 toimii riippumatta Database.parseDate()
         * -funktion vuosirajoista.
         */
        var dateText = safeString(eventData.event_date)
        var dateMatch = /^(\d{4})-(\d{2})-(\d{2})$/.exec(dateText)

        if (dateMatch === null) {
            return null
        }

        var year = parseInt(dateMatch[1], 10)
        var month = parseInt(dateMatch[2], 10) - 1
        var day = parseInt(dateMatch[3], 10)

        if (year < 1
                || year > 9999
                || month < 0
                || month > 11
                || !dateExists(year, month, day)) {
            return null
        }

        var hours = 0
        var minutes = 0
        var seconds = 0

        var timeText = safeString(eventData.event_time)
        var timeMatch = /^(\d{1,2}):(\d{2})(?::(\d{2}))?$/.exec(
                    timeText)

        if (timeMatch !== null) {
            hours = parseInt(timeMatch[1], 10)
            minutes = parseInt(timeMatch[2], 10)
            seconds = timeMatch[3]
                    ? parseInt(timeMatch[3], 10)
                    : 0

            if (hours < 0
                    || hours > 23
                    || minutes < 0
                    || minutes > 59
                    || seconds < 0
                    || seconds > 59) {
                hours = 0
                minutes = 0
                seconds = 0
            }
        }

        var result = createDate(
                    year,
                    month,
                    day,
                    hours,
                    minutes,
                    seconds,
                    0)

        return isValidDate(result) ? result : null
    }

    function wholeDaysBetween(fromDate, toDate) {
        if (!isValidDate(fromDate)
                || !isValidDate(toDate)) {
            return 0
        }

        var fromUtc = Date.UTC(
                    fromDate.getFullYear(),
                    fromDate.getMonth(),
                    fromDate.getDate())

        var toUtc = Date.UTC(
                    toDate.getFullYear(),
                    toDate.getMonth(),
                    toDate.getDate())

        return Math.round(
                    (toUtc - fromUtc) / 86400000)
    }

    function remainingText(days) {
        var value = Math.abs(Number(days))

        if (isNaN(value)) {
            return ""
        }

        if (value === 0) {
            return qsTr("Today")
        }

        if (value === 1) {
            return qsTr("1 day remaining")
        }

        return qsTr("%1 days remaining").arg(value)
    }

    function elapsedText(days) {
        var value = Math.abs(Number(days))

        if (isNaN(value)) {
            return ""
        }

        if (value === 0) {
            return qsTr("Today")
        }

        if (value === 1) {
            return qsTr("1 day elapsed")
        }

        return qsTr("%1 days elapsed").arg(value)
    }

    /*
     * Palauttaa kuukauden päivien lukumäärän.
     * month on JavaScriptin kuukausi 0–11.
     */
    function daysInCalendarMonth(year, month) {
        /*
         * Päivä 0 tarkoittaa edellisen kuukauden viimeistä päivää.
         */
        var value = createDate(
                    year,
                    month + 1,
                    1,
                    12,
                    0,
                    0,
                    0)

        value.setDate(0)

        return value.getDate()
    }

    function dateWithClampedDay(year,
                                month,
                                day,
                                hours,
                                minutes,
                                seconds,
                                milliseconds) {
        /*
         * Kuukausi normalisoidaan ensin. Näin myös kuukaudet
         * -1 ja 12 käsitellään oikein.
         */
        var normalized = createDate(
                    year,
                    month,
                    1,
                    hours,
                    minutes,
                    seconds,
                    milliseconds)

        var maximumDay = daysInCalendarMonth(
                    normalized.getFullYear(),
                    normalized.getMonth())

        normalized.setDate(
                    Math.min(day, maximumDay))

        return normalized
    }

    function addCalendarYears(value, years) {
        return dateWithClampedDay(
                    value.getFullYear() + years,
                    value.getMonth(),
                    value.getDate(),
                    value.getHours(),
                    value.getMinutes(),
                    value.getSeconds(),
                    value.getMilliseconds())
    }

    function addCalendarMonths(value, months) {
        return dateWithClampedDay(
                    value.getFullYear(),
                    value.getMonth() + months,
                    value.getDate(),
                    value.getHours(),
                    value.getMinutes(),
                    value.getSeconds(),
                    value.getMilliseconds())
    }

    /*
     * Laskee aikavälin todellisina kalenterivuosina,
     * kalenterikuukausina, päivinä, tunteina,
     * minuutteina ja sekunteina.
     */
    function calendarDuration(fromTimestamp, toTimestamp) {
        var fromValue = Number(fromTimestamp)
        var toValue = Number(toTimestamp)

        if (isNaN(fromValue) || isNaN(toValue)) {
            return null
        }

        var start = new Date(
                    Math.min(fromValue, toValue))

        var end = new Date(
                    Math.max(fromValue, toValue))

        if (!isValidDate(start)
                || !isValidDate(end)) {
            return null
        }

        /*
         * Lasketaan ensin täydet kalenterivuodet.
         */
        var years = end.getFullYear()
                - start.getFullYear()

        var cursor = addCalendarYears(
                    start,
                    years)

        if (cursor.getTime() > end.getTime()) {
            years -= 1
            cursor = addCalendarYears(
                        start,
                        years)
        }

        /*
         * Lasketaan täydet kalenterikuukaudet vuosien jälkeen.
         */
        var months =
                (end.getFullYear()
                 - cursor.getFullYear()) * 12
                + end.getMonth()
                - cursor.getMonth()

        var monthCursor = addCalendarMonths(
                    cursor,
                    months)

        if (monthCursor.getTime() > end.getTime()) {
            months -= 1
            monthCursor = addCalendarMonths(
                        cursor,
                        months)
        }

        cursor = monthCursor

        /*
         * Lasketaan täydet kalenteripäivät. Silmukka suoritetaan
         * korkeintaan 31 kertaa, koska täydet kuukaudet on jo poistettu.
         */
        var days = 0
        var nextDay = new Date(cursor.getTime())

        nextDay.setDate(
                    nextDay.getDate() + 1)

        while (nextDay.getTime() <= end.getTime()
               && days < 32) {
            cursor = nextDay
            days += 1

            nextDay = new Date(cursor.getTime())
            nextDay.setDate(
                        nextDay.getDate() + 1)
        }

        /*
         * Jäljelle jäävät tunnit, minuutit ja sekunnit.
         */
        var remainingMilliseconds = Math.max(
                    0,
                    end.getTime() - cursor.getTime())

        var totalSeconds = Math.floor(
                    remainingMilliseconds / 1000)

        var hours = Math.floor(
                    totalSeconds / 3600)

        var minutes = Math.floor(
                    (totalSeconds % 3600) / 60)

        var seconds = totalSeconds % 60

        return {
            "years": years,
            "months": months,
            "days": days,
            "hours": hours,
            "minutes": minutes,
            "seconds": seconds
        }
    }

    function durationText(fromTimestamp, toTimestamp) {
        var duration = calendarDuration(
                    fromTimestamp,
                    toTimestamp)

        if (duration === null) {
            return ""
        }

        return qsTr(
                    "%1 y %2 mo %3 d %4 h %5 min %6 s")
                .arg(duration.years)
                .arg(duration.months)
                .arg(duration.days)
                .arg(pad2(duration.hours))
                .arg(pad2(duration.minutes))
                .arg(pad2(duration.seconds))
    }

    function relationText(nowTimestamp, eventTimestamp) {
        var nowValue = Number(nowTimestamp)
        var eventValue = Number(eventTimestamp)

        if (isNaN(nowValue)
                || isNaN(eventValue)) {
            return ""
        }

        var value = durationText(
                    nowValue,
                    eventValue)

        if (eventValue >= nowValue) {
            return qsTr("%1 remaining").arg(value)
        }

        return qsTr("%1 elapsed").arg(value)
    }

    function adjustedDayValue(value, includeToday) {
        var days = Number(value)

        if (isNaN(days)) {
            return 0
        }

        if (includeToday && days >= 0) {
            return days + 1
        }

        return days
    }

    function mainTextForEvent(originalTimestamp,
                              targetTimestamp,
                              repeatYearly,
                              calculationMode,
                              includeToday,
                              nowTimestamp) {
        var now = new Date(
                    Number(nowTimestamp))

        var originalDate = new Date(
                    Number(originalTimestamp))

        var targetDate = new Date(
                    Number(targetTimestamp))

        if (!isValidDate(now)
                || !isValidDate(originalDate)
                || !isValidDate(targetDate)) {
            return ""
        }

        var daysUntil = wholeDaysBetween(
                    now,
                    targetDate)

        var daysElapsed = wholeDaysBetween(
                    originalDate,
                    now)

        if (daysUntil >= 0) {
            daysUntil = adjustedDayValue(
                        daysUntil,
                        includeToday)
        }

        if (daysElapsed >= 0) {
            daysElapsed = adjustedDayValue(
                        daysElapsed,
                        includeToday)
        }

        if (calculationMode === "since") {
            return daysElapsed >= 0
                    ? elapsedText(daysElapsed)
                    : remainingText(-daysElapsed)
        }

        if (calculationMode === "until") {
            return daysUntil >= 0
                    ? remainingText(daysUntil)
                    : elapsedText(-daysUntil)
        }

        if (repeatYearly) {
            return remainingText(
                        Math.max(0, daysUntil))
        }

        return daysElapsed >= 0
                ? elapsedText(daysElapsed)
                : remainingText(-daysElapsed)
    }

    function detailedTextForEvent(originalTimestamp,
                                  targetTimestamp,
                                  previousTimestamp,
                                  repeatYearly,
                                  calculationMode,
                                  nowTimestamp) {
        var originalDate = new Date(
                    Number(originalTimestamp))

        var now = new Date(
                    Number(nowTimestamp))

        if (!isValidDate(originalDate)
                || !isValidDate(now)) {
            return ""
        }

        var originalIsPast =
                originalDate.getTime()
                <= now.getTime()

        if (calculationMode === "since") {
            return relationText(
                        nowTimestamp,
                        originalTimestamp)
        }

        if (calculationMode === "until") {
            return relationText(
                        nowTimestamp,
                        targetTimestamp)
        }

        if (repeatYearly) {
            var untilText = relationText(
                        nowTimestamp,
                        targetTimestamp)

            /*
             * Kulunut kokonaisaika lasketaan alkuperäisestä
             * päivämäärästä. Aiemmassa versiossa laskenta alkoi
             * edellisestä vuosipäivästä.
             */
            if (originalIsPast) {
                return untilText
                        + "\n"
                        + qsTr("%1 elapsed").arg(
                            durationText(
                                originalTimestamp,
                                nowTimestamp))
            }

            return untilText
        }

        if (originalIsPast) {
            return qsTr("%1 elapsed").arg(
                        durationText(
                            originalTimestamp,
                            nowTimestamp))
        }

        return qsTr("%1 remaining").arg(
                    durationText(
                        nowTimestamp,
                        originalTimestamp))
    }
    function shouldShowEvent(originalDate,
                             repeatYearly,
                             now,
                             showPastEvents) {
        if (repeatYearly || showPastEvents) {
            return true
        }

        if (!isValidDate(originalDate)
                || !isValidDate(now)) {
            return false
        }

        /*
         * Kellonaikaa ei huomioida tässä vertailussa.
         * Tämän päivän tapahtuma näkyy koko päivän.
         */
        var eventDay = createDate(
                    originalDate.getFullYear(),
                    originalDate.getMonth(),
                    originalDate.getDate(),
                    0,
                    0,
                    0,
                    0)

        var currentDay = createDate(
                    now.getFullYear(),
                    now.getMonth(),
                    now.getDate(),
                    0,
                    0,
                    0,
                    0)

        return eventDay.getTime() >= currentDay.getTime()
    }

    function loadFolderInformation() {
        if (!databaseInitialized || folderId < 0) {
            return
        }

        try {
            var folder = Database.getFolder(folderId)

            if (folder === null || folder === undefined) {
                console.log(
                            "Folderpage: Folder not found: "
                            + folderId)

                showStatus(qsTr("Could not load folder"))
                return
            }

            folderName = safeString(folder.name)
            folderIcon = safeString(folder.icon)
        } catch (error) {
            console.log(
                        "Folderpage: Could not load folder: "
                        + error)

            showStatus(qsTr("Could not load folder"))
        }
    }

    function showEventOnHomePage(selectedEventId) {
        var value = parseInt(selectedEventId, 10)

        if (isNaN(value) || value < 0) {
            showStatus(qsTr("Could not select event"))
            return false
        }

        try {
            Database.setSetting(
                        "selectedHomeEventId",
                        String(value))

            Database.setSetting(
                        "homeEventMode",
                        "selected")

            Database.setSetting(
                        "showNextEvent",
                        "true")

            showStatus(qsTr("Selected for home page"))
            return true
        } catch (error) {
            console.log(
                        "Folderpage: Could not select event: "
                        + error)

            showStatus(qsTr("Could not select event"))
            return false
        }
    }

    function isHomePageEvent(selectedEventId) {
        if (!databaseInitialized) {
            return false
        }

        try {
            var mode = safeString(
                        Database.getSetting(
                            "homeEventMode",
                            "next"))

            var savedId = parseInt(
                        Database.getSetting(
                            "selectedHomeEventId",
                            "-1"),
                        10)

            return mode === "selected"
                    && !isNaN(savedId)
                    && savedId === Number(selectedEventId)
        } catch (error) {
            console.log(
                        "Folderpage: Could not read home event: "
                        + error)

            return false
        }
    }

    function loadEvents() {
        eventModel.clear()
        eventsLoaded = false

        if (!databaseInitialized || folderId < 0) {
            eventsLoaded = true
            return
        }

        var events

        try {
            events = Database.getEvents(folderId)
        } catch (error) {
            console.log(
                        "Folderpage: Could not load events: "
                        + error)

            showStatus(qsTr("Could not load events"))
            eventsLoaded = true
            return
        }

        if (!events || events.length === undefined) {
            console.log("Folderpage: Invalid event data")
            showStatus(qsTr("Could not load events"))
            eventsLoaded = true
            return
        }

        var now = new Date()

        var displayMode = normalizedDisplayMode(
                    Database.getSetting(
                        "timeDisplayMode",
                        "both"))

        var showPastEvents = settingToBoolean(
                    Database.getSetting(
                        "showPastEvents",
                        "true"),
                    true)

        var includeToday = settingToBoolean(
                    Database.getSetting(
                        "includeToday",
                        "false"),
                    false)

        var calculatedEvents = []

        for (var i = 0; i < events.length; i += 1) {
            var eventData = events[i]

            var loadedEventId = parseInt(
                        eventData.id,
                        10)

            var originalDate = parseEventDateTime(
                        eventData)

            if (isNaN(loadedEventId)
                    || !isValidDate(originalDate)) {
                console.log(
                            "Folderpage: Skipping invalid event at index "
                            + i)
                continue
            }

            var repeatYearly =
                    Number(eventData.repeat_yearly) === 1

            var calculationMode =
                    normalizedCalculationMode(
                        eventData.calculation_mode)

            if (!shouldShowEvent(
                        originalDate,
                        repeatYearly,
                        now,
                        showPastEvents)) {
                continue
            }

            var nextDate = nextOccurrence(
                        originalDate,
                        repeatYearly,
                        now)

            var previousDate = previousOccurrence(
                        originalDate,
                        repeatYearly,
                        now)

            if (!isValidDate(nextDate)) {
                continue
            }

            calculatedEvents.push({
                "eventId": loadedEventId,

                "eventName":
                    safeString(eventData.name)
                    || qsTr("Unnamed event"),

                "eventDate":
                    safeString(eventData.event_date),

                "eventTime":
                    safeString(eventData.event_time),

                "originalTimestamp":
                    originalDate.getTime(),

                "targetTimestamp":
                    nextDate.getTime(),

                "previousTimestamp":
                    isValidDate(previousDate)
                    ? previousDate.getTime()
                    : 0,

                "sortTimestamp":
                    repeatYearly
                    ? nextDate.getTime()
                    : originalDate.getTime(),

                "repeatYearly":
                    repeatYearly,

                "calculationMode":
                    calculationMode,

                "displayMode":
                    displayMode,

                "includeToday":
                    includeToday,

                "selectedForHome":
                    isHomePageEvent(loadedEventId)
            })
        }

        calculatedEvents.sort(function(a, b) {
            if (a.sortTimestamp !== b.sortTimestamp) {
                return a.sortTimestamp - b.sortTimestamp
            }

            return a.eventId - b.eventId
        })

        for (var j = 0;
             j < calculatedEvents.length;
             j += 1) {
            eventModel.append(calculatedEvents[j])
        }

        currentTimestamp = new Date().getTime()
        eventsLoaded = true
    }

    function addEvent() {
        if (folderId < 0) {
            showStatus(qsTr("Could not add event"))
            return
        }

        pageStack.push(
                    Qt.resolvedUrl(
                        "Eventeditorpage.qml"),
                    {
                        "folderId": page.folderId,
                        "eventId": -1
                    })
    }

    function editEvent(selectedEventId) {
        var value = parseInt(selectedEventId, 10)

        if (isNaN(value) || value < 0) {
            showStatus(qsTr("Could not open event"))
            return
        }

        pageStack.push(
                    Qt.resolvedUrl(
                        "Eventeditorpage.qml"),
                    {
                        "eventId": value,
                        "folderId": page.folderId
                    })
    }

    function editFolder() {
        if (folderId < 0) {
            showStatus(qsTr("Could not edit folder"))
            return
        }

        pageStack.push(
                    Qt.resolvedUrl(
                        "Foldereditorpage.qml"),
                    {
                        "folderId": page.folderId
                    })
    }

    function deleteEventSafely(selectedEventId) {
        var value = parseInt(selectedEventId, 10)

        if (isNaN(value) || value < 0) {
            showStatus(qsTr("Could not delete event"))
            return
        }

        try {
            var selectedHomeEventId = parseInt(
                        Database.getSetting(
                            "selectedHomeEventId",
                            "-1"),
                        10)

            var wasSelectedForHome =
                    !isNaN(selectedHomeEventId)
                    && selectedHomeEventId === value

            var deleted = Database.deleteEvent(value)

            /*
             * Database.js ei välttämättä palauta arvoa.
             * Vain false ja null käsitellään virheenä.
             */
            if (deleted === false || deleted === null) {
                showStatus(qsTr("Could not delete event"))
                return
            }

            if (wasSelectedForHome) {
                Database.setSetting(
                            "homeEventMode",
                            "none")

                Database.setSetting(
                            "selectedHomeEventId",
                            "-1")

                Database.setSetting(
                            "showNextEvent",
                            "false")
            }

            showStatus(qsTr("Event deleted"))
            loadEvents()
        } catch (error) {
            console.log(
                        "Folderpage: Event deletion failed: "
                        + error)

            showStatus(qsTr("Could not delete event"))
        }
    }

    Component.onCompleted: {
        try {
            Database.initialize()
            databaseInitialized = true

            loadFolderInformation()
            loadEvents()
        } catch (error) {
            databaseInitialized = false
            eventsLoaded = true

            console.log(
                        "Folderpage: Database initialization failed: "
                        + error)

            showStatus(qsTr("Could not open database"))
        }
    }

    onStatusChanged: {
        if (status === PageStatus.Active
                && databaseInitialized) {
            loadFolderInformation()
            loadEvents()
        }
    }

    SilicaListView {
        id: eventList

        anchors.fill: parent
        model: eventModel

        PullDownMenu {
            MenuItem {
                text: qsTr("Edit folder")

                onClicked: {
                    page.editFolder()
                }
            }

            MenuItem {
                text: qsTr("Add event")

                onClicked: {
                    page.addEvent()
                }
            }
        }

        header: Column {
            width: page.width

            PageHeader {
                title: page.folderName.length > 0
                       ? page.folderName
                       : qsTr("Folder")

                description: page.folderIcon.length > 0
                             ? page.folderIcon
                             : "📁"
            }

            Label {
                visible: page.statusMessage.length > 0

                width: parent.width
                       - 2 * Theme.horizontalPageMargin

                anchors.horizontalCenter:
                    parent.horizontalCenter

                horizontalAlignment: Text.AlignHCenter
                text: page.statusMessage
                color: Theme.highlightColor
                font.pixelSize: Theme.fontSizeSmall
                wrapMode: Text.WordWrap
            }
        }

        delegate: ListItem {
            id: eventItem

            width: eventList.width

            contentHeight:
                eventColumn.height
                + 2 * Theme.paddingMedium

            property string calculatedMainText:
                page.mainTextForEvent(
                    originalTimestamp,
                    targetTimestamp,
                    repeatYearly,
                    calculationMode,
                    includeToday,
                    page.currentTimestamp)

            property string calculatedDetailedText:
                page.detailedTextForEvent(
                    originalTimestamp,
                    targetTimestamp,
                    previousTimestamp,
                    repeatYearly,
                    calculationMode,
                    page.currentTimestamp)

            menu: ContextMenu {
                MenuItem {
                    text: selectedForHome
                          ? qsTr("Selected for home page")
                          : qsTr("Show on home page")

                    enabled: !selectedForHome

                    onClicked: {
                        if (page.showEventOnHomePage(eventId)) {
                            page.loadEvents()
                        }
                    }
                }

                MenuItem {
                    text: qsTr("Edit event")

                    onClicked: {
                        page.editEvent(eventId)
                    }
                }

                MenuItem {
                    text: qsTr("Delete event")

                    onClicked: {
                        var selectedEventId = eventId
                        var selectedEventName = eventName

                        eventItem.remorseAction(
                                    qsTr("Deleting %1").arg(
                                        selectedEventName),
                                    function() {
                                        page.deleteEventSafely(
                                                    selectedEventId)
                                    })
                    }
                }
            }

            onClicked: {
                page.editEvent(eventId)
            }

            Column {
                id: eventColumn

                anchors {
                    left: parent.left
                    right: parent.right
                    verticalCenter: parent.verticalCenter
                    leftMargin: Theme.horizontalPageMargin
                    rightMargin: Theme.horizontalPageMargin
                }

                spacing: Theme.paddingSmall

                Row {
                    width: parent.width
                    spacing: Theme.paddingSmall

                    Label {
                        width: selectedHomeIcon.visible
                               ? parent.width
                                 - selectedHomeIcon.width
                                 - parent.spacing
                               : parent.width

                        text: eventName

                        color: eventItem.highlighted
                               ? Theme.highlightColor
                               : Theme.primaryColor

                        font.pixelSize: Theme.fontSizeLarge
                        truncationMode: TruncationMode.Fade
                    }

                    Label {
                        id: selectedHomeIcon

                        visible: selectedForHome
                        width: Theme.iconSizeSmall
                        text: "★"
                        color: Theme.highlightColor
                        font.pixelSize: Theme.fontSizeMedium
                        horizontalAlignment: Text.AlignHCenter
                    }
                }

                Label {
                    visible: displayMode !== "detailed"
                    width: parent.width
                    text: eventItem.calculatedMainText
                    color: Theme.highlightColor
                    font.pixelSize: Theme.fontSizeSmall
                    wrapMode: Text.WordWrap
                }

                Label {
                    visible: displayMode !== "days"
                             && eventItem.calculatedDetailedText.length > 0

                    width: parent.width
                    text: eventItem.calculatedDetailedText
                    color: Theme.secondaryHighlightColor
                    font.pixelSize: Theme.fontSizeSmall
                    wrapMode: Text.WordWrap
                }

                Label {
                    width: parent.width

                    text: {
                        /*
                         * Päivämäärän näyttämiseen käytetään samaa
                         * turvallista jäsentämistä kuin laskennassa.
                         */
                        var displayEvent = {
                            "event_date": eventDate,
                            "event_time": eventTime
                        }

                        var parsedDate =
                                page.parseEventDateTime(
                                    displayEvent)

                        if (!page.isValidDate(parsedDate)) {
                            return eventDate
                        }

                        var dateText = Qt.formatDate(
                                    parsedDate,
                                    "d MMMM yyyy")

                        if (eventTime.length > 0) {
                            return dateText + " " + eventTime
                        }

                        return dateText
                    }

                    color: Theme.secondaryColor
                    font.pixelSize: Theme.fontSizeTiny
                }

                Label {
                    width: parent.width

                    text: repeatYearly
                          ? qsTr("Repeats yearly")
                          : qsTr("One-time event")

                    color: Theme.secondaryColor
                    font.pixelSize: Theme.fontSizeTiny
                }
            }
        }

        ViewPlaceholder {
            enabled: page.eventsLoaded
                     && eventModel.count === 0

            text: qsTr("No events")
            hintText: qsTr(
                          "Pull down to add the first event.")
        }

        VerticalScrollDecorator {
        }
    }
}
