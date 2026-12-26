extends RefCounted
## A single shared flow for selecting topics and presenting physical evidence.
const Interviews = preload("res://scripts/interviews.gd")
const Inquiry = preload("res://scripts/inquiry.gd")
const EVIDENCE = preload("res://scripts/case/evidence.gd").ENTRIES
var game

func _init(host: Node) -> void:
    game = host

func set_witness_speaking(person: String) -> void:
    if game.world != null and game.active_witness != "":
        var old: Node = game.world.get_node_or_null("Witness_" + game.active_witness)
        if old != null:
            old.set("speaking", false)
    game.active_witness = person
    if game.world != null and person != "":
        var actor: Node = game.world.get_node_or_null("Witness_" + person)
        if actor != null:
            actor.set("speaking", true)

func interview(person: String) -> void:
    if not Interviews.PEOPLE.has(person):
        return
    game.player.reset_lens()
    game._set_witness_speaking(person)
    var actor: Node3D = game.world.get_node_or_null("Witness_" + person)
    if actor != null:
        game.conversation_stage.reduced_motion = game.options.values.motion == 1
        game.conversation_stage.depth = game.options.values.quality > 0
        game.conversation_stage.medium_shot = game.options.values.portraits == 1
        game.conversation_stage.begin(actor, game.eye)
    var witness: Dictionary = Interviews.PEOPLE[person]
    var stack: VBoxContainer = game._begin_modal(str(witness.get("short_name", witness["name"])), true)
    game._add_text(stack, str(witness["intro"]), 80.0)
    game.continuation.interview_action(stack, person)
    for topic in witness["topics"]:
        var id: String = str(topic["id"])
        var question: String = str(topic["label"])
        if person == "npc_shop" and id == "ledger" and not game.collected.has("ledger"):
            question = "问：小禾出事以后，店里来过什么人？"
        elif person == "npc_radio" and id == "tape" and not game.collected.has("tape"):
            question = "问：那晚你先听见了什么？"
        game._add_button(stack, question, game._interview_topic.bind(person, id))
    for item in Inquiry.FOLLOWUPS.get(person, []):
        if Inquiry.has_all(game.collected, item["requires"]):
            var label: String = str(item["label"])
            if game.collected.has(item["result"]):
                label += " · 已记录"
            game._add_button(stack, label, game._present_evidence.bind(person, str(item["id"])))
    game.darkroom.interview(stack,person)
    game.lines.interview(stack,person)
    game.neighbors.topics(stack,person)
    game._add_button(stack, "结束问话", game._close_modal)

func interview_topic(person: String, topic_id: String) -> void:
    if not Interviews.PEOPLE.has(person):
        return
    game._set_witness_speaking(person)
    var witness: Dictionary = Interviews.PEOPLE[person]
    for topic in witness["topics"]:
        if str(topic["id"]) != topic_id:
            continue
        var clue: String = str(topic.get("evidence", ""))
        if clue != "" and EVIDENCE.has(clue) and not game.collected.has(clue):
            game.collected[clue] = true
            game._save()
        var suffix: String = "\n\n（证词已收入调查笔记）" if clue != "" else ""
        var stack: VBoxContainer = game._begin_modal(str(witness.get("short_name", witness["name"])), true)
        game._add_text(stack, str(topic["text"]) + suffix, 120.0)
        game._add_button(stack, "继续问话", game._interview.bind(person))
        game._add_button(stack, "结束问话", game._close_modal)
        return

func present_evidence(person: String, id: String) -> void:
    # No remote interviews: the player must be speaking to this witness here.
    if game.active_witness != person or game.world.get_node_or_null("Witness_" + person) == null:
        return
    var item: Dictionary = Inquiry.followup(person, id, game.collected)
    if item.is_empty():
        return
    var result: String = str(item["result"])
    if not game.collected.has(result):
        game.collected[result] = true
        game._save()
    var stack: VBoxContainer = game._begin_modal(str(item["label"]), true)
    game._add_text(stack, str(item["text"]) + "\n\n（补充证词已收入调查笔记）", 180)
    game._add_button(stack, "继续问话", game._interview.bind(person))
    game._add_button(stack, "结束问话", game._close_modal)
