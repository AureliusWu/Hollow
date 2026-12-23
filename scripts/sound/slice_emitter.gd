extends AudioStreamPlayer3D
## Non-narrative first-case micro-ambience; world origin agrees with independently loaded sets.
const Landmarks = preload("res://scripts/landmarks.gd")
const TIN := preload("res://assets/sound/v51_notice_canopy.wav")
const FAN := preload("res://assets/sound/v51_counter_fan.wav")
const TIN_CAP := Landmarks.STREET_POSTER + Vector3(0, .70, -.13)
const FAN_MOTOR := Vector3(.34, 2.77, -1.71)
var target_gain := -74.0

func _ready() -> void:
    name = "FirstCaseNearField"
    bus = "Hollow Air"
    max_db = -8.0
    attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
    unit_size = 1.7
    # The rain is on the poster's steel cap, not ghostly audio in the player's head.
    # No evidence, arrows, discovery/quest state or physical interaction depends on hearing this.
    panning_strength = 1.2

func select_zone(area: String, resolved: bool, can_play: bool) -> void:
    stop()
    stream = null
    target_gain = -74.0
    if resolved or area not in ["street", "shop"]:
        return
    var outside := area == "street"
    position = TIN_CAP if outside else FAN_MOTOR
    max_distance = 8.5 if outside else 6.5
    target_gain = -10.5 if outside else -9.0
    volume_db = target_gain
    stream = TIN if outside else FAN
    if can_play:
        play()

func duck_to(offset: float) -> void:
    if stream != null:
        volume_db = target_gain + offset
