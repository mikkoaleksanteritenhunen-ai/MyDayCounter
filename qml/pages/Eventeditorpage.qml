import QtQuick 2.0
import Sailfish.Silica 1.0
import Sailfish.Pickers 1.0
import "../Database.js" as Database

Dialog {
    id: page

    property int eventId: -1
    property int folderId: -1

    property string folderName: ""
    property string folderIcon: ""

    property string selectedDate: ""
    property string selectedTime: ""
    property string calculationMode: "both"
    property string externalId: ""

    property string eventImagePath: ""
    property string originalEventImagePath: ""

    property bool eventLoaded: false
    property bool loading: true
    property bool saving: false
    property bool deleting: false
    property bool imageLoadingFailed: false

    property string originalName: ""
    property string originalDate: ""
    property string originalTime: ""
    property bool originalRepeatYearly: false
    property string originalCalculationMode: "both"
    property string originalNotes: ""
    property int originalFolderId: -1

    allowedOrientations: Orientation.All

    canAccept: page.editorInputIsValid()

    onAccepted: {
        page.saveEvent()
    }

    function safeString(value) {
        return value === undefined || value === null
                ? ""
                : String(value)
    }

    function trimmedString(value) {
        return safeString(value).replace(/^\s+|\s+$/g, "")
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

    function normalizedCalculationMode(value) {
        var mode = safeString(value)

        if (mode === "until"
                || mode === "since"
                || mode === "both") {
            return mode
        }

        return "both"
    }

    function calculationModeText() {
        if (calculationMode === "until")
            return qsTr("Count until date")

        if (calculationMode === "since")
            return qsTr("Count since date")

        return qsTr("Automatic")
    }

    function calculationModeDescription() {
        if (calculationMode === "until") {
            return qsTr(
                        "Shows the time remaining until the selected date.")
        }

        if (calculationMode === "since") {
            return qsTr(
                        "Shows the time elapsed since the selected date.")
        }

        return repeatYearlySwitch.checked
                ? qsTr(
                      "Shows elapsed time and the next yearly occurrence.")
                : qsTr(
                      "Automatically shows elapsed or remaining time.")
    }

    function pad2(value) {
        var numberValue = Number(value)

        if (isNaN(numberValue))
            return "00"

        return numberValue < 10
                ? "0" + numberValue
                : String(numberValue)
    }

    function isValidDate(value) {
        return value !== null
                && value !== undefined
                && typeof value.getTime === "function"
                && !isNaN(value.getTime())
    }

    function parsedSelectedDate() {
        try {
            return Database.parseDate(
                        trimmedString(selectedDate))
        } catch (error) {
            return null
        }
    }

    function formattedSelectedDate() {
        var parsed = parsedSelectedDate()

        if (!isValidDate(parsed))
            return qsTr("Choose date")

        return Qt.formatDate(
                    parsed,
                    "d MMMM yyyy")
    }

    function formattedRepeatDate() {
        var parsed = parsedSelectedDate()

        if (!isValidDate(parsed))
            return ""

        return Qt.formatDate(
                    parsed,
                    "d MMMM")
    }

    function imageSource(pathValue) {
        var path = trimmedString(pathValue)

        if (path.length === 0)
            return ""

        if (path.indexOf("file://") === 0
                || path.indexOf("qrc:") === 0
                || path.indexOf("image://") === 0
                || path.indexOf("content://") === 0) {
            return path
        }

        if (path.charAt(0) === "/")
            return "file://" + path

        return path
    }

    function normalizedImagePath(pathValue) {
        var path = trimmedString(pathValue)

        /*
         * Tietokantaan tallennetaan tavallinen tiedostopolku,
         * jos kuvavalitsin palauttaa file://-osoitteen.
         */
        if (path.indexOf("file://") === 0) {
            try {
                return decodeURIComponent(path.substring(7))
            } catch (error) {
                return path.substring(7)
            }
        }

        return path
    }

    function folderDescription() {
        var values = []

        if (folderIcon.length > 0)
            values.push(folderIcon)

        if (folderName.length > 0)
            values.push(folderName)

        return values.join(" ")
    }

    function resolveFolder() {
        folderName = ""
        folderIcon = ""

        if (folderId < 0)
            return

        var folder = null

        try {
            folder = Database.getFolder(folderId)
        } catch (error) {
            console.log(
                        "Event editor: Could not load folder: "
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
                        "Event editor: Could not load folders: "
                        + folderError)
            return
        }

        if (!folders || folders.length === undefined)
            return

        for (var i = 0; i < folders.length; i += 1) {
            var candidateId = parseInt(
                        folders[i].folderId,
                        10)

            if (candidateId === folderId) {
                folderName = safeString(
                            folders[i].folderName)

                folderIcon = safeString(
                            folders[i].folderIcon)

                return
            }
        }
    }

    function setDefaultDate() {
        var now = new Date()

        selectedDate =
                now.getFullYear()
                + "-"
                + pad2(now.getMonth() + 1)
                + "-"
                + pad2(now.getDate())

        dateField.text = selectedDate
    }

    function loadEvent() {
        loading = true
        eventLoaded = false
        imageLoadingFailed = false
        validationLabel.text = ""

        try {
            if (eventId < 0) {
                if (folderId < 0) {
                    var folders = Database.getFolders()

                    if (folders
                            && folders.length !== undefined
                            && folders.length > 0) {
                        folderId = Number(
                                    folders[0].folderId)
                    }
                }

                resolveFolder()
                setDefaultDate()

                selectedTime = ""
                calculationMode = "both"
                externalId = ""
                eventImagePath = ""
                originalEventImagePath = ""

                nameField.text = ""
                timeField.text = ""
                notesField.text = ""
                repeatYearlySwitch.checked = false

                originalName = ""
                originalDate = selectedDate
                originalTime = ""
                originalRepeatYearly = false
                originalCalculationMode = "both"
                originalNotes = ""
                originalFolderId = folderId

                eventLoaded = true
                loading = false
                return
            }

            var data = Database.getEvent(eventId)

            if (!data) {
                validationLabel.text =
                        qsTr("The event could not be loaded.")

                loading = false
                return
            }

            var loadedFolderId = parseInt(
                        eventValue(
                            data,
                            "folderId",
                            "folder_id"),
                        10)

            if (!isNaN(loadedFolderId))
                folderId = loadedFolderId

            nameField.text = safeString(
                        eventValue(
                            data,
                            "eventName",
                            "name"))

            selectedDate = safeString(
                        eventValue(
                            data,
                            "eventDate",
                            "event_date"))

            selectedTime = safeString(
                        eventValue(
                            data,
                            "eventTime",
                            "event_time"))

            /*
             * Tietokanta saattaa palauttaa ajan muodossa HH:MM:SS.
             * Muokkauskentässä näytetään HH:MM, jos sekunnit ovat 00.
             */
            if (/^\d{1,2}:\d{2}:00$/.test(selectedTime))
                selectedTime = selectedTime.substring(0, 5)

            repeatYearlySwitch.checked =
                    Number(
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

            notesField.text = safeString(
                        eventValue(
                            data,
                            "detailedText",
                            "notes"))

            externalId = safeString(
                        eventValue(
                            data,
                            "externalId",
                            "external_id"))

            eventImagePath = safeString(
                        firstEventValue(
                            data,
                            [
                                "imagePath",
                                "image_path",
                                "photoPath",
                                "photo_path"
                            ]))

            originalEventImagePath = eventImagePath

            dateField.text = selectedDate
            timeField.text = selectedTime

            resolveFolder()

            originalName = nameField.text
            originalDate = selectedDate
            originalTime = selectedTime
            originalRepeatYearly =
                    repeatYearlySwitch.checked
            originalCalculationMode =
                    calculationMode
            originalNotes = notesField.text
            originalFolderId = folderId

            eventLoaded = true
        } catch (error) {
            console.log(
                        "Event editor: Loading failed: "
                        + error)

            validationLabel.text =
                    qsTr("The event could not be loaded.")
        }

        loading = false
    }

    function validateTime(value) {
        var timeValue = trimmedString(value)

        if (timeValue.length === 0)
            return true

        var match =
                /^(\d{1,2}):(\d{2})(?::(\d{2}))?$/
                .exec(timeValue)

        if (!match)
            return false

        var hours = Number(match[1])
        var minutes = Number(match[2])
        var seconds = match[3]
                ? Number(match[3])
                : 0

        return hours >= 0
                && hours <= 23
                && minutes >= 0
                && minutes <= 59
                && seconds >= 0
                && seconds <= 59
    }

    function normalizedTime(value) {
        var timeValue = trimmedString(value)

        if (timeValue.length === 0)
            return ""

        var match =
                /^(\d{1,2}):(\d{2})(?::(\d{2}))?$/
                .exec(timeValue)

        if (!match)
            return timeValue

        var result =
                pad2(Number(match[1]))
                + ":"
                + pad2(Number(match[2]))

        if (match[3]
                && Number(match[3]) !== 0) {
            result += ":"
                    + pad2(Number(match[3]))
        }

        return result
    }

    /*
     * Kevyt validointi Dialog.canAccept-ominaisuutta varten.
     * Tämä ei muuta kenttiä eikä siirrä kohdistusta.
     */
    function editorInputIsValid() {
        if (loading || saving || deleting)
            return false

        if (!eventLoaded)
            return false

        if (folderId < 0)
            return false

        if (trimmedString(nameField.text).length === 0)
            return false

        var dateValue = trimmedString(dateField.text)

        if (dateValue.length === 0)
            return false

        try {
            if (Database.parseDate(dateValue) === null)
                return false
        } catch (error) {
            return false
        }

        if (!validateTime(timeField.text))
            return false

        return true
    }

    /*
     * Tarkempi validointi tallennusyritystä varten.
     */
    function validateEditor() {
        var nameValue =
                trimmedString(nameField.text)

        var dateValue =
                trimmedString(dateField.text)

        if (nameValue.length === 0) {
            validationLabel.text =
                    qsTr("Enter an event name.")

            nameField.forceActiveFocus()
            return false
        }

        selectedDate = dateValue

        var parsedDate = null

        try {
            parsedDate =
                    Database.parseDate(selectedDate)
        } catch (error) {
            parsedDate = null
        }

        if (parsedDate === null) {
            validationLabel.text =
                    qsTr(
                        "Enter a valid date in YYYY-MM-DD format.")

            dateField.forceActiveFocus()
            return false
        }

        if (!validateTime(timeField.text)) {
            validationLabel.text =
                    qsTr(
                        "Enter a valid time in HH:MM format.")

            timeField.forceActiveFocus()
            return false
        }

        if (folderId < 0) {
            validationLabel.text =
                    qsTr("Choose a folder.")

            return false
        }

        validationLabel.text = ""
        return true
    }

    /*
     * Dialog sulkeutuu automaattisesti hyväksymisen jälkeen.
     * Siksi tässä funktiossa ei kutsuta pageStack.pop().
     */
    function saveEvent() {
        if (saving)
            return false

        if (!validateEditor())
            return false

        saving = true
        validationLabel.text = ""

        selectedDate =
                trimmedString(dateField.text)

        selectedTime =
                normalizedTime(timeField.text)

        var result = false

        try {
            if (eventId < 0) {
                var newEventId = Database.addEvent(
                            folderId,
                            trimmedString(nameField.text),
                            selectedDate,
                            repeatYearlySwitch.checked,
                            calculationMode,
                            safeString(notesField.text),
                            selectedTime,
                            externalId,
                            eventImagePath)

                if (newEventId !== false
                        && newEventId !== null
                        && newEventId !== undefined
                        && Number(newEventId) >= 0) {
                    eventId = Number(newEventId)
                    result = true
                }
            } else {
                result = Database.updateEvent(
                            eventId,
                            folderId,
                            trimmedString(nameField.text),
                            selectedDate,
                            repeatYearlySwitch.checked,
                            calculationMode,
                            safeString(notesField.text),
                            selectedTime,
                            externalId,
                            eventImagePath)
            }
        } catch (error) {
            console.log(
                        "Event editor: Saving failed: "
                        + error)

            validationLabel.text =
                    qsTr("The event could not be saved.")

            saving = false
            return false
        }

        saving = false

        if (!result) {
            validationLabel.text =
                    qsTr("The event could not be saved.")

            return false
        }

        originalName =
                trimmedString(nameField.text)

        originalDate = selectedDate
        originalTime = selectedTime

        originalRepeatYearly =
                repeatYearlySwitch.checked

        originalCalculationMode =
                calculationMode

        originalNotes =
                safeString(notesField.text)

        originalEventImagePath =
                eventImagePath

        originalFolderId = folderId

        return true
    }

    function deleteEvent() {
        if (eventId < 0 || deleting)
            return

        deleteRemorse.execute(
                    qsTr("Deleting %1")
                    .arg(
                        trimmedString(nameField.text)
                        || qsTr("event")),
                    function() {
            deleting = true

            try {
                if (Database.deleteEvent(eventId)) {
                    pageStack.pop()
                } else {
                    deleting = false

                    validationLabel.text =
                            qsTr(
                                "The event could not be deleted.")
                }
            } catch (error) {
                console.log(
                            "Event editor: Deleting failed: "
                            + error)

                deleting = false

                validationLabel.text =
                        qsTr(
                            "The event could not be deleted.")
            }
        })
    }

    function openDatePicker() {
        var selected = parsedSelectedDate()

        if (!isValidDate(selected))
            selected = new Date()

        var picker = pageStack.push(
                    "Sailfish.Silica.DatePickerDialog",
                    {
                        date: selected
                    })

        picker.accepted.connect(function() {
            selectedDate =
                    picker.date.getFullYear()
                    + "-"
                    + pad2(picker.date.getMonth() + 1)
                    + "-"
                    + pad2(picker.date.getDate())

            dateField.text = selectedDate
            validationLabel.text = ""
        })
    }

    function openTimePicker() {
        var hour = 12
        var minute = 0

        var current =
                /^(\d{1,2}):(\d{2})/
                .exec(trimmedString(timeField.text))

        if (current) {
            hour = Number(current[1])
            minute = Number(current[2])
        }

        var picker = pageStack.push(
                    "Sailfish.Silica.TimePickerDialog",
                    {
                        hour: hour,
                        minute: minute
                    })

        picker.accepted.connect(function() {
            selectedTime =
                    pad2(picker.hour)
                    + ":"
                    + pad2(picker.minute)

            timeField.text = selectedTime
            validationLabel.text = ""
        })
    }

    function openCalculationModeDialog() {
        var modeDialog = pageStack.push(
                    calculationModeDialog)

        modeDialog.accepted.connect(function() {
            calculationMode =
                    modeDialog.selectedMode
        })
    }

    function openImagePicker() {
        pageStack.push(imagePickerComponent)
    }

    function removeImage() {
        eventImagePath = ""
        imageLoadingFailed = false
    }

    Component.onCompleted: {
        loading = true

        try {
            Database.initialize()
            loadEvent()
        } catch (error) {
            loading = false

            console.log(
                        "Event editor: Initialization failed: "
                        + error)

            validationLabel.text =
                    qsTr("The event could not be loaded.")
        }
    }

    Component {
        id: imagePickerComponent

        ImagePickerPage {
            title: qsTr("Choose memory photo")

            onSelectedContentChanged: {
                var selected =
                        page.safeString(selectedContent)

                if (selected.length > 0) {
                    page.eventImagePath =
                            page.normalizedImagePath(
                                selected)

                    page.imageLoadingFailed = false
                }
            }
        }
    }

    Component {
        id: calculationModeDialog

        Dialog {
            property string selectedMode:
                automaticOption.checked
                ? "both"
                : untilOption.checked
                  ? "until"
                  : "since"

            canAccept:
                automaticOption.checked
                || untilOption.checked
                || sinceOption.checked

            SilicaFlickable {
                anchors.fill: parent
                contentHeight: modeColumn.height

                Column {
                    id: modeColumn

                    width: parent.width

                    DialogHeader {
                        acceptText: qsTr("Select")
                        cancelText: qsTr("Cancel")
                    }

                    SectionHeader {
                        text: qsTr("Calculation")
                    }

                    TextSwitch {
                        id: automaticOption

                        text: qsTr("Automatic")

                        description:
                            repeatYearlySwitch.checked
                            ? qsTr(
                                  "Show elapsed time and the next yearly occurrence.")
                            : qsTr(
                                  "Automatically show elapsed or remaining time.")

                        checked:
                            page.calculationMode === "both"

                        onClicked: {
                            automaticOption.checked = true
                            untilOption.checked = false
                            sinceOption.checked = false
                        }
                    }

                    TextSwitch {
                        id: untilOption

                        text: qsTr("Count until date")

                        description:
                            qsTr(
                                "Show the time remaining until the event.")

                        checked:
                            page.calculationMode === "until"

                        onClicked: {
                            automaticOption.checked = false
                            untilOption.checked = true
                            sinceOption.checked = false
                        }
                    }

                    TextSwitch {
                        id: sinceOption

                        text: qsTr("Count since date")

                        description:
                            qsTr(
                                "Show the time elapsed since the event.")

                        checked:
                            page.calculationMode === "since"

                        onClicked: {
                            automaticOption.checked = false
                            untilOption.checked = false
                            sinceOption.checked = true
                        }
                    }
                }

                VerticalScrollDecorator {
                }
            }
        }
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
                visible: page.eventId >= 0

                text: qsTr("Delete event")

                onClicked:
                    page.deleteEvent()
            }

            MenuItem {
                text:
                    page.eventImagePath.length > 0
                    ? qsTr("Change memory photo")
                    : qsTr("Add memory photo")

                onClicked:
                    page.openImagePicker()
            }
        }

        Column {
            id: contentColumn

            width: parent.width
            spacing: Theme.paddingMedium

            /*
             * DialogHeader näyttää Dialog-juurikomponentin
             * hyväksymis- ja peruutuspainikkeet.
             *
             * DialogHeaderissa ei käytetä onAccepted- tai
             * onCanceled-käsittelijöitä.
             */
            DialogHeader {
                title:
                    page.eventId >= 0
                    ? qsTr("Edit event")
                    : qsTr("New event")

                acceptText: qsTr("Save")
                cancelText: qsTr("Cancel")
            }

            DetailItem {
                visible:
                    page.folderDescription().length > 0

                label: qsTr("Folder")
                value: page.folderDescription()
            }

            TextField {
                id: nameField

                width: parent.width

                label: qsTr("Event name")
                placeholderText: qsTr("Event name")

                EnterKey.iconSource:
                    "image://theme/icon-m-enter-next"

                EnterKey.onClicked:
                    dateField.forceActiveFocus()

                onTextChanged: {
                    if (!page.loading)
                        validationLabel.text = ""
                }
            }

            SectionHeader {
                text: qsTr("Event date")
            }

            ValueButton {
                width: parent.width

                label: qsTr("Calendar")
                value: page.formattedSelectedDate()

                onClicked:
                    page.openDatePicker()
            }

            TextField {
                id: dateField

                width: parent.width

                label: qsTr(
                           "Date or date before 1930")

                placeholderText: "YYYY-MM-DD"

                inputMethodHints:
                    Qt.ImhDate

                onTextChanged: {
                    if (page.loading)
                        return

                    page.selectedDate =
                            page.trimmedString(text)

                    validationLabel.text = ""
                }

                EnterKey.iconSource:
                    "image://theme/icon-m-enter-next"

                EnterKey.onClicked:
                    timeField.forceActiveFocus()
            }

            Label {
                x: Theme.horizontalPageMargin

                width:
                    parent.width
                    - 2 * Theme.horizontalPageMargin

                text: qsTr(
                          "Select a date from the calendar from 1930 onwards. "
                          + "For dates before 1930, enter the date manually "
                          + "in YYYY-MM-DD format, for example 1925-06-15.")

                color: Theme.secondaryColor
                font.pixelSize: Theme.fontSizeSmall
                wrapMode: Text.WordWrap
            }

            ValueButton {
                width: parent.width

                label: qsTr("Event time")

                value:
                    page.trimmedString(
                        timeField.text).length > 0
                    ? page.trimmedString(timeField.text)
                    : qsTr("All-day event")

                onClicked:
                    page.openTimePicker()
            }

            TextField {
                id: timeField

                width: parent.width

                label: qsTr("Optional time")
                placeholderText: "HH:MM"

                inputMethodHints:
                    Qt.ImhTime

                onTextChanged: {
                    if (!page.loading)
                        validationLabel.text = ""
                }

                EnterKey.iconSource:
                    "image://theme/icon-m-enter-next"

                EnterKey.onClicked:
                    notesField.forceActiveFocus()
            }

            Label {
                x: Theme.horizontalPageMargin

                width:
                    parent.width
                    - 2 * Theme.horizontalPageMargin

                text: qsTr(
                          "Leave the time empty for an all-day event. "
                          + "All-day events do not show hours or seconds "
                          + "on the event details page.")

                color: Theme.secondaryColor
                font.pixelSize: Theme.fontSizeSmall
                wrapMode: Text.WordWrap
            }

            TextSwitch {
                id: repeatYearlySwitch

                width: parent.width

                text: qsTr("Repeat yearly")

                description: {
                    var value =
                            page.formattedRepeatDate()

                    return value.length > 0
                            ? qsTr(
                                  "The event repeats every year on %1.")
                              .arg(value)
                            : qsTr(
                                  "The event repeats every year.")
                }
            }

            ValueButton {
                width: parent.width

                label: qsTr("Calculation")
                value: page.calculationModeText()

                onClicked:
                    page.openCalculationModeDialog()
            }

            Label {
                x: Theme.horizontalPageMargin

                width:
                    parent.width
                    - 2 * Theme.horizontalPageMargin

                text:
                    page.calculationModeDescription()

                color: Theme.secondaryColor
                font.pixelSize: Theme.fontSizeSmall
                wrapMode: Text.WordWrap
            }

            TextArea {
                id: notesField

                width: parent.width

                label: qsTr("Optional notes")

                placeholderText:
                    qsTr(
                        "Add a memory, gift idea, plan or other note")

                wrapMode: TextEdit.Wrap

                EnterKey.enabled: false
            }

            SectionHeader {
                text: qsTr("Memory photo")
            }

            Item {
                visible:
                    page.eventImagePath.length > 0

                width: parent.width

                height:
                    Math.round(
                        (parent.width
                         - 2 * Theme.horizontalPageMargin)
                        * 0.52)

                clip: true

                Image {
                    id: imagePreview

                    anchors {
                        fill: parent

                        leftMargin:
                            Theme.horizontalPageMargin

                        rightMargin:
                            Theme.horizontalPageMargin
                    }

                    source:
                        page.imageSource(
                            page.eventImagePath)

                    fillMode:
                        Image.PreserveAspectCrop

                    asynchronous: true
                    cache: false

                    onStatusChanged: {
                        if (status === Image.Ready) {
                            page.imageLoadingFailed = false
                        } else if (status === Image.Error) {
                            page.imageLoadingFailed = true

                            console.log(
                                        "Event editor: Could not load image: "
                                        + page.eventImagePath)
                        }
                    }
                }

                Rectangle {
                    anchors.fill: imagePreview

                    visible:
                        page.imageLoadingFailed

                    color:
                        Theme.rgba(
                            Theme.highlightBackgroundColor,
                            0.18)

                    Label {
                        anchors {
                            fill: parent
                            margins: Theme.paddingLarge
                        }

                        text:
                            qsTr(
                                "The selected photo could not be loaded.")

                        color: Theme.secondaryColor

                        horizontalAlignment:
                            Text.AlignHCenter

                        verticalAlignment:
                            Text.AlignVCenter

                        wrapMode: Text.WordWrap
                    }
                }
            }

            BackgroundItem {
                visible:
                    page.eventImagePath.length === 0

                width: parent.width
                height: Theme.itemSizeHuge

                onClicked:
                    page.openImagePicker()

                Column {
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

                    Icon {
                        anchors.horizontalCenter:
                            parent.horizontalCenter

                        source:
                            "image://theme/icon-m-image"

                        color:
                            Theme.secondaryHighlightColor
                    }

                    Label {
                        width: parent.width

                        text:
                            qsTr("Add a memory photo")

                        color: Theme.primaryColor

                        font.pixelSize:
                            Theme.fontSizeMedium

                        horizontalAlignment:
                            Text.AlignHCenter
                    }

                    Label {
                        width: parent.width

                        text:
                            qsTr(
                                "The photo is shown at the top "
                                + "of the event details page.")

                        color: Theme.secondaryColor

                        font.pixelSize:
                            Theme.fontSizeSmall

                        horizontalAlignment:
                            Text.AlignHCenter

                        wrapMode: Text.WordWrap
                    }
                }
            }

            Button {
                anchors.horizontalCenter:
                    parent.horizontalCenter

                text:
                    page.eventImagePath.length > 0
                    ? qsTr("Change photo")
                    : qsTr("Choose photo")

                onClicked:
                    page.openImagePicker()
            }

            Button {
                visible:
                    page.eventImagePath.length > 0

                anchors.horizontalCenter:
                    parent.horizontalCenter

                text: qsTr("Remove photo")

                onClicked:
                    page.removeImage()
            }

            Label {
                x: Theme.horizontalPageMargin

                width:
                    parent.width
                    - 2 * Theme.horizontalPageMargin

                text:
                    qsTr(
                        "The application stores a reference to the selected "
                        + "photo. Moving or deleting the original photo may "
                        + "make it unavailable.")

                color: Theme.secondaryColor
                font.pixelSize: Theme.fontSizeSmall
                wrapMode: Text.WordWrap
            }

            Label {
                id: validationLabel

                visible: text.length > 0

                x: Theme.horizontalPageMargin

                width:
                    parent.width
                    - 2 * Theme.horizontalPageMargin

                color: Theme.errorColor
                font.pixelSize: Theme.fontSizeSmall

                horizontalAlignment:
                    Text.AlignHCenter

                wrapMode: Text.WordWrap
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
