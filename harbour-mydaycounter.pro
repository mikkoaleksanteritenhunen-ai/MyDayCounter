TARGET = harbour-mydaycounter
TEMPLATE = app

QT += core qml quick

CONFIG += sailfishapp
CONFIG += sailfishapp_i18n

# Käännettävät C++-lähdetiedostot.
SOURCES += \
    $$PWD/src/main.cpp

# Sovelluksen QML-, JavaScript-, desktop-, RPM- ja muut lähdetiedostot.
DISTFILES += \
    $$PWD/harbour-mydaycounter.desktop \
    $$PWD/qml/harbour-mydaycounter.qml \
    $$PWD/qml/Database.js \
    $$PWD/qml/cover/CoverPage.qml \
    $$PWD/qml/pages/AboutPage.qml \
    $$PWD/qml/pages/Eventeditorpage.qml \
    $$PWD/qml/pages/Foldereditorpage.qml \
    $$PWD/qml/pages/Folderpage.qml \
    $$PWD/qml/pages/Frontpage.qml \
    $$PWD/qml/pages/Settingspage.qml \
    $$PWD/rpm/harbour-mydaycounter.changes \
    $$PWD/rpm/harbour-mydaycounter.changes.run.in \
    $$PWD/rpm/harbour-mydaycounter.spec \
    $$PWD/translations/harbour-mydaycounter-fi.ts \
    qml/pages/Eventdetailpage.qml \
    qml/pages/Quickcalculationpage.qml

# Sovelluskuvakkeiden koot.
SAILFISHAPP_ICONS = \
    86x86 \
    108x108 \
    128x128 \
    172x172

# Käännöstiedostot.
TRANSLATIONS += \
    $$PWD/translations/harbour-mydaycounter-fi.ts
