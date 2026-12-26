extends RefCounted
## Validated staging with rollback and a last-known-good investigation backup.
## The .pending file is never considered committed when loading.
const ReturnFile = preload("res://scripts/case/return_file.gd")
const StreetFile = preload("res://scripts/side_cases/records.gd")
const CURRENT := "user://case01-v4.json"
const PREVIOUS := "user://case01-v3.json"
const V2 := "user://case01-v2.json"
const FIRST := "user://case01-v1.json"
const LEGACY := "user://case01-save.json"
const COPIES := ["", ".rollback", ".previous", ".previous.rollback"]
var evidence_ids: Array
var required_ids: Array
var last_error: String = ""
var recovered: bool = false
var recovery_source: String = ""

func _init(known: Array = [], required: Array = []) -> void:
    evidence_ids = known
    required_ids = required

func _normalize(value: Variant) -> Dictionary:
    if not value is Dictionary or not value.get("found") is Array:
        return {}
    var found: Array = []
    for id in value["found"]:
        # In-memory dictionary dot access supplies StringName, JSON supplies
        # String. Persist canonical strings before checking dependencies.
        if (id is String or id is StringName) and evidence_ids.has(str(id)) and not found.has(str(id)):
            found.append(str(id))
    var complete: bool = value.get("finished", false) is bool and value.get("finished", false) == true
    for id in required_ids:
        complete = complete and found.has(id)
    var data := {"found": ReturnFile.validate_ids(found, complete), "finished": complete}
    # Old files have no location. Only a named, known area can become a spawn.
    var zone: Variant = value.get("zone", "street")
    if zone is String and zone != "street" and ReturnFile.ZONES.has(zone):
        data["zone"] = zone
    # v4 is additive. The original case keeps its closed set of evidence IDs.
    if value.has("street_file"):
        if not value.street_file is Dictionary:
            return {}
        var street := StreetFile.new()
        street.read(value.street_file)
        var additional := street.snapshot()
        if not additional.is_empty(): data["street_file"] = additional
    return data

func _read(path: String) -> Dictionary:
    if not FileAccess.file_exists(path):
        return {}
    var file := FileAccess.open(path, FileAccess.READ)
    if file == null:
        return {}
    var bytes: String = file.get_as_text()
    file.close()
    var parser := JSON.new()
    if parser.parse(bytes) != OK:
        return {}
    var data: Dictionary = _normalize(parser.data)
    if data.is_empty():
        return {}
    return {"data": data, "bytes": bytes, "path": path}

# Versioned chains are read-only sources. An explicit restart or a damaged
# newer record always takes precedence over resuming an obsolete investigation.
static func read_path(current: String = CURRENT, previous: String = PREVIOUS, first: String = "", legacy: String = "") -> String:
    var candidates := [current,previous]
    if first!="":
        candidates.append(first)
        if legacy!="":
            candidates.append(legacy)
    elif current==CURRENT and previous==PREVIOUS:
        candidates.append_array([V2,FIRST,LEGACY])
    for path in candidates:
        for suffix in COPIES:
            if FileAccess.file_exists(path + suffix):
                return path
    return current

static func has_record_files(path: String) -> bool:
    for suffix in COPIES:
        if FileAccess.file_exists(path + suffix):
            return true
    return false

func load_record(path: String) -> Dictionary:
    recovered = false
    recovery_source = ""
    for suffix in COPIES:
        var candidate: String = path + suffix
        var record: Dictionary = _read(candidate)
        if not record.is_empty():
            recovered = candidate != path
            recovery_source = candidate if recovered else ""
            return record
    return {}

# Current investigations own their entire chain even when damaged. Before
# the first migration only, skip an unreadable legacy version with an explicit
# recovery notice. Never write to, rename or remove the source.
func load_profile(paths: Array=[CURRENT,PREVIOUS,V2,FIRST,LEGACY]) -> Dictionary:
    var skipped:=""
    for base: String in paths:
        if not has_record_files(base): continue
        var record:=load_record(base)
        if base==paths[0]: return record
        if not record.is_empty():
            if skipped!="":
                recovered=true
                recovery_source=record.path
                record["skipped"]=skipped
            return record
        if skipped=="": skipped=base
    return {}

func _stage(path: String, bytes: String, expected: Dictionary) -> bool:
    var file := FileAccess.open(path, FileAccess.WRITE)
    if file == null:
        last_error = "无法写入暂存记录（" + str(FileAccess.get_open_error()) + "）"
        return false
    file.store_string(bytes)
    file.flush()
    var result: Error = file.get_error()
    file.close()
    var checked: Dictionary = _read(path)
    if result != OK or checked.is_empty() or checked["bytes"] != bytes or checked["data"] != expected:
        last_error = "暂存记录未通过写入校验"
        return false
    return true

func _rename(source: String, target: String) -> Error:
    return DirAccess.rename_absolute(ProjectSettings.globalize_path(source), ProjectSettings.globalize_path(target))

func _remove(path: String) -> Error:
    return DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _promote(stage: String, target: String) -> bool:
    var rollback: String = target + ".rollback"
    if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(target)) or DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(rollback)):
        last_error = "存档位置被文件夹占用"
        return false
    # Caller has already retained a validated backup before rotating the main file.
    if FileAccess.file_exists(rollback):
        if _read(target).is_empty() and not _read(rollback).is_empty():
            # An interrupted earlier rotation may leave the only good copy here.
            if FileAccess.file_exists(target) and _remove(target) != OK:
                last_error = "无法移开损坏记录"
                return false
            if _rename(rollback, target) != OK:
                last_error = "无法恢复上一份回滚记录"
                return false
        elif _remove(rollback) != OK:
            last_error = "无法整理上一份回滚记录"
            return false
    var existed: bool = FileAccess.file_exists(target)
    if existed and _rename(target, rollback) != OK:
        last_error = "原记录无法移入回滚位置"
        return false
    if _rename(stage, target) != OK:
        last_error = "无法提交暂存记录"
        if existed and _rename(rollback, target) != OK:
            last_error += "；原进度仍保留在回滚记录中"
        return false
    if existed:
        _remove(rollback)
    return true

# Preserve all unreadable slots before rotation, even when a later backup is valid.
# Copy (never move) so a failed archive leaves the live names and bytes intact.
func _archive_unreadable_chain(path: String) -> bool:
    for suffix in COPIES:
        var source: String = path + suffix
        if not FileAccess.file_exists(source) or not _read(source).is_empty():
            continue
        var digest := FileAccess.get_sha256(source)
        if digest.is_empty():
            last_error = "无法读取旧记录，未覆盖原文件"
            return false
        var archive := source + ".damaged-" + digest
        if not FileAccess.file_exists(archive):
            var stage := archive + ".pending-" + str(OS.get_process_id())
            var copied := DirAccess.copy_absolute(ProjectSettings.globalize_path(source), ProjectSettings.globalize_path(stage))
            if copied != OK or FileAccess.get_sha256(stage) != digest or _rename(stage, archive) != OK:
                if FileAccess.file_exists(stage):
                    _remove(stage)
                last_error = "旧记录未能备份，未覆盖原文件"
                return false
        if FileAccess.get_sha256(archive) != digest:
            last_error = "旧记录的保全副本校验失败，未覆盖原文件"
            return false
    return true

func write_record(path: String, value: Dictionary) -> bool:
    last_error = ""
    var expected: Dictionary = _normalize(value)
    if expected.is_empty():
        last_error = "调查记录格式不完整"
        return false
    var directory: String = ProjectSettings.globalize_path(path.get_base_dir())
    if DirAccess.make_dir_recursive_absolute(directory) != OK:
        last_error = "无法创建存档目录"
        return false
    var stage: String = path + ".pending"
    if not _stage(stage, JSON.stringify(expected), expected):
        return false
    var prior: Dictionary = load_record(path)
    if not _archive_unreadable_chain(path):
        _remove(stage)
        return false
    if not prior.is_empty() and prior["path"] != path + ".previous":
        var backup: String = path + ".previous"
        if not _stage(backup + ".pending", prior["bytes"], prior["data"]) or not _promote(backup + ".pending", backup):
            _remove(stage)
            return false
    if not _promote(stage, path):
        _remove(stage)
        return false
    return true
