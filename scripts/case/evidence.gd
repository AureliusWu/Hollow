extends RefCounted
## Stable save IDs. Keep first-hand records distinct from witness testimony.
const Circuit = preload("res://scripts/lines/circuit.gd")
const Roll = preload("res://scripts/darkroom/roll.gd")
const Inquiry = preload("res://scripts/inquiry.gd")
const ReturnFile = preload("res://scripts/case/return_file.gd")
const ENTRIES := {
    "poster": {
        "name": "寻人启事",
        "text": "2003 年 7 月 17 日，21:10。林小禾，女，11 岁，于镇小学放学后失踪。告示右下角的印章颜色异常新。"
    },
    "ledger": {
        "name": "小卖部账本",
        "text": "7 月 20 日，汽水壹瓶，赊。姓名栏写着“林小禾”。\n\n纸背还留着铅笔的压痕，字迹与上下两行相同。谁在柜台前报了这个名字？"
    },
    "log": {
        "name": "广播站值班日志",
        "text": "2003 年 7 月 17 日，22:16。临时播报寻人启事。值班员写着：播完以后，镇上有人敲门。"
    },
    "tape": {
        "name": "21:47 的录音",
        "text": "7 月 17 日 21:47，值班室内线。\n\n一个听来很像林小禾的声音说，“有人替我回家了。”\n\n磁带只记下了声音，听不出人在哪里。"
    },
    "ritual": {
        "name": "封声残页",
        "text": "地方仪式的残本记载：夏夜封声，不呼全名，不以铜喉代人传名。后有批注：『它记下声，却不识人。』"
    },
    "calendar": {
        "name": "小卖部旧日历",
        "text": "撕到 2003 年七月的挂历还在墙上，背面写着：『小禾说她已经回家了，不要再找她。』墨迹看起来不像二十多年前留下的。"
    },
    "broadcast_notice": {
        "name": "广播站停播通知",
        "text": "镇广播站在 2003 年 7 月 18 日接到停播通知：『午夜起禁止寻人广播，禁止连续三次宣读同一姓名。』通知上的签字无法辨认。"
    },
    "tablet": {
        "name": "无名牌位",
        "text": "祠堂正中的牌位没有姓氏，只有两个深浅不同的刻痕。香灰沿桌边排成整齐的线，像有人在数经过这里的声音。"
    },
    "shop_testimony": {
        "name": "吴婶的证词",
        "text": "7 月 20 日小卖部账本上的林小禾，是吴婶丈夫隔着卷帘门听人报出的名字。吴婶没有看见小禾本人。姓名记录不等于在场证明。"
    },
    "radio_testimony": {
        "name": "陈站长的证词",
        "text": "21:47 听到的是广播站内线监听设备的声音，当时没有对全镇播放。22:16 才正式播报寻人启事；这两个时间对应不同事件。"
    },
    "town_echo": {
        "name": "镇中心的回声",
        "text": "从广播站回到街上时，原本空荡的巷口响起三次敲门声。广播喇叭没有接电，却传来一句：『怀声镇的乡亲，请不要回答。』声音与录音内的异常节奏一致。"
    },
    "phone_whisper": {
        "name": "无人的公用电话",
        "text": "广播站的录音之后，公用电话竟然自己响了三声。听筒里没有语言，只有与林小禾录音同样的断续节拍。电话线已被剪断，柜体上仍贴着『九月起撤机』的旧告示。"
    },
    "school_register": {
        "name": "小学夜间交接簿",
        "text": "2003 年 7 月 17 日，暑期播音训练晚课于 20:30 结束。20:43，老师登记林小禾独自离校，播音组学生证号 017。\n\n翻过纸页，背面有个被雨洇开的蓝色船印，隐约能读出“河埠渡运”。交接簿没有写她去了哪儿。"
    },
    "school_notebook": {
        "name": "林小禾的练声簿",
        "text": "林小禾在广播练习本边缘写着：『我念完一句，机器里总有个声音比我慢一点；我停下，它还在接着念。』这只是孩子的记录，尚不能证实声音来自何处。"
    },
    "identity_check": {
        "name": "证据互证：名字与目击",
        "text": "学校交接簿记录她 7 月 17 日 20:43 离校，7 月 20 日小卖部账本却出现她的名字。吴婶指出记账来自隔门传来的自报姓名，没有任何人确认报名字的是林小禾本人。账本不能证明失踪者返回。"
    },
    "broadcast_crosscheck": {"name": "关联：声音出现与全镇传播", "text": Inquiry.THREADS["broadcast"]["text"]},
    "voice_boundary": {"name": "关联：练声与回声", "text": Inquiry.THREADS["origin"]["text"]},
    "notice_crosscheck": {"name": "关联：播报与停播通知", "text": Inquiry.THREADS["notice"]["text"]},
    "ritual_boundary": {"name": "关联：禁忌与电话", "text": Inquiry.THREADS["folklore"]["text"]},
    "shop_door_account": {"name": Inquiry.FOLLOWUPS["npc_shop"][0]["label"], "text": Inquiry.FOLLOWUPS["npc_shop"][0]["text"]},
    "calendar_testimony": {"name": Inquiry.FOLLOWUPS["npc_shop"][1]["label"], "text": Inquiry.FOLLOWUPS["npc_shop"][1]["text"]},
    "practice_testimony": {"name": Inquiry.FOLLOWUPS["npc_radio"][0]["label"], "text": Inquiry.FOLLOWUPS["npc_radio"][0]["text"]},
    "notice_testimony": {"name": Inquiry.FOLLOWUPS["npc_radio"][1]["label"], "text": Inquiry.FOLLOWUPS["npc_radio"][1]["text"]},
    "ledger_crosscheck": {
        "name": "账本与证词的互证",
        "text": "7 月 20 日账本确实记下了“林小禾”，但吴婶没有目击本人；写下名字的人只听见卷帘门外有人自报姓名。记录证明有人报出了名字，不能证明失踪者已回来。声音、名字与本人，必须分别核对。"
    },
    "ferry_manifest": ReturnFile.CASE_RECORDS["ferry_manifest"],
    "ferry_receipt": ReturnFile.CASE_RECORDS["ferry_receipt"],
    "withdrawal_note": ReturnFile.CASE_RECORDS["withdrawal_note"],
    "return_track": ReturnFile.CASE_RECORDS["return_track"],
    "return_verified": ReturnFile.CASE_RECORDS["return_verified"],
    "end_air": ReturnFile.CASE_RECORDS["end_air"],
    "end_paper": ReturnFile.CASE_RECORDS["end_paper"],
    "last_letter": ReturnFile.CASE_RECORDS["last_letter"],
    "raincoat": Roll.RECORDS["raincoat"],
    "lab_envelope": Roll.RECORDS["lab_envelope"],
    "quay_print": Roll.RECORDS["quay_print"],
    "threshold_print": Roll.RECORDS["threshold_print"],
    "patch_link": Roll.RECORDS["patch_link"],
    "hand_link": Roll.RECORDS["hand_link"],
    "coat_route": Roll.RECORDS["coat_route"],
    "coat_account": Roll.RECORDS["coat_account"],
    "wire_order": Circuit.RECORDS["wire_order"],
    "wire_tag": Circuit.RECORDS["wire_tag"],
    "wire_shop": Circuit.RECORDS["wire_shop"],
    "wire_radio": Circuit.RECORDS["wire_radio"],
    "wire_strip": Circuit.RECORDS["wire_strip"],
    "wire_patch": Circuit.RECORDS["wire_patch"],
    "wire_limit": Circuit.RECORDS["wire_limit"],
    "wire_home": Circuit.RECORDS["wire_home"],
    "wire_desk": Circuit.RECORDS["wire_desk"]
}
