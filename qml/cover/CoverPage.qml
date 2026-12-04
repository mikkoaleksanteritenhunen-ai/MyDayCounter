import QtQuick 2.0
import Sailfish.Silica 1.0
import "../Database.js" as Database

CoverBackground {
    id: cover

    property int currentIndex: 0
    property int maximumEvents: 99
    property int eventId: -1
    property string eventName: qsTr("MyDays Counter")
    property string folderEmoji: "📁"
    property string timeText: qsTr("No events")
    property string detailedText: ""
    property string dateText: ""
    property string eventTime: ""
    property double eventTimestamp: 0
    property double originalTimestamp: 0
    property double currentTimestamp: new Date().getTime()
    property bool repeatYearly: false
    property bool databaseInitialized: false
    property bool showSeconds: true

    ListModel { id: eventModel }

    Timer {
        id: countdownTimer
        interval: cover.showSeconds ? 1000 : 60000
        repeat: true
        running: cover.status === Cover.Active
                 && cover.eventId >= 0
                 && cover.eventTimestamp !== 0
        onTriggered: cover.currentTimestamp = new Date().getTime()
    }

    function safeString(value) {
        return value === undefined || value === null ? "" : String(value)
    }

    function settingToBoolean(value, defaultValue) {
        var text = safeString(value).toLowerCase()
        if (value === true || value === 1 || text === "1" || text === "true")
            return true
        if (value === false || value === 0 || text === "0" || text === "false")
            return false
        return defaultValue
    }

    function isValidDate(value) {
        return value !== null && value !== undefined
                && typeof value.getTime === "function"
                && !isNaN(value.getTime())
    }

    function pad2(value) {
        var numberValue = Number(value)
        if (isNaN(numberValue))
            return "00"
        return numberValue < 10 ? "0" + numberValue : String(numberValue)
    }

    function eventValue(data, firstName, secondName) {
        if (!data)
            return ""
        var value = data[firstName]
        if (value === undefined || value === null || String(value).length === 0)
            value = data[secondName]
        return value
    }

    function clearDisplayedEvent() {
        eventId = -1
        eventName = qsTr("MyDays Counter")
        folderEmoji = "📁"
        timeText = qsTr("No events")
        detailedText = ""
        dateText = ""
        eventTime = ""
        eventTimestamp = 0
        originalTimestamp = 0
        repeatYearly = false
        currentTimestamp = new Date().getTime()
    }

    function createDate(year, month, day, hours, minutes, seconds, milliseconds) {
        var result = new Date(2000, month, day, hours, minutes, seconds, milliseconds)
        result.setFullYear(year)
        return result
    }

    function dateExists(year, month, day) {
        var result = createDate(year, month, day, 12, 0, 0, 0)
        return result.getFullYear() === year
                && result.getMonth() === month
                && result.getDate() === day
    }

    function parseEventDateTime(rawDate, rawTime) {
        var dateValue = safeString(rawDate).replace(/^\s+|\s+$/g, "")
        var timeValue = safeString(rawTime).replace(/^\s+|\s+$/g, "")
        var dateMatch = /^(\d{4})-(\d{2})-(\d{2})$/.exec(dateValue)
        if (dateMatch === null)
            return null

        var year = parseInt(dateMatch[1], 10)
        var month = parseInt(dateMatch[2], 10) - 1
        var day = parseInt(dateMatch[3], 10)
        if (year < 1 || year > 9999 || month < 0 || month > 11
                || !dateExists(year, month, day))
            return null

        var hours = 0
        var minutes = 0
        var seconds = 0
        var timeMatch = /^(\d{1,2}):(\d{2})(?::(\d{2}))?$/.exec(timeValue)
        if (timeMatch !== null) {
            hours = parseInt(timeMatch[1], 10)
            minutes = parseInt(timeMatch[2], 10)
            seconds = timeMatch[3] ? parseInt(timeMatch[3], 10) : 0
            if (hours < 0 || hours > 23 || minutes < 0 || minutes > 59
                    || seconds < 0 || seconds > 59) {
                hours = 0
                minutes = 0
                seconds = 0
            }
        }

        var result = createDate(year, month, day, hours, minutes, seconds, 0)
        return isValidDate(result) ? result : null
    }

    function yearlyOccurrence(originalDate, year) {
        if (!isValidDate(originalDate))
            return null
        var month = originalDate.getMonth()
        var day = originalDate.getDate()
        if (!dateExists(year, month, day)) {
            if (month === 1 && day === 29)
                day = 28
            else
                return null
        }
        return createDate(year, month, day, originalDate.getHours(),
                          originalDate.getMinutes(), originalDate.getSeconds(), 0)
    }

    function nextOccurrence(originalDate, isRepeating, now) {
        if (!isValidDate(originalDate) || !isValidDate(now))
            return null
        if (!isRepeating)
            return new Date(originalDate.getTime())
        var result = yearlyOccurrence(originalDate, now.getFullYear())
        if (result !== null && result.getTime() < now.getTime())
            result = yearlyOccurrence(originalDate, now.getFullYear() + 1)
        return result
    }

    function daysInCalendarMonth(year, month) {
        var result = createDate(year, month + 1, 1, 12, 0, 0, 0)
        result.setDate(0)
        return result.getDate()
    }

    function dateWithClampedDay(year, month, day, hours, minutes, seconds, milliseconds) {
        var normalized = createDate(year, month, 1, hours, minutes, seconds, milliseconds)
        var maximumDay = daysInCalendarMonth(normalized.getFullYear(), normalized.getMonth())
        normalized.setDate(Math.min(day, maximumDay))
        return normalized
    }

    function addCalendarYears(value, years) {
        return dateWithClampedDay(value.getFullYear() + years, value.getMonth(),
                                  value.getDate(), value.getHours(), value.getMinutes(),
                                  value.getSeconds(), value.getMilliseconds())
    }

    function addCalendarMonths(value, months) {
        return dateWithClampedDay(value.getFullYear(), value.getMonth() + months,
                                  value.getDate(), value.getHours(), value.getMinutes(),
                                  value.getSeconds(), value.getMilliseconds())
    }

    function calendarDuration(fromTimestamp, toTimestamp) {
        var first = Number(fromTimestamp)
        var second = Number(toTimestamp)

        // Negatiivinen aikaleima on kelvollinen ennen vuotta 1970.
        if (isNaN(first) || isNaN(second))
            return null

        var start = new Date(Math.min(first, second))
        var end = new Date(Math.max(first, second))
        if (!isValidDate(start) || !isValidDate(end))
            return null

        var years = end.getFullYear() - start.getFullYear()
        var cursor = addCalendarYears(start, years)
        if (cursor.getTime() > end.getTime()) {
            years -= 1
            cursor = addCalendarYears(start, years)
        }

        var months = (end.getFullYear() - cursor.getFullYear()) * 12
                + end.getMonth() - cursor.getMonth()
        var monthCursor = addCalendarMonths(cursor, months)
        if (monthCursor.getTime() > end.getTime()) {
            months -= 1
            monthCursor = addCalendarMonths(cursor, months)
        }
        cursor = monthCursor

        var days = 0
        var nextDay = new Date(cursor.getTime())
        nextDay.setDate(nextDay.getDate() + 1)
        while (nextDay.getTime() <= end.getTime() && days < 32) {
            cursor = nextDay
            days += 1
            nextDay = new Date(cursor.getTime())
            nextDay.setDate(nextDay.getDate() + 1)
        }

        var totalSeconds = Math.floor(Math.max(0, end.getTime() - cursor.getTime()) / 1000)
        return {
            years: years,
            months: months,
            days: days,
            hours: Math.floor(totalSeconds / 3600),
            minutes: Math.floor((totalSeconds % 3600) / 60),
            seconds: totalSeconds % 60
        }
    }

    function durationText(fromTimestamp, toTimestamp) {
        var duration = calendarDuration(fromTimestamp, toTimestamp)
        if (duration === null)
            return qsTr("Time unavailable")
        if (showSeconds) {
            return qsTr("%1 y %2 mo %3 d\n%4 h %5 min %6 s")
                    .arg(duration.years).arg(duration.months).arg(duration.days)
                    .arg(pad2(duration.hours)).arg(pad2(duration.minutes))
                    .arg(pad2(duration.seconds))
        }
        return qsTr("%1 y %2 mo %3 d\n%4 h %5 min")
                .arg(duration.years).arg(duration.months).arg(duration.days)
                .arg(pad2(duration.hours)).arg(pad2(duration.minutes))
    }

    function remainingSectionText() {
        if (eventId < 0)
            return timeText
        if (eventTimestamp === 0)
            return ""
        if (eventTimestamp < currentTimestamp && !repeatYearly)
            return ""
        return durationText(currentTimestamp, eventTimestamp)
    }

    function elapsedSectionText() {
        if (eventId < 0 || originalTimestamp === 0)
            return ""
        if (originalTimestamp > currentTimestamp)
            return ""
        return durationText(originalTimestamp, currentTimestamp)
    }

    function showRemainingSection() { return remainingSectionText().length > 0 }
    function showElapsedSection() { return elapsedSectionText().length > 0 }

    function formattedDate() {
        if (dateText.length === 0)
            return ""
        var parsedDate = parseEventDateTime(dateText, eventTime)
        if (!isValidDate(parsedDate))
            return dateText
        var formatted = Qt.formatDate(parsedDate, "d MMMM yyyy")
        return eventTime.length > 0 ? formatted + " " + eventTime : formatted
    }

    function appendEvent(data, sourceFolderIcon) {
        if (!data || eventModel.count >= maximumEvents)
            return
        var id = parseInt(eventValue(data, "eventId", "id"), 10)
        if (isNaN(id) || id < 0)
            return
        var loadedFolderId = parseInt(eventValue(data, "folderId", "folder_id"), 10)
        if (isNaN(loadedFolderId))
            loadedFolderId = -1
        var loadedFolderIcon = safeString(sourceFolderIcon)
        if (loadedFolderIcon.length === 0)
            loadedFolderIcon = "📁"

        eventModel.append({
            eventId: id,
            folderId: loadedFolderId,
            folderEmoji: loadedFolderIcon,
            eventName: safeString(eventValue(data, "eventName", "name")) || qsTr("Unnamed event"),
            eventDate: safeString(eventValue(data, "eventDate", "event_date")),
            eventTime: safeString(eventValue(data, "eventTime", "event_time")),
            detailedText: safeString(eventValue(data, "detailedText", "notes")),
            repeatYearly: Number(eventValue(data, "repeatYearly", "repeat_yearly")) === 1,
            daysRemaining: Number(data.daysRemaining)
        })
    }

    function loadEvents() {
        eventModel.clear()
        var folders = Database.getFolders()
        if (!folders || folders.length === undefined)
            return

        for (var folderIndex = 0;
             folderIndex < folders.length && eventModel.count < maximumEvents;
             folderIndex += 1) {
            var folderData = folders[folderIndex]
            var loadedFolderId = parseInt(eventValue(folderData, "folderId", "id"), 10)
            if (isNaN(loadedFolderId) || loadedFolderId < 0)
                continue
            var loadedFolderIcon = safeString(eventValue(folderData, "folderIcon", "icon"))
            if (loadedFolderIcon.length === 0)
                loadedFolderIcon = "📁"

            var events = null
            try {
                events = Database.getEvents(loadedFolderId)
            } catch (error) {
                console.warn("CoverPage: Could not load folder events: " + error)
                continue
            }
            if (!events || events.length === undefined)
                continue
            for (var eventIndex = 0;
                 eventIndex < events.length && eventModel.count < maximumEvents;
                 eventIndex += 1) {
                appendEvent(events[eventIndex], loadedFolderIcon)
            }
        }
    }

    function showCurrentEvent() {
        clearDisplayedEvent()
        if (eventModel.count === 0)
            return
        if (currentIndex < 0 || currentIndex >= eventModel.count)
            currentIndex = 0

        var data = eventModel.get(currentIndex)
        eventId = data.eventId
        eventName = data.eventName
        folderEmoji = safeString(data.folderEmoji)
        if (folderEmoji.length === 0)
            folderEmoji = "📁"
        dateText = data.eventDate
        eventTime = data.eventTime
        detailedText = data.detailedText
        repeatYearly = data.repeatYearly === true

        var parsed = parseEventDateTime(dateText, eventTime)
        if (isValidDate(parsed)) {
            var now = new Date()
            originalTimestamp = parsed.getTime()
            var targetDate = nextOccurrence(parsed, repeatYearly, now)
            eventTimestamp = isValidDate(targetDate) ? targetDate.getTime() : originalTimestamp
            currentTimestamp = now.getTime()
            timeText = ""
        } else {
            originalTimestamp = 0
            eventTimestamp = 0
            timeText = isNaN(data.daysRemaining) ? qsTr("Date unavailable")
                    : data.daysRemaining === 0 ? qsTr("Today")
                    : data.daysRemaining > 0
                      ? qsTr("%1 days remaining").arg(data.daysRemaining)
                      : qsTr("%1 days elapsed").arg(Math.abs(data.daysRemaining))
        }
    }

    function updateCover(resetToFirst) {
        if (!databaseInitialized) {
            try {
                Database.initialize()
                databaseInitialized = true
            } catch (error) {
                clearDisplayedEvent()
                timeText = qsTr("Unable to open database")
                return
            }
        }
        showSeconds = settingToBoolean(Database.getSetting("showSeconds", "true"), true)
        loadEvents()
        if (resetToFirst || currentIndex >= eventModel.count)
            currentIndex = 0
        showCurrentEvent()
    }

    function previousEvent() {
        if (eventModel.count === 0)
            return
        currentIndex = currentIndex <= 0 ? eventModel.count - 1 : currentIndex - 1
        showCurrentEvent()
    }

    function nextEvent() {
        if (eventModel.count === 0)
            return
        currentIndex = currentIndex >= eventModel.count - 1 ? 0 : currentIndex + 1
        showCurrentEvent()
    }

    Component.onCompleted: updateCover(true)

    onStatusChanged: {
        if (status === Cover.Active) {
            currentTimestamp = new Date().getTime()
            updateCover(false)
        }
    }

    Column {
        anchors {
            left: parent.left
            right: parent.right
            verticalCenter: parent.verticalCenter
            margins: Theme.paddingMedium
        }
        spacing: Theme.paddingSmall

        Label {
            visible: cover.folderEmoji.length > 0
            width: parent.width
            text: cover.folderEmoji
            color: Theme.primaryColor
            font.pixelSize: Theme.fontSizeExtraLarge
            horizontalAlignment: Text.AlignHCenter
        }

        Label {
            width: parent.width
            text: cover.eventName
            color: Theme.primaryColor
            font.pixelSize: Theme.fontSizeMedium
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            truncationMode: TruncationMode.Fade
        }

        Column {
            visible: cover.showRemainingSection()
            width: parent.width
            spacing: 0

            Label {
                width: parent.width
                text: qsTr("Remaining")
                color: Theme.secondaryHighlightColor
                font.pixelSize: Theme.fontSizeTiny
                font.bold: true
                horizontalAlignment: Text.AlignHCenter
            }
            Label {
                width: parent.width
                text: cover.remainingSectionText()
                color: Theme.highlightColor
                font.pixelSize: Theme.fontSizeSmall
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                truncationMode: TruncationMode.Fade
            }
        }

        Rectangle {
            visible: cover.showRemainingSection() && cover.showElapsedSection()
            width: parent.width * 0.7
            height: 1
            anchors.horizontalCenter: parent.horizontalCenter
            color: Theme.secondaryColor
            opacity: 0.35
        }

        Column {
            visible: cover.showElapsedSection()
            width: parent.width
            spacing: 0

            Label {
                width: parent.width
                text: qsTr("Elapsed")
                color: Theme.secondaryHighlightColor
                font.pixelSize: Theme.fontSizeTiny
                font.bold: true
                horizontalAlignment: Text.AlignHCenter
            }
            Label {
                width: parent.width
                text: cover.elapsedSectionText()
                color: Theme.highlightColor
                font.pixelSize: Theme.fontSizeSmall
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                truncationMode: TruncationMode.Fade
            }
        }

        Label {
            visible: cover.detailedText.length > 0
            width: parent.width
            text: cover.detailedText
            color: Theme.secondaryHighlightColor
            font.pixelSize: Theme.fontSizeTiny
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            maximumLineCount: 1
        }

        Label {
            visible: cover.dateText.length > 0
            width: parent.width
            text: cover.formattedDate()
            color: Theme.secondaryColor
            font.pixelSize: Theme.fontSizeTiny
            horizontalAlignment: Text.AlignHCenter
            truncationMode: TruncationMode.Fade
        }

        Label {
            visible: eventModel.count > 0
            width: parent.width
            text: qsTr("%1 / %2").arg(cover.currentIndex + 1).arg(eventModel.count)
            color: Theme.secondaryColor
            font.pixelSize: Theme.fontSizeTiny
            horizontalAlignment: Text.AlignHCenter
        }
    }

    CoverActionList {
        enabled: eventModel.count > 1
        CoverAction {
            iconSource: "image://theme/icon-cover-previous"
            onTriggered: cover.previousEvent()
        }
        CoverAction {
            iconSource: "image://theme/icon-cover-next"
            onTriggered: cover.nextEvent()
        }
    }
}
