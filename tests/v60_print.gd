extends SceneTree
## Both printed faces ship as subsets. Scan localised game text in the source
## checkout without depending on a Windows font or a platform fallback.
const Ink=preload("res://scripts/ui/ink.gd")
var symbols:={}
var files:=0

func scan(dir: String) -> void:
    for path in DirAccess.get_directories_at(dir):
        scan(dir.path_join(path))
    for leaf in DirAccess.get_files_at(dir):
        if leaf.get_extension() not in ["gd","tscn"]: continue
        var path:=dir.path_join(leaf)
        files+=1
        for line in FileAccess.get_file_as_string(path).split("\n"):
            if not line.contains('"') and not line.contains("'"): continue
            if line.strip_edges().begins_with("#"): continue
            for i in line.length():
                var code:=line.unicode_at(i)
                if code>127 and not symbols.has(code): symbols[code]=path

func _initialize() -> void:
    scan("res://scripts")
    scan("res://scenes")
    var failures:=0
    if files<50 or symbols.size()<700:
        push_error("Typography test needs the source checkout")
        failures+=1
    for face in [Ink.BODY,Ink.TITLE]:
        var glyphs: String=face.get_supported_chars()
        for code in symbols:
            if not glyphs.contains(String.chr(code)):
                failures+=1
                push_error("%s lacks %s in %s"%[face.resource_path,String.chr(code),symbols[code]])
    print("V60_PRINT files=",files," symbols=",symbols.size()," checks=",symbols.size()*2," failures=",failures)
    quit(1 if failures else 0)
