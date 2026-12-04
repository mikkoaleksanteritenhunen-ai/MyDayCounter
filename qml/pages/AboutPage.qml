import QtQuick 2.0
import Sailfish.Silica 1.0

Page {
    id: aboutPage

    allowedOrientations: Orientation.All

    readonly property string applicationName: qsTr("MyDays Counter")
    readonly property string applicationTechnicalName: "harbour-mydaycounter"
    readonly property string applicationVersion: "0.2.0"
    readonly property string applicationAuthor: "Mikko Tenhunen"
    readonly property string applicationPlatform: "Sailfish OS"
    readonly property string applicationStorage: "SQLite / Qt LocalStorage"
    readonly property string applicationLanguage: qsTr("Finnish and English")
    readonly property string applicationYear: "2026"

    SilicaFlickable {
        id: flickable

        anchors.fill: parent
        contentHeight: aboutColumn.height + Theme.paddingLarge

        PullDownMenu {
            MenuItem {
                text: qsTr("Go to top")

                onClicked: {
                    flickable.scrollToTop()
                }
            }
        }

        VerticalScrollDecorator {
        }

        Column {
            id: aboutColumn

            width: aboutPage.width
            spacing: Theme.paddingMedium

            PageHeader {
                title: qsTr("About application")
                description: aboutPage.applicationName
            }

            Item {
                width: parent.width
                height: Theme.itemSizeHuge

                Image {
                    id: applicationLogo

                    anchors.centerIn: parent
                    width: Theme.itemSizeHuge
                    height: Theme.itemSizeHuge

                    source: "image://theme/harbour-mydaycounter"
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                    asynchronous: true

                    onStatusChanged: {
                        if (status === Image.Error) {
                            console.log(
                                        "AboutPage: Application icon could not be loaded: "
                                        + source)
                        }
                    }
                }

                Icon {
                    anchors.centerIn: parent

                    width: Theme.iconSizeExtraLarge
                    height: width

                    source: "image://theme/icon-l-application"
                    color: Theme.highlightColor
                    visible: applicationLogo.status === Image.Error
                }
            }

            Label {
                x: Theme.horizontalPageMargin

                width: parent.width
                       - 2 * Theme.horizontalPageMargin

                text: aboutPage.applicationName
                color: Theme.highlightColor
                font.pixelSize: Theme.fontSizeExtraLarge
                font.bold: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }

            Label {
                x: Theme.horizontalPageMargin

                width: parent.width
                       - 2 * Theme.horizontalPageMargin

                text: qsTr("Your important days in one place")
                color: Theme.secondaryHighlightColor
                font.pixelSize: Theme.fontSizeMedium
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter

                width: versionLabel.implicitWidth
                       + 2 * Theme.paddingMedium

                height: versionLabel.implicitHeight
                        + 2 * Theme.paddingSmall

                radius: height / 2

                color: Theme.rgba(
                           Theme.highlightBackgroundColor,
                           0.25)

                Label {
                    id: versionLabel

                    anchors.centerIn: parent

                    text: qsTr("Version %1").arg(
                              aboutPage.applicationVersion)

                    color: Theme.highlightColor
                    font.pixelSize: Theme.fontSizeSmall
                }
            }

            Label {
                x: Theme.horizontalPageMargin

                width: parent.width
                       - 2 * Theme.horizontalPageMargin

                text: qsTr("Developer: %1").arg(
                          aboutPage.applicationAuthor)

                color: Theme.primaryColor
                font.pixelSize: Theme.fontSizeMedium
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }

            Separator {
                width: parent.width
                color: Theme.highlightColor
                horizontalAlignment: Qt.AlignHCenter
            }

            SectionHeader {
                text: qsTr("Purpose")
            }

            Label {
                x: Theme.horizontalPageMargin

                width: parent.width
                       - 2 * Theme.horizontalPageMargin

                text: qsTr(
                          "MyDays Counter helps you organize important dates into folders and keep track of meaningful events.")

                color: Theme.primaryColor
                font.pixelSize: Theme.fontSizeMedium
                wrapMode: Text.WordWrap
            }

            Label {
                x: Theme.horizontalPageMargin

                width: parent.width
                       - 2 * Theme.horizontalPageMargin

                text: qsTr(
                          "The application shows how much time remains until a future event or how much time has elapsed since an important date.")

                color: Theme.secondaryColor
                font.pixelSize: Theme.fontSizeSmall
                wrapMode: Text.WordWrap
            }

            Label {
                x: Theme.horizontalPageMargin

                width: parent.width
                       - 2 * Theme.horizontalPageMargin

                text: qsTr(
                          "Events can be one-time events or yearly recurring events. A selected event can also be displayed on the home page and application cover.")

                color: Theme.secondaryColor
                font.pixelSize: Theme.fontSizeSmall
                wrapMode: Text.WordWrap
            }

            SectionHeader {
                text: qsTr("Features")
            }

            Column {
                x: Theme.horizontalPageMargin

                width: parent.width
                       - 2 * Theme.horizontalPageMargin

                spacing: Theme.paddingSmall

                Repeater {
                    model: [
                        qsTr("Organize important dates into folders"),
                        qsTr("Choose an emoji or symbol for each folder"),
                        qsTr("Add, edit and delete events"),
                        qsTr("Use event dates and optional times"),
                        qsTr("Track remaining and elapsed time"),
                        qsTr("Show time in days or detailed format"),
                        qsTr("Create yearly recurring events"),
                        qsTr("Select an event for the home page"),
                        qsTr("Show an event on the application cover"),
                        qsTr("Include or exclude today in calculations"),
                        qsTr("Show or hide past events"),
                        qsTr("Create local backups"),
                        qsTr("Restore the latest local backup"),
                        qsTr("Restore example content"),
                        qsTr("Store application data locally")
                    ]

                    delegate: Row {
                        width: parent.width
                        spacing: Theme.paddingSmall

                        Label {
                            width: Theme.iconSizeSmall
                            text: "\u2022"
                            color: Theme.highlightColor
                            horizontalAlignment: Text.AlignHCenter
                        }

                        Label {
                            width: parent.width
                                   - Theme.iconSizeSmall
                                   - parent.spacing

                            text: modelData
                            color: Theme.primaryColor
                            font.pixelSize: Theme.fontSizeSmall
                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }

            SectionHeader {
                text: qsTr("Date calculation")
            }

            Rectangle {
                x: Theme.horizontalPageMargin

                width: parent.width
                       - 2 * Theme.horizontalPageMargin

                height: calculationColumn.implicitHeight
                        + 2 * Theme.paddingMedium

                radius: Theme.paddingSmall

                color: Theme.rgba(
                           Theme.highlightBackgroundColor,
                           0.12)

                Column {
                    id: calculationColumn

                    x: Theme.paddingMedium
                    y: Theme.paddingMedium

                    width: parent.width
                           - 2 * Theme.paddingMedium

                    spacing: Theme.paddingSmall

                    Label {
                        width: parent.width
                        text: qsTr("Remaining and elapsed time")
                        color: Theme.highlightColor
                        font.pixelSize: Theme.fontSizeMedium
                        font.bold: true
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                    }

                    Label {
                        width: parent.width

                        text: qsTr(
                                  "MyDays Counter can display time as a number of days, as a detailed countdown or by using both formats.")

                        color: Theme.primaryColor
                        font.pixelSize: Theme.fontSizeSmall
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                    }

                    Label {
                        width: parent.width

                        text: qsTr(
                                  "A detailed countdown can include days, hours, minutes and seconds.")

                        color: Theme.secondaryColor
                        font.pixelSize: Theme.fontSizeSmall
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                    }
                }
            }

            SectionHeader {
                text: qsTr("Yearly events")
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin

                text: qsTr(
                          "A yearly event automatically uses its next yearly occurrence. This is useful for birthdays, anniversaries, holidays and other repeating dates.")

                color: Theme.primaryColor
                font.pixelSize: Theme.fontSizeSmall
                wrapMode: Text.WordWrap
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin

                text: qsTr(
                          "A yearly event set for 29 February is shown on 28 February in years that are not leap years.")

                color: Theme.secondaryColor
                font.pixelSize: Theme.fontSizeSmall
                wrapMode: Text.WordWrap
            }

            SectionHeader {
                text: qsTr("Home page event")
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin

                text: qsTr(
                          "An event can be selected from its context menu for display on the application home page and cover.")

                color: Theme.primaryColor
                font.pixelSize: Theme.fontSizeSmall
                wrapMode: Text.WordWrap
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin

                text: qsTr(
                          "The selected event shows its name, date and remaining or elapsed time.")

                color: Theme.secondaryColor
                font.pixelSize: Theme.fontSizeSmall
                wrapMode: Text.WordWrap
            }

            SectionHeader {
                text: qsTr("Local backups")
            }

            Rectangle {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin

                height: backupColumn.implicitHeight
                        + 2 * Theme.paddingMedium

                radius: Theme.paddingSmall

                color: Theme.rgba(
                           Theme.highlightBackgroundColor,
                           0.12)

                Column {
                    id: backupColumn

                    x: Theme.paddingMedium
                    y: Theme.paddingMedium

                    width: parent.width - 2 * Theme.paddingMedium
                    spacing: Theme.paddingSmall

                    Label {
                        width: parent.width

                        text: qsTr("Local backup storage")
                        color: Theme.highlightColor
                        font.pixelSize: Theme.fontSizeMedium
                        font.bold: true
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                    }

                    Label {
                        width: parent.width

                        text: qsTr(
                                  "The application stores up to five of the latest backups locally inside the application.")

                        color: Theme.primaryColor
                        font.pixelSize: Theme.fontSizeSmall
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                    }

                    Label {
                        width: parent.width

                        text: qsTr(
                                  "A local backup can be used to restore folders, events and application settings.")

                        color: Theme.secondaryColor
                        font.pixelSize: Theme.fontSizeSmall
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                    }
                }
            }

            SectionHeader {
                text: qsTr("Example content")
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin

                text: qsTr(
                          "Example folders and events can be restored from the settings page. Example content helps demonstrate how folders, events and countdowns work.")

                color: Theme.primaryColor
                font.pixelSize: Theme.fontSizeSmall
                wrapMode: Text.WordWrap
            }

            SectionHeader {
                text: qsTr("Privacy and storage")
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin

                text: qsTr(
                          "Folders, events, settings and backups are stored locally in the application-specific storage area on the device.")

                color: Theme.primaryColor
                font.pixelSize: Theme.fontSizeSmall
                wrapMode: Text.WordWrap
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin

                text: qsTr(
                          "MyDays Counter does not require calendar access or calendar synchronization.")

                color: Theme.primaryColor
                font.pixelSize: Theme.fontSizeSmall
                wrapMode: Text.WordWrap
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin

                text: qsTr(
                          "The application does not need an internet connection for date calculations or local data storage. Application data is not sent to external services.")

                color: Theme.secondaryColor
                font.pixelSize: Theme.fontSizeSmall
                wrapMode: Text.WordWrap
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin

                text: qsTr(
                          "Uninstalling the application or deleting its local data may remove all folders, events, settings and local backups.")

                color: Theme.secondaryColor
                font.pixelSize: Theme.fontSizeSmall
                wrapMode: Text.WordWrap
            }

            SectionHeader {
                text: qsTr("Important notice")
            }

            Rectangle {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin

                height: noticeLabel.implicitHeight
                        + 2 * Theme.paddingMedium

                radius: Theme.paddingSmall

                color: Theme.rgba(
                           Theme.highlightBackgroundColor,
                           0.15)

                Label {
                    id: noticeLabel

                    x: Theme.paddingMedium
                    y: Theme.paddingMedium

                    width: parent.width - 2 * Theme.paddingMedium

                    text: qsTr(
                              "The displayed day and time calculations depend on the event information entered by the user and on the date and time settings of the device.")

                    color: Theme.secondaryColor
                    font.pixelSize: Theme.fontSizeSmall
                    wrapMode: Text.WordWrap
                }
            }

            SectionHeader {
                text: qsTr("Origin")
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin

                text: qsTr(
                          "MyDays Counter is a European Sailfish OS application designed and developed in Finland.")

                color: Theme.primaryColor
                font.pixelSize: Theme.fontSizeMedium
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }

            Row {
                id: originRow

                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                spacing: Theme.paddingMedium

                /*
                 * Suomen lippu
                 */
                Column {
                    width: (originRow.width - originRow.spacing) / 2
                    spacing: Theme.paddingSmall

                    Item {
                        width: parent.width
                        height: Theme.itemSizeLarge

                        Rectangle {
                            id: finnishFlag

                            anchors.centerIn: parent

                            width: Math.min(
                                       parent.width - 2 * Theme.paddingSmall,
                                       Theme.itemSizeHuge)

                            height: width * 11 / 18
                            color: "#FFFFFF"

                            border {
                                width: 1
                                color: Theme.rgba(
                                           Theme.primaryColor,
                                           0.35)
                            }

                            /*
                             * Suomen lipun pystysuora sininen raita.
                             */
                            Rectangle {
                                x: parent.width * 5 / 18
                                y: 0

                                width: parent.width * 3 / 18
                                height: parent.height

                                color: "#003580"
                            }

                            /*
                             * Suomen lipun vaakasuora sininen raita.
                             */
                            Rectangle {
                                x: 0
                                y: parent.height * 4 / 11

                                width: parent.width
                                height: parent.height * 3 / 11

                                color: "#003580"
                            }
                        }
                    }

                    Label {
                        width: parent.width

                        text: qsTr("Finland")
                        color: Theme.primaryColor
                        font.pixelSize: Theme.fontSizeSmall
                        font.bold: true

                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                    }

                    Label {
                        width: parent.width

                        text: qsTr("Made in Finland")
                        color: Theme.secondaryColor
                        font.pixelSize: Theme.fontSizeTiny

                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                    }
                }

                /*
                 * Euroopan unionin lippu
                 */
                Column {
                    width: (originRow.width - originRow.spacing) / 2
                    spacing: Theme.paddingSmall

                    Item {
                        width: parent.width
                        height: Theme.itemSizeLarge

                        Rectangle {
                            id: europeanFlag

                            anchors.centerIn: parent

                            width: Math.min(
                                       parent.width - 2 * Theme.paddingSmall,
                                       Theme.itemSizeHuge)

                            height: width * 2 / 3
                            color: "#003399"

                            border {
                                width: 1
                                color: Theme.rgba(
                                           Theme.primaryColor,
                                           0.35)
                            }

                            /*
                             * EU-lipun 12 tähteä sijoitetaan ympyrään.
                             * Tähtien määrä ei riipu jäsenmaiden määrästä.
                             */
                            Repeater {
                                model: 12

                                delegate: Label {
                                    readonly property real angle:
                                        (index * 30 - 90) * Math.PI / 180

                                    readonly property real centerX:
                                        europeanFlag.width / 2

                                    readonly property real centerY:
                                        europeanFlag.height / 2

                                    readonly property real radiusX:
                                        europeanFlag.width * 0.27

                                    readonly property real radiusY:
                                        europeanFlag.height * 0.31

                                    text: "\u2605"
                                    color: "#FFCC00"

                                    font.pixelSize:
                                        Math.max(
                                            7,
                                            europeanFlag.height * 0.12)

                                    width: implicitWidth
                                    height: implicitHeight

                                    x: centerX
                                       + Math.cos(angle) * radiusX
                                       - width / 2

                                    y: centerY
                                       + Math.sin(angle) * radiusY
                                       - height / 2
                                }
                            }
                        }
                    }

                    Label {
                        width: parent.width

                        text: qsTr("European Union")
                        color: Theme.primaryColor
                        font.pixelSize: Theme.fontSizeSmall
                        font.bold: true

                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                    }

                    Label {
                        width: parent.width

                        text: qsTr("Made in Europe")
                        color: Theme.secondaryColor
                        font.pixelSize: Theme.fontSizeTiny

                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                    }
                }
            }

            SectionHeader {
                text: qsTr("Technical information")
            }

            DetailItem {
                label: qsTr("Application")
                value: aboutPage.applicationName
            }

            DetailItem {
                label: qsTr("Application ID")
                value: aboutPage.applicationTechnicalName
            }

            DetailItem {
                label: qsTr("Version")
                value: aboutPage.applicationVersion
            }

            DetailItem {
                label: qsTr("Developer")
                value: aboutPage.applicationAuthor
            }

            DetailItem {
                label: qsTr("Platform")
                value: aboutPage.applicationPlatform
            }

            DetailItem {
                label: qsTr("Storage")
                value: aboutPage.applicationStorage
            }

            DetailItem {
                label: qsTr("Languages")
                value: aboutPage.applicationLanguage
            }

            Item {
                width: parent.width
                height: Theme.paddingMedium
            }

            Separator {
                width: parent.width

                color: Theme.rgba(
                           Theme.highlightColor,
                           0.4)

                horizontalAlignment: Qt.AlignHCenter
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin

                text: qsTr(
                          "Important days deserve to be remembered.")

                horizontalAlignment: Text.AlignHCenter
                color: Theme.highlightColor
                font.pixelSize: Theme.fontSizeSmall
                font.italic: true
                wrapMode: Text.WordWrap
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin

                text: "\u00a9 "
                      + aboutPage.applicationYear
                      + " "
                      + aboutPage.applicationAuthor

                horizontalAlignment: Text.AlignHCenter
                color: Theme.secondaryColor
                font.pixelSize: Theme.fontSizeTiny
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin

                text: qsTr(
                          "Made in Finland \u2022 Made in Europe")

                horizontalAlignment: Text.AlignHCenter
                color: Theme.secondaryColor
                font.pixelSize: Theme.fontSizeTiny
                wrapMode: Text.WordWrap
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin

                text: aboutPage.applicationTechnicalName
                      + " "
                      + aboutPage.applicationVersion

                horizontalAlignment: Text.AlignHCenter
                color: Theme.secondaryColor
                font.pixelSize: Theme.fontSizeTiny
                wrapMode: Text.WordWrap
            }

            Item {
                width: parent.width
                height: Theme.paddingLarge
            }
        }
    }
}
