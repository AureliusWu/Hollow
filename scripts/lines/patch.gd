extends RefCounted
## Connections are a partial matching. A gesture never leaves two plugs in one socket.
const Circuit = preload("res://scripts/lines/circuit.gd")
var links := [-1,-1,-1]
var held := -1
var readouts := [false,false,false]
var history: Array[Array] = []
var sealed := false

func _init(solved := false) -> void:
    sealed = solved
    if solved:
        links=Circuit.ROUTES.duplicate()
        readouts.fill(true)

func select(port: int) -> bool:
    if port not in range(6):
        return false
    if port>=3:
        readouts[port-3]=true
    if sealed:
        return false
    if port==held:
        held=-1
        return false
    if held<0 or (held<3)==(port<3):
        held=port
        return false
    var start := mini(port,held)
    var end := maxi(port,held)-3
    held=-1
    if links[start]==end:
        return false
    _remember()
    var previous := links.find(end)
    if previous!=-1:
        links[previous]=-1
    links[start]=end
    return true

func _remember() -> void:
    if history.size()>=24:
        history.pop_front()
    history.append(links.duplicate())

func undo() -> bool:
    if sealed:
        return false
    if held!=-1:
        held=-1
        return true
    if history.is_empty():
        return false
    links=history.pop_back()
    return true

func reset() -> void:
    if sealed:
        return
    held=-1
    if links!=[-1,-1,-1]:
        _remember()
        links.fill(-1)

func check() -> String:
    return Circuit.diagnose_patch(links)
