import QtQuick 2.0
import Sailfish.Silica 1.0
import "../Database.js" as Database

Page {
    id: page

    property string firstDateText: ""
    property string secondDateText: ""

    property bool includeEndDate: false
    property string validationMessage: ""

    allowedOrientations: Orientation.All

    function pad2(value) {
        var numberValue = Number(value)

        if (isNaN(numberValue))
            return "00"

        return numberValue < 10
                ? "0" + numberValue
                : String(numberValue)
    }

    function isoDate(date) {
        if (!date
                || typeof date.getTime !== "function"
                || isNaN(date.getTime())) {
            return ""
        }

        return date.getFullYear()
                + "-"
                + pad2(date.getMonth() + 1)
                + "-"
                + pad2(date.getDate())
    }

    function parsedFirstDate() {
        try {
            return Database.parseDate(
                        firstDateText)
        } catch (error) {
            return null
        }
    }

    function parsedSecondDate() {
        try {
            return Database.parseDate(
                        secondDateText)
        } catch (error) {
            return null
        }
    }

    function validDate(date) {
        return date !== null
                && date !== undefined
                && typeof date.getTime === "function"
                && !isNaN(date.getTime())
    }

    function formattedDate(date) {
        if (!validDate(date))
            return qsTr("Choose date")

        return Qt.formatDate(
                    date,
                    "d MMMM yyyy")
    }

    function dateDifference() {
        var first = parsedFirstDate()
        var second = parsedSecondDate()

        if (!validDate(first)
                || !validDate(second)) {
            return null
        }

        var rawDays = Database.daysBetween(
                    Database.startOfDay(first),
                    Database.startOfDay(second))

        var absoluteDays = Math.abs(rawDays)

        if (includeEndDate)
            absoluteDays += 1

        var calendarDifference =
                Database.getDetailedDifference(
                    first,
                    second)

        return {
            firstDate: first,
            secondDate: second,

            rawDays: rawDays,
            days: absoluteDays,

            years:
                calendarDifference.years,

            months:
                calendarDifference.months,

            remainingDays:
                calendarDifference.days,

            firstBeforeSecond:
                rawDays >= 0
        }
    }

    function calendarDifferenceText() {
        var difference = dateDifference()

        if (!difference)
            return qsTr("Choose two valid dates")

        var parts = []

        if (difference.years > 0) {
            parts.push(
                        difference.years === 1
                        ? qsTr("1 year")
                        : qsTr("%1 years")
                          .arg(difference.years))
        }

        if (difference.months > 0) {
            parts.push(
                        difference.months === 1
                        ? qsTr("1 month")
                        : qsTr("%1 months")
                          .arg(difference.months))
        }

        if (difference.remainingDays > 0
                || parts.length === 0) {
            parts.push(
                        difference.remainingDays === 1
                        ? qsTr("1 day")
                        : qsTr("%1 days")
                          .arg(difference.remainingDays))
        }

        if (parts.length === 1)
            return parts[0]

        if (parts.length === 2) {
            return qsTr("%1 and %2")
                    .arg(parts[0])
                    .arg(parts[1])
        }

        return qsTr("%1, %2 and %3")
                .arg(parts[0])
                .arg(parts[1])
                .arg(parts[2])
    }

    function totalDaysText() {
        var difference = dateDifference()

        if (!difference)
            return "\u2014"

        return String(difference.days)
    }

    function totalDaysLabel() {
        var difference = dateDifference()

        if (!difference)
            return qsTr("DAYS")

        return difference.days === 1
                ? qsTr("DAY")
                : qsTr("DAYS")
    }

    function directionDescription() {
        var difference = dateDifference()

        if (!difference)
            return ""

        if (difference.rawDays === 0) {
            return includeEndDate
                    ? qsTr("The selected dates are the same.")
                    : qsTr("No days between the selected dates.")
        }

        return difference.firstBeforeSecond
                ? qsTr("From the first date to the second date")
                : qsTr("The second date is before the first date")
    }

    function openFirstDatePicker() {
        var selected = parsedFirstDate()

        if (!validDate(selected))
            selected = new Date()

        var picker = pageStack.push(
                    "Sailfish.Silica.DatePickerDialog",
                    {
                        date: selected
                    })

        picker.accepted.connect(function() {
            firstDateText =
                    isoDate(picker.date)

            firstDateField.text =
                    firstDateText

            validationMessage = ""
        })
    }

    function openSecondDatePicker() {
        var selected = parsedSecondDate()

        if (!validDate(selected))
            selected = new Date()

        var picker = pageStack.push(
                    "Sailfish.Silica.DatePickerDialog",
                    {
                        date: selected
                    })

        picker.accepted.connect(function() {
            secondDateText =
                    isoDate(picker.date)

            secondDateField.text =
                    secondDateText

            validationMessage = ""
        })
    }

    function swapDates() {
        var temporary = firstDateText

        firstDateText = secondDateText
        secondDateText = temporary

        firstDateField.text = firstDateText
        secondDateField.text = secondDateText
    }

    function setTodayAsSecondDate() {
        secondDateText = isoDate(new Date())
        secondDateField.text = secondDateText
    }

    function initializeDates() {
        var today = new Date()
        var nextMonth = new Date(
                    today.getFullYear(),
                    today.getMonth() + 1,
                    today.getDate())

        firstDateText = isoDate(today)
        secondDateText = isoDate(nextMonth)

        firstDateField.text = firstDateText
        secondDateField.text = secondDateText
    }

    Component.onCompleted: {
        try {
            Database.initialize()
            initializeDates()
        } catch (error) {
            console.log(
                        "Quick calculation: Initialization failed: "
                        + error)

            validationMessage =
                    qsTr("The calculator could not be opened.")
        }
    }

    SilicaFlickable {
        anchors.fill: parent

        contentHeight:
            contentColumn.height
            + Theme.paddingLarge

        PullDownMenu {
            MenuItem {
                text: qsTr("Use today as second date")

                onClicked:
                    page.setTodayAsSecondDate()
            }

            MenuItem {
                text: qsTr("Swap dates")

                onClicked:
                    page.swapDates()
            }
        }

        Column {
            id: contentColumn

            width: parent.width
            spacing: Theme.paddingLarge

            PageHeader {
                title: qsTr("Quick calculation")

                description:
                    qsTr("Calculate time between two dates")
            }

            SectionHeader {
                text: qsTr("First date")
            }

            ValueButton {
                width: parent.width

                label: qsTr("Calendar")

                value:
                    page.formattedDate(
                        page.parsedFirstDate())

                onClicked:
                    page.openFirstDatePicker()
            }

            TextField {
                id: firstDateField

                width: parent.width

                label: qsTr("First date")
                placeholderText: "YYYY-MM-DD"

                inputMethodHints:
                    Qt.ImhDate

                onTextChanged: {
                    page.firstDateText =
                            page.trimDateText(text)

                    page.validationMessage = ""
                }
            }

            SectionHeader {
                text: qsTr("Second date")
            }

            ValueButton {
                width: parent.width

                label: qsTr("Calendar")

                value:
                    page.formattedDate(
                        page.parsedSecondDate())

                onClicked:
                    page.openSecondDatePicker()
            }

            TextField {
                id: secondDateField

                width: parent.width

                label: qsTr("Second date")
                placeholderText: "YYYY-MM-DD"

                inputMethodHints:
                    Qt.ImhDate

                onTextChanged: {
                    page.secondDateText =
                            page.trimDateText(text)

                    page.validationMessage = ""
                }
            }

            TextSwitch {
                checked:
                    page.includeEndDate

                text: qsTr("Include both dates")

                description:
                    qsTr(
                        "Counts both the first and the second date.")

                onCheckedChanged:
                    page.includeEndDate = checked
            }

            SectionHeader {
                text: qsTr("Result")
            }

            Label {
                width: parent.width

                text: page.totalDaysText()

                color: Theme.highlightColor

                font.pixelSize:
                    Theme.fontSizeHuge

                horizontalAlignment:
                    Text.AlignHCenter
            }

            Label {
                width: parent.width

                text: page.totalDaysLabel()

                color:
                    Theme.secondaryHighlightColor

                font.pixelSize:
                    Theme.fontSizeSmall

                horizontalAlignment:
                    Text.AlignHCenter
            }

            Label {
                x: Theme.horizontalPageMargin

                width:
                    parent.width
                    - 2 * Theme.horizontalPageMargin

                text:
                    page.calendarDifferenceText()

                color: Theme.primaryColor

                font.pixelSize:
                    Theme.fontSizeLarge

                horizontalAlignment:
                    Text.AlignHCenter

                wrapMode: Text.WordWrap
            }

            Label {
                x: Theme.horizontalPageMargin

                width:
                    parent.width
                    - 2 * Theme.horizontalPageMargin

                text:
                    page.directionDescription()

                color: Theme.secondaryColor

                font.pixelSize:
                    Theme.fontSizeSmall

                horizontalAlignment:
                    Text.AlignHCenter

                wrapMode: Text.WordWrap
            }

            Label {
                visible:
                    page.validationMessage.length > 0

                x: Theme.horizontalPageMargin

                width:
                    parent.width
                    - 2 * Theme.horizontalPageMargin

                text:
                    page.validationMessage

                color: Theme.errorColor

                font.pixelSize:
                    Theme.fontSizeSmall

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

    function trimDateText(value) {
        return String(value || "")
                .replace(/^\s+|\s+$/g, "")
    }
}
