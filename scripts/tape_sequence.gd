extends RefCounted
## Scripted four-beat recording sequence. Text is original fiction; audio is generated at runtime.
## The 21:47 source is a private monitor, not the 22:16 public broadcast.
const BEATS := [
    {
        "clock": "21:47:00",
        "marker": "磁带起转",
        "scene": "咔嗒。卷盘转起来，你的指尖还搭在播放键上。\n红灯没亮。墙上的影子动了一下。",
        "caption": "【旧磁带 · 内线监听】",
        "sound": "tape_leader"
    },
    {
        "clock": "21:47:08",
        "marker": "线路接通",
        "scene": "耳机里响起一阵电流声，断了，又响。\n没人报名字。",
        "caption": "【沙沙……滋……线路接通】",
        "sound": "tape_line"
    },
    {
        "clock": "21:47:19",
        "marker": "带里的人声",
        "scene": "声音很轻，听着像个孩子。说到“回家”两个字，反倒清楚起来。",
        "caption": "【文字转录】\n『有人替我回家了。』",
        "sound": "tape_echo"
    },
    {
        "clock": "21:47:26",
        "marker": "留白",
        "scene": "话音断了，卷盘还在转。窗外的日光灯暗了一下。\n你记下 21:47。那则寻人启事是 22:16 才播的。",
        "caption": "【记录完毕：21:47 先于 22:16】",
        "sound": "tape_stop"
    }
]

static func count() -> int:
    return BEATS.size()

static func beat(index: int) -> Dictionary:
    if index < 0 or index >= BEATS.size():
        return {}
    return BEATS[index]

static func cue(index: int) -> String:
    return str(beat(index).get("sound", ""))
