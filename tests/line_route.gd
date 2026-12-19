extends RefCounted
## Keyboard and GUI path for the branch. No writes to investigation state.
const L = preload("res://scripts/landmarks.gd")
var run

func _init(driver: Node) -> void:
    run=driver

func go(x: float,z: float) -> void:
    await run._walk(Vector3(x,0,z))

func tag() -> void:
    await go(2.33,16.14)
    await run._inspect(L.PUBLIC_PHONE,"public_phone")
    await run._click("回铃 · 细看")
    await run._snap("02d1_tag")
    await run._click("翻看背面")
    await run._click("继续",true)

func post(title: String) -> void:
    await go(2.32,L.POST_DOOR.z)
    await go(5.612,L.POST_DOOR.z)
    await run._inspect(L.POST_DOOR,"enter_post")
    await run._snap(title)

func leave() -> void:
    await go(0,2.926)
    await run._inspect(L.POST_EXIT,"exit")
    await go(2.346,L.POST_DOOR.z)

func order() -> void:
    await post("02l_workshop")
    await go(-2.191,1.35)
    await run._inspect(L.SERVICE_CARD,"wire_order")
    await run._snap("02m_order")
    await run._click("继续",true)
    await leave()

func wiring(paper: bool) -> void:
    await post("08a_return")
    await go(2.034,.91)
    await run._inspect(L.WIRE_PUNCH,"punch")
    for k in [KEY_2,KEY_1,KEY_1,KEY_SPACE]:
        await run._key(k)
    await run._snap("08b_reverse")
    for k in [KEY_R,KEY_1,KEY_1,KEY_2]:
        await run._key(k)
    await run._snap("08c_strip")
    await run._key(KEY_SPACE)
    await run._click("继续",true)
    await go(0,.94)
    await go(0,-.50)
    await run._inspect(L.PATCH_PANEL,"patch")
    for k in [KEY_1,KEY_4,KEY_2,KEY_5,KEY_3,KEY_6,KEY_SPACE]:
        await run._key(k)
    await run._snap("08d_open")
    for k in [KEY_R,KEY_5,KEY_1,KEY_2,KEY_6,KEY_3,KEY_4]:
        await run._key(k)
    await run._snap("08e_cords")
    await run._key(KEY_SPACE)
    await run._click("核对接线副联")
    await run._click("A. 可以确认")
    await run._snap("08f_limits")
    await run._click("B. 试线时")
    await run._click("继续走访")
    await run._snap("08g_power")
    await leave()
    if not paper:
        await go(-2.7,4.0)
        await run._inspect(L.SHOP_DOOR,"enter_shop")
        await go(-2.68,1.87)
        await run._inspect(L.SHOP_WITNESS+Vector3.UP*1.42,"npc_shop")
        await deliver(false)
        await go(0,3.5)
        await run._inspect(L.SHOP_EXIT,"exit")
        await go(1.90,5.11)

func deliver(paper: bool) -> void:
    await run._click("回铃 · 把副联")
    await run._click("先留在案卷")
    await run._click("回铃 · 把副联")
    await run._click("确定交给")
    await run._snap("27a_desk" if paper else "08h_home")
    await run._click("结束问话",true)
    await run._key(KEY_J)
    await run._click("回铃 · 邮政所")
    await run._snap("27b_notes" if paper else "08i_notes")
    await run._key(KEY_ESCAPE)

func after_ending() -> void:
    await go(2.4,-8.)
    await run._inspect(L.RADIO_DOOR,"enter_radio")
    await go(3.35,2.363)
    await run._inspect(Vector3(3.35,1.42,.5),"npc_radio")
    await deliver(true)
    await go(-2.8,3.581)
    await run._inspect(L.RADIO_EXIT,"exit")
    await go(.59,15.19)
