extends RefCounted
## Case 01 witnesses: testimony is fallible, not supernatural proof.
## Lin Xiaohe, missing 21:10 on 2003-07-17; tape 21:47; public broadcast 22:16.
const PEOPLE := {
    "npc_shop": {
        "short_name": "吴婶 · 小卖部守店人",
        "name": "吴婶 · 小卖部守店人",
        "intro": "『喝汽水吗？』吴婶见你往柜台上的旧账簿看，把它往自己跟前挪了挪。\n\n『哦，来问以前的事？你问吧。』",
        "topics": [
            {
                "id": "ledger",
                "label": "问：7 月 20 日这瓶汽水，是小禾自己来赊的吗？",
                "text": "『二十号那笔？是我家那口子记的。他说，卷帘门外头有个姑娘要赊瓶汽水，报的名字是林小禾。』\n\n『门没开，他没见着脸。我也是第二天听他说的。那天他就出远门了。』",
                "evidence": "shop_testimony"
            },
            {
                "id": "night",
                "label": "问：为什么那晚听见叫门，你没开？",
                "text": "『十七号晚上，广播过后，我听见门外有人喊。我没开。打小老人就交代，夜里有人叫名字，别隔着门答应。』\n\n『后来跟街坊一说，好几家也听见了。都说听着像自家孩子。』",
                "evidence": ""
            }
        ]
    },
    "npc_radio": {
        "short_name": "陈站长 · 广播站值班员",
        "name": "陈站长 · 旧广播站值班员",
        "intro": "陈站长从镜片上方看了你一眼。\n\n『站早就停了。你要听带子？行，音量拧小点。』",
        "topics": [
            {
                "id": "tape",
                "label": "问：21:47 录到的声音，街上的喇叭也放了吗？",
                "text": "『先响的是这台内线监听机。21:47，我在值班室录的，外头的喇叭没开。那声儿……我听着像小禾。』\n\n『到 22:16 我才开全镇的喇叭，念的是寻人启事。』",
                "evidence": "radio_testimony"
            },
            {
                "id": "order",
                "label": "问：停播通知是哪天送到站里的？",
                "text": "『墙上这张？七月十八号送来的。你问十七号晚上啊，那是另一张纸，手写的，没盖章。说找人可以，别一遍遍喊名字。』\n\n『我当时以为是镇上哪位老人的讲究，没往心里去。』",
                "evidence": ""
            }
        ]
    }
}
