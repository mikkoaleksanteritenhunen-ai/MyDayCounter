import QtQuick 2.0
import Sailfish.Silica 1.0
import "../Database.js" as Database

Dialog {
    id: dialog

    property int folderId: -1

    property string selectedIcon: "★"
    property string selectedGroup: "all"
    property color selectedGroupColor: Theme.highlightColor

    property bool loading: true
    property string errorMessage: ""

    allowedOrientations: Orientation.All

    ListModel {
        id: categoryModel
    }

    ListModel {
        id: iconModel
    }

    canAccept: !dialog.loading
               && dialog.trimmedText(folderNameField.text).length > 0
               && dialog.trimmedText(dialog.selectedIcon).length > 0
               && dialog.selectedIcon.length <= 16

    function trimmedText(value) {
        return String(value || "")
                .replace(/^\s+|\s+$/g, "")
    }

    function categoryColor(groupId) {
        if (groupId === "general")
            return "#ffd54f"

        if (groupId === "time")
            return "#4fc3f7"

        if (groupId === "celebration")
            return "#f06292"

        if (groupId === "people")
            return "#ba68c8"

        if (groupId === "home")
            return "#ffb74d"

        if (groupId === "work")
            return "#90a4ae"

        if (groupId === "study")
            return "#7986cb"

        if (groupId === "health")
            return "#ef5350"

        if (groupId === "travel")
            return "#29b6f6"

        if (groupId === "world")
            return "#26a69a"

        if (groupId === "nature")
            return "#66bb6a"

        if (groupId === "animals")
            return "#8d6e63"

        if (groupId === "food")
            return "#ffa726"

        if (groupId === "sports")
            return "#42a5f5"

        if (groupId === "hobbies")
            return "#ab47bc"

        if (groupId === "shopping")
            return "#78909c"

        if (groupId === "other")
            return "#bdbdbd"

        return Theme.highlightColor
    }

    function addCategory(groupId, groupName) {
        categoryModel.append({
            groupId: groupId,
            groupName: groupName,
            groupColor: categoryColor(groupId)
        })
    }

    function initializeCategories() {
        categoryModel.clear()

        addCategory("all", qsTr("All"))
        addCategory("general", qsTr("General symbols"))
        addCategory("time", qsTr("Folders and time"))
        addCategory("celebration", qsTr("Celebrations"))
        addCategory("people", qsTr("People and family"))
        addCategory("home", qsTr("Home and buildings"))
        addCategory("work", qsTr("Work and money"))
        addCategory("study", qsTr("Study"))
        addCategory("health", qsTr("Health and wellbeing"))
        addCategory("travel", qsTr("Travel and transport"))
        addCategory("world", qsTr("World and holidays"))
        addCategory("nature", qsTr("Nature and weather"))
        addCategory("animals", qsTr("Animals"))
        addCategory("food", qsTr("Food and drink"))
        addCategory("sports", qsTr("Sports"))
        addCategory("hobbies", qsTr("Music and hobbies"))
        addCategory(
                    "shopping",
                    qsTr("Shopping and technology"))
        addCategory("other", qsTr("Other symbols"))
    }

    function allIcons() {
        return [
            {
                group: "general",
                values: [
                    "★", "☆", "♥", "♡", "●", "◆",
                    "✓", "✚", "⚑", "☀", "☁", "☂"
                ]
            },
            {
                group: "time",
                values: [
                    "📁", "📂", "📅", "📆", "🗓", "⏰",
                    "⌛", "⏳", "🔔", "📌", "📍", "✅"
                ]
            },
            {
                group: "celebration",
                values: [
                    "🎂", "🎉", "🎊", "🎁", "🎈", "🎀",
                    "🕯", "🥂", "🍾", "💍", "💐", "💌"
                ]
            },
            {
                group: "people",
                values: [
                    "👤", "👥", "👪", "👶", "🧒", "🧓",
                    "🤝", "👏", "💖", "💛", "💚", "💙"
                ]
            },
            {
                group: "home",
                values: [
                    "⌂", "🏠", "🏡", "🏢", "🏥", "🏫",
                    "🏦", "🏨", "🏰", "⛪", "🏛", "🏗"
                ]
            },
            {
                group: "work",
                values: [
                    "💼", "🗂", "📋", "📊", "📈", "📉",
                    "💰", "💳", "🧾", "🔑", "🔧", "⚙"
                ]
            },
            {
                group: "study",
                values: [
                    "📚", "📖", "📝", "✏", "🎓", "🏆",
                    "🥇", "🥈", "🥉", "💡", "🔬", "🔭"
                ]
            },
            {
                group: "health",
                values: [
                    "❤", "💊", "🩹", "🩺", "🌡", "🦷",
                    "👓", "🧘", "😴", "💧", "🧼", "🧴"
                ]
            },
            {
                group: "travel",
                values: [
                    "✈", "🚀", "🚗", "🚕", "🚌", "🚆",
                    "🚇", "🚲", "🏍", "🚢", "⛵", "🚁"
                ]
            },
            {
                group: "world",
                values: [
                    "🌍", "🌎", "🌏", "🗺", "🧭", "🧳",
                    "🏖", "🏝", "🌴", "⛺", "🏕", "⛰"
                ]
            },
            {
                group: "nature",
                values: [
                    "🌹", "🌻", "🌷", "🌸", "🌺", "🌲",
                    "🌳", "🍀", "🍂", "🌙", "🌈", "❄"
                ]
            },
            {
                group: "animals",
                values: [
                    "🐶", "🐱", "🐾", "🐰", "🐹", "🐴",
                    "🐦", "🦆", "🦋", "🐝", "🐠", "🐢"
                ]
            },
            {
                group: "food",
                values: [
                    "☕", "🍵", "🥤", "🍽", "🍴", "🍰",
                    "🍕", "🍔", "🥗", "🍎", "🍓", "🍫"
                ]
            },
            {
                group: "sports",
                values: [
                    "⚽", "🏀", "🏈", "🏒", "🎾", "🏐",
                    "🏓", "🏸", "⛳", "🎿", "🏊", "🏃"
                ]
            },
            {
                group: "hobbies",
                values: [
                    "♫", "🎵", "🎸", "🎹", "🎤", "🎧",
                    "🎬", "📷", "🎨", "🎮", "🎲", "🧩"
                ]
            },
            {
                group: "shopping",
                values: [
                    "🛒", "🛍", "👕", "👟", "🎯", "📦",
                    "✉", "📧", "📞", "💻", "📱", "🖥"
                ]
            },
            {
                group: "other",
                values: [
                    "🔥", "⚡", "💎", "🔒", "🔓", "🔍",
                    "❗", "❓", "➕", "➖", "♻", "🚩"
                ]
            }
        ]
    }

    function indexOfValue(values, value) {
        if (!values)
            return -1

        for (var i = 0; i < values.length; i += 1) {
            if (String(values[i]) === String(value))
                return i
        }

        return -1
    }

    function groupForIcon(iconValue) {
        var value = trimmedText(iconValue)
        var groups = allIcons()

        for (var groupIndex = 0;
             groupIndex < groups.length;
             groupIndex += 1) {
            var group = groups[groupIndex]

            if (indexOfValue(
                        group.values,
                        value) >= 0) {
                return group.group
            }
        }

        return "other"
    }

    function categoryIndex(groupId) {
        for (var i = 0;
             i < categoryModel.count;
             i += 1) {
            if (categoryModel.get(i).groupId === groupId)
                return i
        }

        return 0
    }

    function rebuildIconModel(groupId) {
        iconModel.clear()

        selectedGroup = groupId || "all"
        selectedGroupColor =
                categoryColor(selectedGroup)

        var groups = allIcons()

        for (var groupIndex = 0;
             groupIndex < groups.length;
             groupIndex += 1) {
            var group = groups[groupIndex]

            if (selectedGroup !== "all"
                    && group.group !== selectedGroup) {
                continue
            }

            for (var iconIndex = 0;
                 iconIndex < group.values.length;
                 iconIndex += 1) {
                iconModel.append({
                    iconValue:
                        group.values[iconIndex],

                    iconGroup:
                        group.group,

                    iconColor:
                        categoryColor(group.group)
                })
            }
        }
    }

    function selectIcon(iconValue, iconGroup) {
        var value = trimmedText(iconValue)

        if (value.length === 0 || value.length > 16)
            return

        selectedIcon = value

        var group = iconGroup
                ? String(iconGroup)
                : groupForIcon(value)

        selectedGroupColor =
                categoryColor(group)

        errorMessage = ""

        /*
         * Valmis kuvake ja oma emoji erotetaan toisistaan.
         */
        if (customIconField.text.length > 0)
            customIconField.text = ""
    }

    function selectCustomIcon(iconValue) {
        var value = trimmedText(iconValue)

        if (value.length === 0)
            return

        if (value.length > 16) {
            errorMessage =
                    qsTr("The custom icon is too long")
            return
        }

        selectedIcon = value
        selectedGroup = "other"
        selectedGroupColor =
                categoryColor("other")

        errorMessage = ""
    }

    function loadFolder() {
        if (folderId < 0)
            return

        var folder = Database.getFolder(folderId)

        if (!folder) {
            errorMessage =
                    qsTr("Folder could not be loaded")
            return
        }

        folderNameField.text =
                String(folder.name || "")

        if (folder.icon !== undefined
                && folder.icon !== null
                && String(folder.icon).length > 0) {
            selectedIcon = String(folder.icon)
        }

        /*
         * Tunnistetaan tallennetun kuvakkeen ryhmä, jotta
         * esikatselun väri ja ComboBox ovat oikeita.
         */
        var loadedGroup =
                groupForIcon(selectedIcon)

        selectedGroup = loadedGroup
        selectedGroupColor =
                categoryColor(loadedGroup)

        var groupIndex =
                categoryIndex(loadedGroup)

        groupCombo.currentIndex = groupIndex
        rebuildIconModel(loadedGroup)
    }

    function saveFolder() {
        var name =
                trimmedText(folderNameField.text)

        var icon =
                trimmedText(selectedIcon)

        errorMessage = ""

        if (name.length === 0) {
            errorMessage =
                    qsTr("Enter a folder name")
            return false
        }

        if (icon.length === 0)
            icon = "★"

        if (icon.length > 16) {
            errorMessage =
                    qsTr("The custom icon is too long")
            return false
        }

        try {
            var result = folderId < 0
                    ? Database.addFolder(
                          name,
                          icon)
                    : Database.updateFolder(
                          folderId,
                          name,
                          icon)

            if (result === false
                    || result === null
                    || result === undefined) {
                errorMessage =
                        qsTr("Folder could not be saved")
                return false
            }

            return true
        } catch (error) {
            console.log(
                        "Foldereditorpage: Saving failed: "
                        + error)

            errorMessage =
                    qsTr("Folder could not be saved")

            return false
        }
    }

    Component.onCompleted: {
        initializeCategories()
        rebuildIconModel("all")

        try {
            Database.initialize()
            loadFolder()
        } catch (error) {
            console.log(
                        "Foldereditorpage: Initialization failed: "
                        + error)

            errorMessage =
                    qsTr("Database could not be opened")
        }

        loading = false
    }

    onAccepted: {
        if (!saveFolder()) {
            console.log(
                        "Foldereditorpage: Folder was not saved")
        }
    }

    SilicaFlickable {
        id: flickable

        anchors.fill: parent

        contentHeight:
            contentColumn.height
            + Theme.paddingLarge

        VerticalScrollDecorator {
        }

        Column {
            id: contentColumn

            width: dialog.width
            spacing: Theme.paddingLarge

            DialogHeader {
                title:
                    dialog.folderId < 0
                    ? qsTr("Add folder")
                    : qsTr("Edit folder")

                acceptText: qsTr("Save")
                cancelText: qsTr("Cancel")
            }

            TextField {
                id: folderNameField

                width: parent.width

                label: qsTr("Folder name")
                placeholderText:
                    qsTr("Enter folder name")

                inputMethodHints:
                    Qt.ImhNoPredictiveText

                maximumLength: 100

                EnterKey.iconSource:
                    "image://theme/icon-m-enter-close"

                EnterKey.onClicked:
                    focus = false

                onTextChanged: {
                    if (dialog.errorMessage.length > 0)
                        dialog.errorMessage = ""
                }
            }

            Label {
                visible:
                    dialog.errorMessage.length > 0

                x: Theme.horizontalPageMargin

                width:
                    parent.width
                    - 2 * Theme.horizontalPageMargin

                text: dialog.errorMessage
                color: Theme.errorColor

                font.pixelSize:
                    Theme.fontSizeSmall

                horizontalAlignment:
                    Text.AlignHCenter

                wrapMode: Text.WordWrap
            }

            SectionHeader {
                text: qsTr("Folder appearance")
            }

            Rectangle {
                width: Theme.itemSizeHuge
                height: Theme.itemSizeHuge

                anchors.horizontalCenter:
                    parent.horizontalCenter

                radius: width / 2

                color:
                    Theme.rgba(
                        dialog.selectedGroupColor,
                        0.18)

                border.width: 2

                border.color:
                    dialog.selectedGroupColor

                Label {
                    anchors.centerIn: parent

                    text: dialog.selectedIcon
                    color: Theme.primaryColor

                    font.pixelSize:
                        Theme.fontSizeHuge
                }
            }

            Label {
                x: Theme.horizontalPageMargin

                width:
                    parent.width
                    - 2 * Theme.horizontalPageMargin

                text:
                    folderNameField.text.length > 0
                    ? qsTr("%1 folder")
                      .arg(
                          dialog.trimmedText(
                              folderNameField.text))
                    : qsTr("Folder preview")

                color: Theme.secondaryColor

                font.pixelSize:
                    Theme.fontSizeSmall

                horizontalAlignment:
                    Text.AlignHCenter

                wrapMode: Text.WordWrap
            }

            TextField {
                id: customIconField

                width: parent.width

                label: qsTr("Custom emoji")

                placeholderText:
                    qsTr("Enter or paste an emoji")

                inputMethodHints:
                    Qt.ImhNoPredictiveText

                maximumLength: 16

                EnterKey.iconSource:
                    "image://theme/icon-m-enter-close"

                EnterKey.onClicked:
                    focus = false

                onTextChanged: {
                    if (dialog.loading)
                        return

                    var value =
                            dialog.trimmedText(text)

                    if (value.length > 0)
                        dialog.selectCustomIcon(value)
                }
            }

            ComboBox {
                id: groupCombo

                width: parent.width
                label: qsTr("Icon group")
                currentIndex: 0

                menu: ContextMenu {
                    Repeater {
                        model: categoryModel

                        MenuItem {
                            text: groupName
                        }
                    }
                }

                onCurrentIndexChanged: {
                    if (dialog.loading)
                        return

                    if (currentIndex >= 0
                            && currentIndex
                               < categoryModel.count) {
                        var category =
                                categoryModel.get(
                                    currentIndex)

                        dialog.rebuildIconModel(
                                    category.groupId)
                    }
                }
            }

            Label {
                x: Theme.horizontalPageMargin

                width:
                    parent.width
                    - 2 * Theme.horizontalPageMargin

                text:
                    groupCombo.currentIndex >= 0
                    && groupCombo.currentIndex
                       < categoryModel.count
                    ? qsTr("Showing: %1 (%2 icons)")
                      .arg(
                          categoryModel.get(
                              groupCombo.currentIndex)
                          .groupName)
                      .arg(iconModel.count)
                    : qsTr("Choose a group")

                color:
                    dialog.selectedGroupColor

                font.pixelSize:
                    Theme.fontSizeSmall

                horizontalAlignment:
                    Text.AlignHCenter

                wrapMode: Text.WordWrap
            }

            Grid {
                id: iconGrid

                width:
                    parent.width
                    - 2 * Theme.horizontalPageMargin

                anchors.horizontalCenter:
                    parent.horizontalCenter

                columns: 5
                spacing: Theme.paddingSmall

                Repeater {
                    model: iconModel

                    delegate: BackgroundItem {
                        id: iconItem

                        width:
                            (iconGrid.width
                             - (iconGrid.columns - 1)
                             * iconGrid.spacing)
                            / iconGrid.columns

                        height: Theme.itemSizeMedium

                        onClicked: {
                            dialog.selectIcon(
                                        iconValue,
                                        iconGroup)
                        }

                        Rectangle {
                            anchors.fill: parent

                            anchors.margins:
                                Theme.paddingSmall

                            radius:
                                Theme.paddingSmall

                            color:
                                dialog.selectedIcon === iconValue
                                ? Theme.rgba(
                                      iconColor,
                                      0.28)
                                : iconItem.highlighted
                                  ? Theme.rgba(
                                        iconColor,
                                        0.16)
                                  : Theme.rgba(
                                        iconColor,
                                        0.07)

                            border.width:
                                dialog.selectedIcon === iconValue
                                ? 2
                                : 1

                            border.color:
                                dialog.selectedIcon === iconValue
                                ? iconColor
                                : Theme.rgba(
                                      iconColor,
                                      0.45)
                        }

                        Label {
                            anchors.centerIn: parent

                            text: iconValue
                            color: Theme.primaryColor

                            font.pixelSize:
                                Theme.fontSizeLarge
                        }
                    }
                }
            }

            Label {
                x: Theme.horizontalPageMargin

                width:
                    parent.width
                    - 2 * Theme.horizontalPageMargin

                text: qsTr(
                          "Emoji appearance depends on the fonts available on the device. "
                          + "The colored background and border show the icon category.")

                color: Theme.secondaryColor

                font.pixelSize:
                    Theme.fontSizeSmall

                horizontalAlignment:
                    Text.AlignHCenter

                wrapMode: Text.WordWrap
            }

            Item {
                width: parent.width
                height: Theme.paddingLarge
            }
        }
    }
}
