.pragma library

.import QtQuick.LocalStorage 2.0 as Sql

var databaseName = "MyDayCounterDatabase"
var databaseVersion = "1.0"
var databaseDescription = "MyDays Counter local database"
var estimatedSize = 4000000
var initialized = false

function database() {
    return Sql.LocalStorage.openDatabaseSync(
                databaseName,
                databaseVersion,
                databaseDescription,
                estimatedSize)
}

function safeString(value) {
    return value === undefined || value === null
            ? ""
            : String(value)
}

function trimmedString(value) {
    return safeString(value).replace(/^\s+|\s+$/g, "")
}

function validId(value) {
    var id = parseInt(value, 10)
    return isNaN(id) ? -1 : id
}

function normalizeCalculationMode(value) {
    var mode = safeString(value)

    return mode === "until"
            || mode === "since"
            || mode === "both"
            ? mode
            : "both"
}

function normalizeCountdownPrecision(value) {
    var precision = safeString(value).toLowerCase()

    if (precision === "minutes")
        return "minutes"

    if (precision === "seconds")
        return "seconds"

    return "automatic"
}

function initialize() {
    if (initialized)
        return true

    var db = database()

    try {
        db.transaction(function(tx) {
            tx.executeSql(
                        "CREATE TABLE IF NOT EXISTS folders (" +
                        "id INTEGER PRIMARY KEY AUTOINCREMENT, " +
                        "name TEXT NOT NULL, " +
                        "icon TEXT NOT NULL DEFAULT '', " +
                        "position INTEGER NOT NULL DEFAULT 0" +
                        ")")

            tx.executeSql(
                        "CREATE TABLE IF NOT EXISTS events (" +
                        "id INTEGER PRIMARY KEY AUTOINCREMENT, " +
                        "folder_id INTEGER NOT NULL, " +
                        "name TEXT NOT NULL, " +
                        "event_date TEXT NOT NULL, " +
                        "event_time TEXT NOT NULL DEFAULT '', " +
                        "repeat_yearly INTEGER NOT NULL DEFAULT 0, " +
                        "calculation_mode TEXT NOT NULL DEFAULT 'both', " +
                        "notes TEXT NOT NULL DEFAULT '', " +
                        "external_id TEXT NOT NULL DEFAULT '', " +
                        "image_path TEXT NOT NULL DEFAULT ''" +
                        ")")

            tx.executeSql(
                        "CREATE TABLE IF NOT EXISTS settings (" +
                        "setting_key TEXT PRIMARY KEY, " +
                        "setting_value TEXT" +
                        ")")

            tx.executeSql(
                        "CREATE TABLE IF NOT EXISTS backups (" +
                        "id INTEGER PRIMARY KEY AUTOINCREMENT, " +
                        "created_at TEXT NOT NULL, " +
                        "backup_data TEXT NOT NULL" +
                        ")")

            ensureColumn(
                        tx,
                        "folders",
                        "icon",
                        "TEXT NOT NULL DEFAULT ''")

            ensureColumn(
                        tx,
                        "folders",
                        "position",
                        "INTEGER NOT NULL DEFAULT 0")

            ensureColumn(
                        tx,
                        "events",
                        "event_time",
                        "TEXT NOT NULL DEFAULT ''")

            ensureColumn(
                        tx,
                        "events",
                        "repeat_yearly",
                        "INTEGER NOT NULL DEFAULT 0")

            ensureColumn(
                        tx,
                        "events",
                        "calculation_mode",
                        "TEXT NOT NULL DEFAULT 'both'")

            ensureColumn(
                        tx,
                        "events",
                        "notes",
                        "TEXT NOT NULL DEFAULT ''")

            ensureColumn(
                        tx,
                        "events",
                        "external_id",
                        "TEXT NOT NULL DEFAULT ''")

            ensureColumn(
                        tx,
                        "events",
                        "image_path",
                        "TEXT NOT NULL DEFAULT ''")

            tx.executeSql(
                        "UPDATE folders " +
                        "SET icon = COALESCE(icon, '')")

            tx.executeSql(
                        "UPDATE folders " +
                        "SET position = COALESCE(position, 0)")

            tx.executeSql(
                        "UPDATE events " +
                        "SET event_time = COALESCE(event_time, '')")

            tx.executeSql(
                        "UPDATE events " +
                        "SET repeat_yearly = COALESCE(repeat_yearly, 0)")

            tx.executeSql(
                        "UPDATE events " +
                        "SET notes = COALESCE(notes, '')")

            tx.executeSql(
                        "UPDATE events " +
                        "SET external_id = COALESCE(external_id, '')")

            tx.executeSql(
                        "UPDATE events " +
                        "SET image_path = COALESCE(image_path, '')")

            tx.executeSql(
                        "UPDATE events " +
                        "SET calculation_mode = 'both' " +
                        "WHERE calculation_mode IS NULL " +
                        "OR calculation_mode = '' " +
                        "OR calculation_mode NOT IN " +
                        "('both', 'since', 'until')")

            ensureDefaultSettings(tx)
            migrateCountdownPrecision(tx)
        })

        initialized = true

        var examplesInitialized = getSetting(
                    "exampleContentInitialized",
                    "")

        if (safeString(examplesInitialized) !== "true") {
            try {
                db.transaction(function(tx) {
                    createExampleContent(tx)

                    setSettingInTransaction(
                                tx,
                                "exampleContentInitialized",
                                "true")
                })
            } catch (exampleError) {
                console.log(
                            "Database: Example content creation failed: "
                            + exampleError)
            }
        }

        return true
    } catch (error) {
        initialized = false

        console.log(
                    "Database: Initialization failed: "
                    + error)

        throw error
    }
}

function ensureColumn(tx, tableName, columnName, definition) {
    var result = tx.executeSql(
                "PRAGMA table_info(" + tableName + ")")

    for (var i = 0; i < result.rows.length; i += 1) {
        if (safeString(result.rows.item(i).name) === columnName)
            return
    }

    tx.executeSql(
                "ALTER TABLE "
                + tableName
                + " ADD COLUMN "
                + columnName
                + " "
                + definition)
}

function ensureDefaultSetting(tx, key, value) {
    tx.executeSql(
                "INSERT OR IGNORE INTO settings " +
                "(setting_key, setting_value) " +
                "VALUES (?, ?)",
                [
                    String(key),
                    String(value)
                ])
}

function ensureDefaultSettings(tx) {
    ensureDefaultSetting(tx, "timeDisplayMode", "both")
    ensureDefaultSetting(tx, "homeEventMode", "next")
    ensureDefaultSetting(tx, "selectedHomeEventId", "-1")
    ensureDefaultSetting(tx, "showNextEvent", "true")
    ensureDefaultSetting(tx, "showEventCount", "true")
    ensureDefaultSetting(tx, "showPastEvents", "true")
    ensureDefaultSetting(tx, "includeToday", "false")

    // Säilytetään vanha asetus yhteensopivuuden vuoksi.
    ensureDefaultSetting(tx, "showSeconds", "false")

    // Uusi arvo: automatic, minutes tai seconds.
    ensureDefaultSetting(
                tx,
                "countdownPrecision",
                "automatic")

    // Etusivun kolme tapahtumapaikkaa.
    ensureDefaultSetting(
                tx,
                "homeEventSlot1Mode",
                "next")

    ensureDefaultSetting(
                tx,
                "homeEventSlot1EventId",
                "-1")

    ensureDefaultSetting(
                tx,
                "homeEventSlot2EventId",
                "-1")

    ensureDefaultSetting(
                tx,
                "homeEventSlot3EventId",
                "-1")
}

function migrateCountdownPrecision(tx) {
    var result = tx.executeSql(
                "SELECT setting_value " +
                "FROM settings " +
                "WHERE setting_key = 'countdownPrecision'")

    if (result.rows.length > 0) {
        var currentValue = normalizeCountdownPrecision(
                    result.rows.item(0).setting_value)

        setSettingInTransaction(
                    tx,
                    "countdownPrecision",
                    currentValue)

        return
    }

    var oldResult = tx.executeSql(
                "SELECT setting_value " +
                "FROM settings " +
                "WHERE setting_key = 'showSeconds'")

    var precision = "automatic"

    if (oldResult.rows.length > 0) {
        var oldValue = safeString(
                    oldResult.rows.item(0).setting_value)
                    .toLowerCase()

        if (oldValue === "true" || oldValue === "1")
            precision = "seconds"
        else if (oldValue === "false" || oldValue === "0")
            precision = "minutes"
    }

    setSettingInTransaction(
                tx,
                "countdownPrecision",
                precision)
}

function setDefaultSettings(tx) {
    setSettingInTransaction(tx, "timeDisplayMode", "both")
    setSettingInTransaction(tx, "homeEventMode", "next")
    setSettingInTransaction(tx, "selectedHomeEventId", "-1")
    setSettingInTransaction(tx, "showNextEvent", "true")
    setSettingInTransaction(tx, "showEventCount", "true")
    setSettingInTransaction(tx, "showPastEvents", "true")
    setSettingInTransaction(tx, "includeToday", "false")
    setSettingInTransaction(tx, "showSeconds", "false")

    setSettingInTransaction(
                tx,
                "countdownPrecision",
                "automatic")

    setSettingInTransaction(
                tx,
                "homeEventSlot1Mode",
                "next")

    setSettingInTransaction(
                tx,
                "homeEventSlot1EventId",
                "-1")

    setSettingInTransaction(
                tx,
                "homeEventSlot2EventId",
                "-1")

    setSettingInTransaction(
                tx,
                "homeEventSlot3EventId",
                "-1")

    setSettingInTransaction(
                tx,
                "exampleContentInitialized",
                "true")
}

function setSettingInTransaction(tx, key, value) {
    tx.executeSql(
                "INSERT OR REPLACE INTO settings " +
                "(setting_key, setting_value) " +
                "VALUES (?, ?)",
                [
                    String(key),
                    String(value)
                ])
}

function createExampleContent(tx) {
    var birthdaysId = ensureFolder(
                tx,
                "Birthdays",
                "🎂",
                1)

    var anniversariesId = ensureFolder(
                tx,
                "Anniversaries",
                "💍",
                2)

    var holidaysId = ensureFolder(
                tx,
                "Holidays",
                "☀",
                3)

    var importantDaysId = ensureFolder(
                tx,
                "Important days",
                "★",
                4)

    ensureExampleEvent(
                tx,
                birthdaysId,
                "Alex's birthday",
                "1992-08-12",
                "",
                1,
                "both")

    ensureExampleEvent(
                tx,
                birthdaysId,
                "Jamie's birthday",
                "1988-11-04",
                "",
                1,
                "both")

    ensureExampleEvent(
                tx,
                anniversariesId,
                "Wedding anniversary",
                "2010-06-15",
                "",
                1,
                "both")

    ensureExampleEvent(
                tx,
                holidaysId,
                "Summer holiday",
                "2027-08-20",
                "",
                0,
                "until")

    ensureExampleEvent(
                tx,
                importantDaysId,
                "New job anniversary",
                "2019-10-03",
                "",
                1,
                "both")
}

function ensureFolder(tx, name, icon, position) {
    var result = tx.executeSql(
                "SELECT id FROM folders " +
                "WHERE name = ? LIMIT 1",
                [name])

    if (result.rows.length > 0)
        return Number(result.rows.item(0).id)

    result = tx.executeSql(
                "INSERT INTO folders " +
                "(name, icon, position) " +
                "VALUES (?, ?, ?)",
                [
                    name,
                    safeString(icon),
                    Number(position)
                ])

    return Number(result.insertId)
}

function ensureExampleEvent(
        tx,
        folderId,
        name,
        eventDate,
        eventTime,
        repeatYearly,
        mode) {

    var validFolderId = validId(folderId)
    var validName = trimmedString(name)
    var validDate = safeString(eventDate)
    var validTime = safeString(eventTime)
    var validMode = normalizeCalculationMode(mode)

    if (validFolderId < 0
            || validName.length === 0
            || parseDate(validDate) === null) {
        return false
    }

    var result = tx.executeSql(
                "SELECT id FROM events " +
                "WHERE folder_id = ? " +
                "AND name = ? " +
                "AND event_date = ? " +
                "LIMIT 1",
                [
                    validFolderId,
                    validName,
                    validDate
                ])

    if (result.rows.length > 0)
        return true

    tx.executeSql(
                "INSERT INTO events (" +
                "folder_id, " +
                "name, " +
                "event_date, " +
                "event_time, " +
                "repeat_yearly, " +
                "calculation_mode, " +
                "notes, " +
                "external_id, " +
                "image_path" +
                ") VALUES (?, ?, ?, ?, ?, ?, '', '', '')",
                [
                    validFolderId,
                    validName,
                    validDate,
                    validTime,
                    repeatYearly ? 1 : 0,
                    validMode
                ])

    return true
}

function getFolders() {
    initialize()

    var folders = []

    database().readTransaction(function(tx) {
        var result = tx.executeSql(
                    "SELECT " +
                    "f.id, " +
                    "f.name, " +
                    "f.icon, " +
                    "f.position, " +
                    "COUNT(e.id) AS event_count " +
                    "FROM folders f " +
                    "LEFT JOIN events e " +
                    "ON e.folder_id = f.id " +
                    "GROUP BY " +
                    "f.id, f.name, f.icon, f.position " +
                    "ORDER BY f.position, f.id")

        for (var i = 0; i < result.rows.length; i += 1) {
            var row = result.rows.item(i)

            folders.push({
                folderId: Number(row.id),
                folderName: safeString(row.name),
                folderIcon: safeString(row.icon),
                eventCount: Number(row.event_count || 0)
            })
        }
    })

    return folders
}

function getFolder(folderId) {
    initialize()

    var id = validId(folderId)

    if (id < 0)
        return null

    var folder = null

    database().readTransaction(function(tx) {
        var result = tx.executeSql(
                    "SELECT id, name, icon, position " +
                    "FROM folders WHERE id = ?",
                    [id])

        if (result.rows.length > 0)
            folder = result.rows.item(0)
    })

    return folder
}

function addFolder(name, icon) {
    initialize()

    var value = trimmedString(name)

    if (!value)
        return false

    var id = -1

    database().transaction(function(tx) {
        var positionResult = tx.executeSql(
                    "SELECT COALESCE(MAX(position), 0) + 1 " +
                    "AS new_position FROM folders")

        var result = tx.executeSql(
                    "INSERT INTO folders " +
                    "(name, icon, position) " +
                    "VALUES (?, ?, ?)",
                    [
                        value,
                        safeString(icon) || "★",
                        Number(
                            positionResult.rows.item(0)
                            .new_position)
                    ])

        id = Number(result.insertId)
    })

    return id
}

function updateFolder(folderId, name, icon) {
    initialize()

    var id = validId(folderId)
    var value = trimmedString(name)

    if (id < 0 || !value)
        return false

    var changed = 0

    database().transaction(function(tx) {
        var result = tx.executeSql(
                    "UPDATE folders " +
                    "SET name = ?, icon = ? " +
                    "WHERE id = ?",
                    [
                        value,
                        safeString(icon) || "★",
                        id
                    ])

        changed = Number(result.rowsAffected || 0)
    })

    return changed > 0
}

function deleteFolder(folderId) {
    initialize()

    var id = validId(folderId)

    if (id < 0)
        return false

    var changed = 0

    database().transaction(function(tx) {
        var ids = tx.executeSql(
                    "SELECT id FROM events " +
                    "WHERE folder_id = ?",
                    [id])

        for (var i = 0; i < ids.rows.length; i += 1) {
            clearHomeEventIfSelectedInTransaction(
                        tx,
                        Number(ids.rows.item(i).id))
        }

        tx.executeSql(
                    "DELETE FROM events " +
                    "WHERE folder_id = ?",
                    [id])

        var result = tx.executeSql(
                    "DELETE FROM folders " +
                    "WHERE id = ?",
                    [id])

        changed = Number(result.rowsAffected || 0)
    })

    return changed > 0
}

/*
 * imagePath on valinnainen viimeinen parametri.
 *
 * Vanhat addEvent-kutsut toimivat edelleen ilman imagePath-arvoa.
 */
function addEvent(
        folderId,
        name,
        eventDate,
        repeatYearly,
        calculationMode,
        notes,
        eventTime,
        externalId,
        imagePath) {

    initialize()

    var folder = validId(folderId)
    var eventName = trimmedString(name)
    var dateValue = safeString(eventDate)
    var timeValue = safeString(eventTime)
    var notesValue = safeString(notes)
    var externalValue = safeString(externalId)
    var imageValue = safeString(imagePath)
    var modeValue = normalizeCalculationMode(
                calculationMode)

    if (folder < 0
            || eventName.length === 0
            || parseDate(dateValue) === null) {
        return false
    }

    var id = -1

    database().transaction(function(tx) {
        var folderResult = tx.executeSql(
                    "SELECT id FROM folders " +
                    "WHERE id = ?",
                    [folder])

        if (folderResult.rows.length === 0)
            throw new Error("Folder does not exist")

        var result = tx.executeSql(
                    "INSERT INTO events (" +
                    "folder_id, " +
                    "name, " +
                    "event_date, " +
                    "event_time, " +
                    "repeat_yearly, " +
                    "calculation_mode, " +
                    "notes, " +
                    "external_id, " +
                    "image_path" +
                    ") VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)",
                    [
                        folder,
                        eventName,
                        dateValue,
                        timeValue,
                        repeatYearly ? 1 : 0,
                        modeValue,
                        notesValue,
                        externalValue,
                        imageValue
                    ])

        id = Number(result.insertId)
    })

    return id
}

/*
 * imagePath on valinnainen viimeinen parametri.
 *
 * Jos imagePath-parametria ei anneta, vanha kuva säilytetään.
 * Jos imagePath on "", tapahtuman kuva poistetaan.
 */
function updateEvent(
        eventId,
        folderId,
        name,
        eventDate,
        repeatYearly,
        calculationMode,
        notes,
        eventTime,
        externalId,
        imagePath) {

    initialize()

    var id = validId(eventId)
    var folder = validId(folderId)
    var eventName = trimmedString(name)
    var dateValue = safeString(eventDate)
    var timeValue = safeString(eventTime)
    var notesValue = safeString(notes)
    var externalValue = safeString(externalId)
    var modeValue = normalizeCalculationMode(
                calculationMode)

    if (id < 0
            || folder < 0
            || eventName.length === 0
            || parseDate(dateValue) === null) {
        return false
    }

    var changed = 0

    database().transaction(function(tx) {
        var folderResult = tx.executeSql(
                    "SELECT id FROM folders " +
                    "WHERE id = ?",
                    [folder])

        if (folderResult.rows.length === 0)
            throw new Error("Folder does not exist")

        var updateImage =
                imagePath !== undefined
                && imagePath !== null

        var result

        if (updateImage) {
            result = tx.executeSql(
                        "UPDATE events SET " +
                        "folder_id = ?, " +
                        "name = ?, " +
                        "event_date = ?, " +
                        "event_time = ?, " +
                        "repeat_yearly = ?, " +
                        "calculation_mode = ?, " +
                        "notes = ?, " +
                        "external_id = ?, " +
                        "image_path = ? " +
                        "WHERE id = ?",
                        [
                            folder,
                            eventName,
                            dateValue,
                            timeValue,
                            repeatYearly ? 1 : 0,
                            modeValue,
                            notesValue,
                            externalValue,
                            safeString(imagePath),
                            id
                        ])
        } else {
            result = tx.executeSql(
                        "UPDATE events SET " +
                        "folder_id = ?, " +
                        "name = ?, " +
                        "event_date = ?, " +
                        "event_time = ?, " +
                        "repeat_yearly = ?, " +
                        "calculation_mode = ?, " +
                        "notes = ?, " +
                        "external_id = ? " +
                        "WHERE id = ?",
                        [
                            folder,
                            eventName,
                            dateValue,
                            timeValue,
                            repeatYearly ? 1 : 0,
                            modeValue,
                            notesValue,
                            externalValue,
                            id
                        ])
        }

        changed = Number(result.rowsAffected || 0)
    })

    return changed > 0
}

function updateEventImage(eventId, imagePath) {
    initialize()

    var id = validId(eventId)

    if (id < 0)
        return false

    var changed = 0

    database().transaction(function(tx) {
        var result = tx.executeSql(
                    "UPDATE events " +
                    "SET image_path = ? " +
                    "WHERE id = ?",
                    [
                        safeString(imagePath),
                        id
                    ])

        changed = Number(result.rowsAffected || 0)
    })

    return changed > 0
}

function removeEventImage(eventId) {
    return updateEventImage(eventId, "")
}

function getEventImagePath(eventId) {
    initialize()

    var id = validId(eventId)

    if (id < 0)
        return ""

    var imagePath = ""

    database().readTransaction(function(tx) {
        var result = tx.executeSql(
                    "SELECT image_path " +
                    "FROM events " +
                    "WHERE id = ?",
                    [id])

        if (result.rows.length > 0) {
            imagePath = safeString(
                        result.rows.item(0).image_path)
        }
    })

    return imagePath
}

function getEvent(eventId) {
    initialize()

    var id = validId(eventId)

    if (id < 0)
        return null

    var eventData = null

    database().readTransaction(function(tx) {
        var result = tx.executeSql(
                    "SELECT " +
                    "e.id, " +
                    "e.folder_id, " +
                    "e.name, " +
                    "e.event_date, " +
                    "e.event_time, " +
                    "e.repeat_yearly, " +
                    "e.calculation_mode, " +
                    "e.notes, " +
                    "e.external_id, " +
                    "e.image_path, " +
                    "f.name AS folder_name, " +
                    "f.icon AS folder_icon " +
                    "FROM events e " +
                    "LEFT JOIN folders f " +
                    "ON f.id = e.folder_id " +
                    "WHERE e.id = ?",
                    [id])

        if (result.rows.length > 0)
            eventData = result.rows.item(0)
    })

    return eventData
}

function getEvents(folderId) {
    initialize()

    var id = validId(folderId)

    if (id < 0)
        return []

    var events = []

    database().readTransaction(function(tx) {
        var result = tx.executeSql(
                    "SELECT " +
                    "id, " +
                    "folder_id, " +
                    "name, " +
                    "event_date, " +
                    "event_time, " +
                    "repeat_yearly, " +
                    "calculation_mode, " +
                    "notes, " +
                    "external_id, " +
                    "image_path " +
                    "FROM events " +
                    "WHERE folder_id = ? " +
                    "ORDER BY " +
                    "event_date, event_time, name, id",
                    [id])

        for (var i = 0; i < result.rows.length; i += 1)
            events.push(result.rows.item(i))
    })

    return events
}

function getAllEvents() {
    initialize()

    var events = []

    database().readTransaction(function(tx) {
        var result = tx.executeSql(
                    "SELECT " +
                    "e.id, " +
                    "e.folder_id, " +
                    "e.name, " +
                    "e.event_date, " +
                    "e.event_time, " +
                    "e.repeat_yearly, " +
                    "e.calculation_mode, " +
                    "e.notes, " +
                    "e.external_id, " +
                    "e.image_path, " +
                    "f.name AS folder_name, " +
                    "f.icon AS folder_icon " +
                    "FROM events e " +
                    "LEFT JOIN folders f " +
                    "ON f.id = e.folder_id " +
                    "ORDER BY " +
                    "e.event_date, " +
                    "e.event_time, " +
                    "e.name, " +
                    "e.id")

        for (var i = 0; i < result.rows.length; i += 1)
            events.push(result.rows.item(i))
    })

    return events
}

function clearHomeEventIfSelectedInTransaction(
        tx,
        eventId) {

    var id = Number(eventId)

    var legacyResult = tx.executeSql(
                "SELECT setting_value " +
                "FROM settings " +
                "WHERE setting_key = 'selectedHomeEventId'")

    if (legacyResult.rows.length > 0
            && validId(
                legacyResult.rows.item(0).setting_value
                ) === id) {

        setSettingInTransaction(
                    tx,
                    "selectedHomeEventId",
                    "-1")

        setSettingInTransaction(
                    tx,
                    "homeEventMode",
                    "next")
    }

    for (var slot = 1; slot <= 3; slot += 1) {
        var settingKey =
                "homeEventSlot"
                + slot
                + "EventId"

        var result = tx.executeSql(
                    "SELECT setting_value " +
                    "FROM settings " +
                    "WHERE setting_key = ?",
                    [settingKey])

        if (result.rows.length > 0
                && validId(
                    result.rows.item(0).setting_value
                    ) === id) {

            setSettingInTransaction(
                        tx,
                        settingKey,
                        "-1")

            if (slot === 1) {
                setSettingInTransaction(
                            tx,
                            "homeEventSlot1Mode",
                            "next")
            }
        }
    }
}

function deleteEvent(eventId) {
    initialize()

    var id = validId(eventId)

    if (id < 0)
        return false

    var changed = 0

    database().transaction(function(tx) {
        clearHomeEventIfSelectedInTransaction(
                    tx,
                    id)

        var result = tx.executeSql(
                    "DELETE FROM events " +
                    "WHERE id = ?",
                    [id])

        changed = Number(result.rowsAffected || 0)
    })

    return changed > 0
}

function getNextEvent() {
    var allEvents = getAllEvents()
    var now = new Date()
    var nearest = null

    for (var i = 0; i < allEvents.length; i += 1) {
        var display = calculateEventDisplay(
                    allEvents[i],
                    now)

        if (display === null
                || display.targetTimestamp < now.getTime()) {
            continue
        }

        if (nearest === null
                || display.targetTimestamp
                   < nearest.targetTimestamp
                || (display.targetTimestamp
                    === nearest.targetTimestamp
                    && display.eventId
                    < nearest.eventId)) {
            nearest = display
        }
    }

    return nearest
}

function getHomeEvent() {
    var mode = safeString(
                getSetting(
                    "homeEventMode",
                    "next"))

    if (mode === "none")
        return null

    if (mode === "selected") {
        var selectedId = validId(
                    getSetting(
                        "selectedHomeEventId",
                        "-1"))

        if (selectedId >= 0) {
            var selected = getEvent(selectedId)

            if (selected !== null) {
                return calculateEventDisplay(
                            selected,
                            new Date())
            }
        }

        setSetting("homeEventMode", "next")
        setSetting("selectedHomeEventId", "-1")
    }

    return getNextEvent()
}

function calculateEventDisplay(eventData, currentDate) {
    if (!eventData)
        return null

    var original = parseDateTime(
                eventData.event_date,
                eventData.event_time)

    if (original === null)
        return null

    var now = currentDate || new Date()
    var displayDate = new Date(original.getTime())

    var repeatYearly =
            Number(eventData.repeat_yearly) === 1

    if (repeatYearly) {
        displayDate = yearlyOccurrence(
                    original,
                    now.getFullYear())

        if (displayDate.getTime() < now.getTime()) {
            displayDate = yearlyOccurrence(
                        original,
                        now.getFullYear() + 1)
        }
    }

    return {
        eventId: Number(eventData.id),
        folderId: Number(eventData.folder_id),
        eventName: safeString(eventData.name),
        folderName: safeString(eventData.folder_name),
        folderIcon: safeString(eventData.folder_icon),

        eventDate: formatIsoDate(displayDate),

        eventTime: formatIsoTime(
                       displayDate,
                       safeString(
                           eventData.event_time
                           ).length > 0),

        originalDate: safeString(
                          eventData.event_date),

        originalTime: safeString(
                          eventData.event_time),

        daysRemaining: daysBetween(
                           startOfDay(now),
                           startOfDay(displayDate)),

        detailedText: detailedDifferenceText(
                          startOfDay(now),
                          startOfDay(displayDate)),

        notes: safeString(eventData.notes),

        imagePath: safeString(
                       eventData.image_path),

        image_path: safeString(
                        eventData.image_path),

        externalId: safeString(
                        eventData.external_id),

        calculationMode:
            normalizeCalculationMode(
                eventData.calculation_mode),

        isElapsed:
            displayDate.getTime() < now.getTime(),

        repeatYearly: repeatYearly,
        targetTimestamp: displayDate.getTime()
    }
}

function yearlyOccurrence(original, year) {
    var month = original.getMonth()

    var lastDay = new Date(
                year,
                month + 1,
                0).getDate()

    return new Date(
                year,
                month,
                Math.min(
                    original.getDate(),
                    lastDay),
                original.getHours(),
                original.getMinutes(),
                original.getSeconds(),
                0)
}

function parseDate(isoDate) {
    var match = /^(\d{4})-(\d{2})-(\d{2})$/.exec(
                safeString(isoDate))

    if (match === null)
        return null

    var year = Number(match[1])
    var month = Number(match[2])
    var day = Number(match[3])

    var date = new Date(
                year,
                month - 1,
                day)

    if (date.getFullYear() !== year
            || date.getMonth() !== month - 1
            || date.getDate() !== day) {
        return null
    }

    return date
}

function parseDateTime(isoDate, timeText) {
    var date = parseDate(isoDate)

    if (date === null)
        return null

    var timeValue = safeString(timeText)

    if (timeValue.length === 0) {
        date.setHours(0, 0, 0, 0)
        return date
    }

    var match =
            /^(\d{1,2}):(\d{2})(?::(\d{2}))?$/
            .exec(timeValue)

    if (match === null) {
        date.setHours(0, 0, 0, 0)
        return date
    }

    var hours = Number(match[1])
    var minutes = Number(match[2])
    var seconds = match[3]
            ? Number(match[3])
            : 0

    if (hours > 23
            || minutes > 59
            || seconds > 59) {
        date.setHours(0, 0, 0, 0)
    } else {
        date.setHours(
                    hours,
                    minutes,
                    seconds,
                    0)
    }

    return date
}

function pad2(value) {
    return value < 10
            ? "0" + value
            : String(value)
}

function formatIsoDate(date) {
    if (!date || isNaN(date.getTime()))
        return ""

    return date.getFullYear()
            + "-"
            + pad2(date.getMonth() + 1)
            + "-"
            + pad2(date.getDate())
}

function formatIsoTime(date, includeTime) {
    if (!includeTime
            || !date
            || isNaN(date.getTime())) {
        return ""
    }

    return pad2(date.getHours())
            + ":"
            + pad2(date.getMinutes())
            + ":"
            + pad2(date.getSeconds())
}

function startOfDay(date) {
    return new Date(
                date.getFullYear(),
                date.getMonth(),
                date.getDate())
}

function utcMidnightTimestamp(date) {
    var utcDate = new Date(0)

    utcDate.setUTCFullYear(
                date.getFullYear(),
                date.getMonth(),
                date.getDate())

    utcDate.setUTCHours(0, 0, 0, 0)

    return utcDate.getTime()
}

function daysBetween(firstDate, secondDate) {
    return Math.round(
                (utcMidnightTimestamp(secondDate)
                 - utcMidnightTimestamp(firstDate))
                / 86400000)
}

function addCalendarYears(date, years) {
    var targetYear =
            date.getFullYear() + years

    var month = date.getMonth()

    var day = Math.min(
                date.getDate(),
                new Date(
                    targetYear,
                    month + 1,
                    0).getDate())

    return new Date(
                targetYear,
                month,
                day)
}

function addCalendarMonths(date, months) {
    var totalMonths =
            date.getFullYear() * 12
            + date.getMonth()
            + months

    var targetYear =
            Math.floor(totalMonths / 12)

    var targetMonth =
            totalMonths % 12

    if (targetMonth < 0) {
        targetMonth += 12
        targetYear -= 1
    }

    var day = Math.min(
                date.getDate(),
                new Date(
                    targetYear,
                    targetMonth + 1,
                    0).getDate())

    return new Date(
                targetYear,
                targetMonth,
                day)
}

function getDetailedDifference(
        firstDate,
        secondDate) {

    var start = startOfDay(firstDate)
    var end = startOfDay(secondDate)
    var reversed = false

    if (end.getTime() < start.getTime()) {
        var temporary = start
        start = end
        end = temporary
        reversed = true
    }

    var years =
            end.getFullYear()
            - start.getFullYear()

    var cursor =
            addCalendarYears(start, years)

    if (cursor.getTime() > end.getTime()) {
        years -= 1
        cursor = addCalendarYears(start, years)
    }

    var months = 0
    var nextMonth =
            addCalendarMonths(cursor, 1)

    while (nextMonth.getTime() <= end.getTime()
           && months < 12) {
        cursor = nextMonth
        months += 1
        nextMonth = addCalendarMonths(cursor, 1)
    }

    return {
        years: years,
        months: months,
        days: daysBetween(cursor, end),
        reversed: reversed
    }
}

function detailedDifferenceText(
        firstDate,
        secondDate) {

    var difference = getDetailedDifference(
                firstDate,
                secondDate)

    var parts = []

    if (difference.years > 0) {
        parts.push(
                    difference.years === 1
                    ? "1 year"
                    : difference.years + " years")
    }

    if (difference.months > 0) {
        parts.push(
                    difference.months === 1
                    ? "1 month"
                    : difference.months + " months")
    }

    if (difference.days > 0
            || parts.length === 0) {
        parts.push(
                    difference.days === 1
                    ? "1 day"
                    : difference.days + " days")
    }

    if (parts.length === 1)
        return parts[0]

    if (parts.length === 2)
        return parts[0] + " and " + parts[1]

    return parts[0]
            + ", "
            + parts[1]
            + " and "
            + parts[2]
}

function setSetting(key, value) {
    initialize()

    database().transaction(function(tx) {
        setSettingInTransaction(
                    tx,
                    key,
                    value)
    })

    return true
}

function getSetting(key, defaultValue) {
    initialize()

    var value = defaultValue

    database().readTransaction(function(tx) {
        var result = tx.executeSql(
                    "SELECT setting_value " +
                    "FROM settings " +
                    "WHERE setting_key = ?",
                    [String(key)])

        if (result.rows.length > 0)
            value = result.rows.item(0).setting_value
    })

    return value
}

function getAllSettings() {
    initialize()

    var settings = {}

    database().readTransaction(function(tx) {
        var result = tx.executeSql(
                    "SELECT setting_key, setting_value " +
                    "FROM settings")

        for (var i = 0; i < result.rows.length; i += 1) {
            var row = result.rows.item(i)

            settings[String(row.setting_key)] =
                    safeString(row.setting_value)
        }
    })

    return settings
}

function clearHomeEventSettings(tx) {
    setSettingInTransaction(
                tx,
                "selectedHomeEventId",
                "-1")

    setSettingInTransaction(
                tx,
                "homeEventMode",
                "next")

    setSettingInTransaction(
                tx,
                "homeEventSlot1Mode",
                "next")

    setSettingInTransaction(
                tx,
                "homeEventSlot1EventId",
                "-1")

    setSettingInTransaction(
                tx,
                "homeEventSlot2EventId",
                "-1")

    setSettingInTransaction(
                tx,
                "homeEventSlot3EventId",
                "-1")
}

function deleteAllEvents() {
    initialize()

    database().transaction(function(tx) {
        tx.executeSql("DELETE FROM events")
        clearHomeEventSettings(tx)
    })

    return true
}

function deleteAllData() {
    initialize()

    database().transaction(function(tx) {
        tx.executeSql("DELETE FROM events")
        tx.executeSql("DELETE FROM folders")
        tx.executeSql("DELETE FROM settings")

        setDefaultSettings(tx)

        setSettingInTransaction(
                    tx,
                    "showNextEvent",
                    "false")
    })

    return true
}

function resetApplication() {
    initialize()

    database().transaction(function(tx) {
        tx.executeSql("DELETE FROM events")
        tx.executeSql("DELETE FROM folders")
        tx.executeSql("DELETE FROM settings")

        createExampleContent(tx)
        setDefaultSettings(tx)
    })

    return true
}

function restoreExamples() {
    initialize()

    database().transaction(function(tx) {
        createExampleContent(tx)

        setSettingInTransaction(
                    tx,
                    "exampleContentInitialized",
                    "true")

        setSettingInTransaction(
                    tx,
                    "homeEventMode",
                    "next")

        setSettingInTransaction(
                    tx,
                    "selectedHomeEventId",
                    "-1")

        setSettingInTransaction(
                    tx,
                    "showNextEvent",
                    "true")

        setSettingInTransaction(
                    tx,
                    "homeEventSlot1Mode",
                    "next")
    })

    return true
}

function createBackupJson() {
    initialize()

    var backup = {
        application: "MyDays Counter",
        formatVersion: 3,
        createdAt: new Date().toISOString(),
        folders: [],
        events: [],
        settings: getAllSettings()
    }

    database().readTransaction(function(tx) {
        var folders = tx.executeSql(
                    "SELECT id, name, icon, position " +
                    "FROM folders " +
                    "ORDER BY position, id")

        for (var i = 0;
             i < folders.rows.length;
             i += 1) {

            var folder = folders.rows.item(i)

            backup.folders.push({
                id: Number(folder.id),
                name: safeString(folder.name),
                icon: safeString(folder.icon),
                position: Number(folder.position || 0)
            })
        }

        var events = tx.executeSql(
                    "SELECT " +
                    "id, " +
                    "folder_id, " +
                    "name, " +
                    "event_date, " +
                    "event_time, " +
                    "repeat_yearly, " +
                    "calculation_mode, " +
                    "notes, " +
                    "external_id, " +
                    "image_path " +
                    "FROM events " +
                    "ORDER BY id")

        for (var j = 0;
             j < events.rows.length;
             j += 1) {

            var eventData = events.rows.item(j)

            backup.events.push({
                id: Number(eventData.id),
                folderId: Number(eventData.folder_id),
                name: safeString(eventData.name),
                eventDate: safeString(eventData.event_date),
                eventTime: safeString(eventData.event_time),
                repeatYearly: Number(
                                    eventData.repeat_yearly),
                calculationMode: safeString(
                                     eventData.calculation_mode),
                notes: safeString(eventData.notes),
                externalId: safeString(eventData.external_id),
                imagePath: safeString(eventData.image_path)
            })
        }
    })

    return JSON.stringify(
                backup,
                null,
                2)
}

function createInternalBackup() {
    initialize()

    var id = -1

    try {
        var json = createBackupJson()
        var created = new Date().toISOString()

        database().transaction(function(tx) {
            var result = tx.executeSql(
                        "INSERT INTO backups " +
                        "(created_at, backup_data) " +
                        "VALUES (?, ?)",
                        [
                            created,
                            json
                        ])

            id = Number(result.insertId)

            tx.executeSql(
                        "DELETE FROM backups " +
                        "WHERE id NOT IN (" +
                        "SELECT id FROM backups " +
                        "ORDER BY id DESC LIMIT 5" +
                        ")")
        })
    } catch (error) {
        console.log(
                    "Database: Backup creation failed: "
                    + error)

        return -1
    }

    return id
}

function getBackups() {
    initialize()

    var resultList = []

    database().readTransaction(function(tx) {
        var result = tx.executeSql(
                    "SELECT id, created_at " +
                    "FROM backups " +
                    "ORDER BY id DESC")

        for (var i = 0; i < result.rows.length; i += 1) {
            var row = result.rows.item(i)

            resultList.push({
                backupId: Number(row.id),
                createdAt: safeString(row.created_at)
            })
        }
    })

    return resultList
}

function getLatestBackup() {
    initialize()

    var backup = null

    database().readTransaction(function(tx) {
        var result = tx.executeSql(
                    "SELECT id, created_at, backup_data " +
                    "FROM backups " +
                    "ORDER BY id DESC LIMIT 1")

        if (result.rows.length > 0) {
            var row = result.rows.item(0)

            backup = {
                backupId: Number(row.id),
                createdAt: safeString(row.created_at),
                backupData: safeString(row.backup_data)
            }
        }
    })

    return backup
}

function getLatestBackupDate() {
    var backup = getLatestBackup()

    return backup === null
            ? ""
            : backup.createdAt
}

function restoreLatestBackup() {
    var backup = getLatestBackup()

    return backup === null
            ? false
            : restoreBackupJson(backup.backupData)
}

function restoreBackupJson(backupJson) {
    initialize()

    var backup

    try {
        backup = JSON.parse(backupJson)
    } catch (error) {
        console.log(
                    "Database: Invalid backup JSON: "
                    + error)

        return false
    }

    var version = Number(
                backup && backup.formatVersion)

    if (!backup
            || backup.application !== "MyDays Counter"
            || (version !== 1
                && version !== 2
                && version !== 3)
            || !backup.folders
            || !backup.events
            || backup.folders.length === undefined
            || backup.events.length === undefined) {
        return false
    }

    try {
        database().transaction(function(tx) {
            tx.executeSql("DELETE FROM events")
            tx.executeSql("DELETE FROM folders")
            tx.executeSql("DELETE FROM settings")

            var folderMap = {}
            var eventMap = {}

            for (var i = 0;
                 i < backup.folders.length;
                 i += 1) {

                var folderData = backup.folders[i]
                var folderName =
                        trimmedString(folderData.name)

                if (!folderName)
                    continue

                var folderResult = tx.executeSql(
                            "INSERT INTO folders (" +
                            "name, icon, position" +
                            ") VALUES (?, ?, ?)",
                            [
                                folderName,
                                safeString(folderData.icon),
                                Number(folderData.position || 0)
                            ])

                folderMap[String(folderData.id)] =
                        Number(folderResult.insertId)
            }

            for (var j = 0;
                 j < backup.events.length;
                 j += 1) {

                var eventData = backup.events[j]

                var newFolderId =
                        folderMap[String(
                                      eventData.folderId)]

                var restoredName =
                        trimmedString(eventData.name)

                var restoredDate =
                        safeString(eventData.eventDate)

                if (newFolderId === undefined
                        || restoredName.length === 0
                        || parseDate(restoredDate) === null) {
                    continue
                }

                var eventResult = tx.executeSql(
                            "INSERT INTO events (" +
                            "folder_id, " +
                            "name, " +
                            "event_date, " +
                            "event_time, " +
                            "repeat_yearly, " +
                            "calculation_mode, " +
                            "notes, " +
                            "external_id, " +
                            "image_path" +
                            ") VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)",
                            [
                                newFolderId,
                                restoredName,
                                restoredDate,
                                safeString(eventData.eventTime),
                                Number(
                                    eventData.repeatYearly
                                    ) === 1 ? 1 : 0,
                                normalizeCalculationMode(
                                    eventData.calculationMode),
                                safeString(eventData.notes),
                                safeString(eventData.externalId),
                                safeString(eventData.imagePath)
                            ])

                eventMap[String(eventData.id)] =
                        Number(eventResult.insertId)
            }

            ensureDefaultSettings(tx)

            if (backup.settings) {
                for (var key in backup.settings) {
                    if (backup.settings.hasOwnProperty(key)) {
                        setSettingInTransaction(
                                    tx,
                                    key,
                                    backup.settings[key])
                    }
                }
            }

            if (!backup.settings
                    || backup.settings.countdownPrecision
                       === undefined) {

                var oldSeconds = backup.settings
                        ? safeString(
                            backup.settings.showSeconds)
                        : ""

                var restoredPrecision =
                        oldSeconds === "true"
                        || oldSeconds === "1"
                        ? "seconds"
                        : "automatic"

                setSettingInTransaction(
                            tx,
                            "countdownPrecision",
                            restoredPrecision)
            } else {
                setSettingInTransaction(
                            tx,
                            "countdownPrecision",
                            normalizeCountdownPrecision(
                                backup.settings
                                .countdownPrecision))
            }

            var oldSelectedId = backup.settings
                    ? validId(
                        backup.settings.selectedHomeEventId)
                    : -1

            var newSelectedId =
                    eventMap[String(oldSelectedId)]

            if (newSelectedId !== undefined) {
                setSettingInTransaction(
                            tx,
                            "selectedHomeEventId",
                            String(newSelectedId))
            } else {
                setSettingInTransaction(
                            tx,
                            "selectedHomeEventId",
                            "-1")

                if (safeString(
                    backup.settings
                    && backup.settings.homeEventMode
                    ) === "selected") {

                    setSettingInTransaction(
                                tx,
                                "homeEventMode",
                                "next")
                }
            }

            for (var slot = 1; slot <= 3; slot += 1) {
                var slotKey =
                        "homeEventSlot"
                        + slot
                        + "EventId"

                var oldSlotEventId =
                        backup.settings
                        ? validId(
                            backup.settings[slotKey])
                        : -1

                var newSlotEventId =
                        eventMap[String(oldSlotEventId)]

                if (newSlotEventId !== undefined) {
                    setSettingInTransaction(
                                tx,
                                slotKey,
                                String(newSlotEventId))
                } else {
                    setSettingInTransaction(
                                tx,
                                slotKey,
                                "-1")

                    if (slot === 1) {
                        setSettingInTransaction(
                                    tx,
                                    "homeEventSlot1Mode",
                                    "next")
                    }
                }
            }

            setSettingInTransaction(
                        tx,
                        "exampleContentInitialized",
                        "true")
        })
    } catch (error) {
        console.log(
                    "Database: Backup restore failed: "
                    + error)

        return false
    }

    return true
}

function deleteAllBackups() {
    initialize()

    try {
        database().transaction(function(tx) {
            tx.executeSql("DELETE FROM backups")
        })

        return true
    } catch (error) {
        console.log(
                    "Database: Backup deletion failed: "
                    + error)

        return false
    }
}
