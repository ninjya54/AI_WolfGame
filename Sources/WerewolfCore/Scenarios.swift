// 立場の並びは Player の id。0〜4 が AI、最後が人間
extension Scenario {
    public static let all = [trip, inn, train, island, school, ship, mansion, festival, museum, station, film]

    public static let inn = Scenario(
        id: "inn", title: "雪に閉ざされた旅館",
        opening: "山あいの古い旅館「雪見荘」。大雪で道がふさがり、電話も通じません。今朝、帳場で番頭さんが倒れているのが見つかりました。残っていたのは、獣のような爪あと。人に化けた人狼が、この5人の中にいます。",
        jail: "離れの蔵",
        parts: [
            Part(title: "学生", intro: "卒業旅行で、一人で泊まりに来た学生。", acting: "好奇心が強く、怖がりながらも事件に首を突っこみたがる", ages: [.young]),
            Part(title: "近所の住人", intro: "毎晩、宿の風呂に入りに来る近所の人。", acting: "昔話が好きで、よそ者には少し厳しい", ages: [.adult, .elder]),
            Part(title: "作家", intro: "ひと月前から泊まりこんでいる推理作家。", acting: "人をよく観察していて、つい小説の筋書きのように考える"),
            Part(title: "宿の主人", intro: "旅館を切り盛りする主人。", acting: "宿の評判とお客の安全を何より気にしている", ages: [.adult, .elder]),
            Part(title: "料理人", intro: "旅館の台所をまかされている料理人。", acting: "仕事に誇りがあり、台所を疑われると黙っていられない", ages: [.adult, .elder]),
            Part(title: "泊まり客", intro: "昨日の夕方に着いたばかりの泊まり客。", acting: ""),
        ],
        ties: [
            Tie(first: 3, second: 4, text: "10年いっしょに働いてきた", isFriendly: true),
            Tie(first: 1, second: 3, text: "土地の境目のことでもめている", isFriendly: false),
            Tie(first: 0, second: 2, text: "{0}は{2}の小説の愛読者", isFriendly: true),
            Tie(first: 1, second: 5, text: "昨日、駅から宿まで道案内をした", isFriendly: true),
        ],
        sightings: [
            Sighting(what: "夜中に帳場の前に立っていた", excuse: "水をもらいに行っただけ"),
            Sighting(what: "明け方に濡れた上着を干していた", excuse: "雪かきを手伝っていただけ"),
            Sighting(what: "裏口からこっそり入ってきた", excuse: "雪の様子を見に出ただけ"),
            Sighting(what: "番頭さんと小声で言い争っていた", excuse: "勘定のことを確かめていただけ"),
            Sighting(what: "廊下で何かを拭き取っていた", excuse: "こぼしたお茶を拭いていただけ"),
            Sighting(what: "灯りもつけずに階段を下りていった", excuse: "寝ぼけて部屋を間違えただけ"),
        ],
        alibis: [
            "遅くまで広間でこたつに入っていた",
            "風呂場で鼻歌を歌っていた",
            "部屋の灯りをつけたまま本を読んでいた",
            "停電のあいだ、広間でみんなを励ましていた",
            "湯冷めしたと言って早くに部屋へ戻った",
        ],
        traces: [
            Trace(
                text: "裏口が、合鍵で開けられていました。宿の勝手を知る人のしわざかもしれません。",
                reason: "宿の勝手をよく知っている", fits: [1, 3, 4]),
            Trace(
                text: "宿帳の一枚が破り取られていました。名前を見られたくない泊まり客のしわざかもしれません。",
                reason: "宿帳に名前が載っている", fits: [0, 2, 5]),
            Trace(
                text: "番頭さんは昨夜「あの人の様子がおかしい」と、長く知っている人のことを話していたそうです。",
                reason: "番頭さんと前から顔見知りだった", fits: [1, 2, 3]),
            Trace(
                text: "帳場のそばに、台所の包みと駅の切符が落ちていました。台所に出入りした人か、駅から来た人の物かもしれません。",
                reason: "台所か駅の物を持っていてもおかしくない", fits: [0, 4, 5]),
        ])

    static let train = Scenario(
        id: "train", title: "夜行列車・銀星号",
        opening: "北へ向かう夜行列車「銀星号」。深い谷の鉄橋の手前で、列車が止まってしまいました。食堂車では車掌さんが倒れ、窓には獣の爪あと。乗り合わせた5人は、全員がまったくの初対面です。この中に人狼がいます。",
        jail: "貨物車",
        parts: [
            Part(title: "ピアニスト", intro: "演奏会へ向かうピアニスト。", acting: "音に敏感で、明るくふるまうが本番前で緊張している"),
            Part(title: "時計職人", intro: "古い時計を届けに行く職人。", acting: "時間に細かく、つじつまの合わない話が気になる"),
            Part(title: "医者", intro: "休暇中だという医者。", acting: "冷静だが、自分の素性を聞かれるのを嫌がる"),
            Part(title: "占星術好き", intro: "星を見るために旅をしている人。", acting: "おっとりしているが、人の嘘には敏感"),
            Part(title: "登山家", intro: "雪山をめざす登山家。", acting: "体力に自信があり、じっとしているのが苦手"),
            Part(title: "乗客", intro: "遠くの町の友人を訪ねる乗客。", acting: ""),
        ],
        ties: [],
        sightings: [
            Sighting(what: "夜中に食堂車のほうへ歩いていった", excuse: "眠れなくて飲み物を探していただけ"),
            Sighting(what: "車掌さんの帽子を手に持っていた", excuse: "落ちていたのを拾っただけ"),
            Sighting(what: "デッキで窓の外に何かを捨てていた", excuse: "食べかすを捨てていただけ"),
            Sighting(what: "知らない人の客室をのぞいていた", excuse: "自分の部屋と間違えただけ"),
            Sighting(what: "列車が止まる直前に走っていた", excuse: "忘れ物を取りに戻っただけ"),
            Sighting(what: "手に赤いしみをつけていた", excuse: "ぶどう酒をこぼしただけ"),
        ],
        alibis: [
            "列車が止まったとき、座席でぐっすり眠っていた",
            "隣の車両で子どもの相手をしていた",
            "ずっと窓の外の星をながめていた",
            "席で手紙を書いていた",
            "大きないびきをかいて寝ていた",
        ],
        traces: [
            Trace(
                text: "車掌さんの傷は、急所を正確にねらっています。手先の器用な人のしわざかもしれません。",
                reason: "手先が器用だ", fits: [0, 1, 2]),
            Trace(
                text: "屋根の上に足あとがありました。身軽で外に慣れた人か、荷物の少ない人のしわざかもしれません。",
                reason: "身軽に外を動けそうだ", fits: [3, 4, 5]),
            Trace(
                text: "止まった時刻に、寝台の明かりが3つ消えていました。先頭側の客室の人は、姿を見られていません。",
                reason: "先頭側の客室にいた", fits: [0, 3, 4]),
            Trace(
                text: "切符の控えから、行き先を変えた人がいるとわかりました。後ろ側の客室の人です。",
                reason: "後ろ側の客室にいた", fits: [1, 2, 5]),
        ])

    static let island = Scenario(
        id: "island", title: "嵐の無人島",
        opening: "釣り船の故障で流れ着いた、小さな無人島。嵐で助けは当分来ません。夜明けに、船長さんがたき火のそばで倒れていました。砂には、途中から獣に変わる足あと。人狼は、この5人の中にいます。",
        jail: "岩場のほら穴",
        parts: [
            Part(title: "配信者", intro: "島めぐりの動画を撮っている配信者。", acting: "にぎやかで、場が静かになると不安になる", ages: [.young, .adult]),
            Part(title: "元漁師", intro: "この海をよく知る元漁師。", acting: "海の怖さを知っていて、軽はずみな行動をしかる", ages: [.elder]),
            Part(title: "生物学者", intro: "めずらしい鳥を調べに来た学者。", acting: "何でも証拠で考えたがり、思いこみをきらう", ages: [.adult, .elder]),
            Part(title: "保育士", intro: "休みを取って遊びに来た保育士。", acting: "みんなの体調を気にかけるが、怒ると頑固", ages: [.young, .adult]),
            Part(title: "船員", intro: "釣り船で働く船員。", acting: "船長を尊敬していて、早く犯人を見つけたい", ages: [.young, .adult]),
            Part(title: "釣り客", intro: "初めて船釣りに参加した客。", acting: ""),
        ],
        ties: [
            Tie(first: 1, second: 4, text: "{1}が{4}に船の仕事を教えた", isFriendly: true),
            Tie(first: 0, second: 3, text: "動画を通じて知り合った友達", isFriendly: true),
            Tie(first: 0, second: 2, text: "鳥の巣に近づいたことで口げんかをした", isFriendly: false),
            Tie(first: 4, second: 5, text: "船で釣りのしかたを教わった", isFriendly: true),
        ],
        sightings: [
            Sighting(what: "夜中に船長さんのそばにしゃがんでいた", excuse: "たき火に木を足していただけ"),
            Sighting(what: "一人で森の奥へ入っていった", excuse: "たきぎを拾いに行っただけ"),
            Sighting(what: "無線機をいじっていた", excuse: "助けを呼べないか試していただけ"),
            Sighting(what: "海で手を何度も洗っていた", excuse: "魚をさばいた手を洗っていただけ"),
            Sighting(what: "食料の袋を隠していた", excuse: "雨に濡れないように移しただけ"),
            Sighting(what: "足あとを足で消していた", excuse: "知らずに踏んでしまっただけ"),
        ],
        alibis: [
            "雨よけの下で毛布にくるまって寝ていた",
            "夜通し、助けの船が来ないか見張っていた",
            "みんなの服を火のそばで乾かしていた",
            "水をためる入れ物を作っていた",
            "寒いと言って、火のそばを離れなかった",
        ],
        traces: [
            Trace(
                text: "船の道具箱が開けられていました。船の扱いに慣れた人か、船で道具に触れた人のしわざかもしれません。",
                reason: "船の道具に触れていた", fits: [1, 4, 5]),
            Trace(
                text: "足あとの始まりは、鳥の巣のある森でした。森を歩き回っていた人のしわざかもしれません。",
                reason: "森のほうを歩き回っていた", fits: [0, 2, 3]),
            Trace(
                text: "たき火のそばに、薬の包みとカメラのふた、結んだロープが落ちていました。",
                reason: "落ちていた物の持ち主かもしれない", fits: [0, 3, 4]),
            Trace(
                text: "船長さんは寝る前に「あの人は海のことを聞きすぎる」と話していたそうです。",
                reason: "船長さんに海のことを熱心に聞いていた", fits: [1, 2, 5]),
        ])

    static let school = Scenario(
        id: "school", title: "文化祭前夜の校舎",
        opening: "文化祭の前夜、準備で残っていた5人は、大雨で校舎から出られなくなりました。停電が明けると、見回りの警備員さんが理科室で倒れていました。黒板には大きな爪あと。人狼は、この中にいます。",
        jail: "体育倉庫",
        parts: [
            Part(title: "演劇部員", intro: "主役をつとめる演劇部の生徒。", acting: "明るく大げさで、明日の本番が中止になるのを恐れている", ages: [.young]),
            Part(title: "用務員", intro: "長くこの学校にいる用務員。", acting: "校舎のことは何でも知っていて、生徒思い", ages: [.adult, .elder]),
            Part(title: "理科の先生", intro: "理科室を管理している先生。", acting: "理屈っぽく、理科室を疑われて少しあせっている", ages: [.adult, .elder]),
            Part(title: "美術部員", intro: "舞台の絵をかいている美術部の生徒。", acting: "のんびりしているが、絵を汚されるとひどく怒る", ages: [.young]),
            Part(title: "応援団長", intro: "大道具を手伝う応援団長。", acting: "声が大きく正義感が強い。早とちりしやすい", ages: [.young]),
            Part(title: "実行委員", intro: "文化祭の実行委員。", acting: ""),
        ],
        ties: [
            Tie(first: 0, second: 3, text: "小さいころからの親友", isFriendly: true),
            Tie(first: 0, second: 4, text: "大道具を壊されたことでけんか中", isFriendly: false),
            Tie(first: 1, second: 2, text: "理科室の鍵の扱いでもめている", isFriendly: false),
            Tie(first: 4, second: 5, text: "同じ組で席がとなり", isFriendly: true),
            Tie(first: 3, second: 5, text: "いっしょに看板を作った", isFriendly: true),
        ],
        sightings: [
            Sighting(what: "停電のあいだに理科室のほうへ走っていった", excuse: "懐中電灯を探しに行っただけ"),
            Sighting(what: "職員室の鍵箱を開けていた", excuse: "教室の鍵を返していただけ"),
            Sighting(what: "手に絵の具のような赤い汚れをつけていた", excuse: "看板の色ぬりを手伝っていただけ"),
            Sighting(what: "狼の衣装を抱えて階段を上っていた", excuse: "衣装を部室に戻していただけ"),
            Sighting(what: "警備員さんのあとをつけていた", excuse: "戸じまりのことを聞きたかっただけ"),
            Sighting(what: "誰もいないはずの廊下で足音を忍ばせていた", excuse: "みんなを驚かせようとしただけ"),
        ],
        alibis: [
            "停電のあいだ、ずっと体育館で歌っていた",
            "舞台のそでで居眠りをしていた",
            "教室で飾りつけの花を折っていた",
            "停電がこわくて、入口から動かなかった",
            "放送室で明日の曲を選んでいた",
        ],
        traces: [
            Trace(
                text: "理科室は、鍵で開けられていました。鍵を持ち出せる人のしわざかもしれません。",
                reason: "校舎の鍵を持ち出せる", fits: [1, 2, 5]),
            Trace(
                text: "床に、舞台用の布の切れはしが落ちていました。舞台の準備をしていた人のしわざかもしれません。",
                reason: "舞台の準備をしていた", fits: [0, 3, 4]),
            Trace(
                text: "警備員さんの手帳には「生徒が夜の校舎にいる」と書かれていました。舞台か式の係の人のことかもしれません。",
                reason: "夜の校舎を歩き回る係だった", fits: [0, 4, 5]),
            Trace(
                text: "黒板の爪あとは、絵の具と薬品で消されかけていました。それを扱える人のしわざかもしれません。",
                reason: "絵の具や薬品を扱える", fits: [1, 2, 3]),
        ])

    static let ship = Scenario(
        id: "ship", title: "豪華客船・月光丸",
        opening: "満月の海を行く豪華客船「月光丸」。晩さん会のあと、船の金庫室の前で一等航海士が倒れていました。鉄の扉には深い爪あと。次の港まで二日。その場にいた5人の中に、人狼がいます。",
        jail: "船底の倉庫",
        parts: [
            Part(title: "歌手", intro: "晩さん会の舞台に立つ歌手。", acting: "人なつこく華やか。人気が落ちることを気にしている"),
            Part(title: "骨とう商", intro: "古い宝石を商う商人。", acting: "目利きが自慢で、ものの値段にうるさい", ages: [.adult, .elder]),
            Part(title: "探偵", intro: "ある依頼で船に乗った探偵。", acting: "すべてを見抜いているような話し方をしたがる"),
            Part(title: "資産家", intro: "一人で船旅を楽しむお金持ち。", acting: "おっとりしているが、だまされることを何よりきらう", ages: [.adult, .elder]),
            Part(title: "機関士", intro: "船の機械を守る機関士。", acting: "現場ひとすじで、気取った話し方の人が苦手"),
            Part(title: "招待客", intro: "くじで船旅が当たった客。", acting: ""),
        ],
        ties: [
            Tie(first: 1, second: 3, text: "にせ物の首飾りを売った、売らないでもめている", isFriendly: false),
            Tie(first: 2, second: 3, text: "{3}が{2}に人探しを頼んでいる", isFriendly: true),
            Tie(first: 0, second: 4, text: "同じ港町の出身", isFriendly: true),
            Tie(first: 0, second: 5, text: "晩さん会で同じテーブルだった", isFriendly: true),
        ],
        sightings: [
            Sighting(what: "金庫室の前をうろついていた", excuse: "道に迷っていただけ"),
            Sighting(what: "航海士に包みを渡していた", excuse: "落とし物を届けただけ"),
            Sighting(what: "真夜中の甲板で、月に向かって立ちつくしていた", excuse: "船酔いをさましていただけ"),
            Sighting(what: "やぶれた手袋を海に捨てていた", excuse: "古くなった物を捨てただけ"),
            Sighting(what: "船の見取り図をこっそり見ていた", excuse: "食堂の場所を確かめていただけ"),
            Sighting(what: "鉄の扉に耳を当てていた", excuse: "変な音が気になっただけ"),
        ],
        alibis: [
            "踊りの輪の中でずっと踊っていた",
            "遊戯室でトランプに負け続けていた",
            "甲板の長いすで眠りこんでいた",
            "船酔いで医務室にいた",
            "食堂で甘い物を山ほど食べていた",
        ],
        traces: [
            Trace(
                text: "金庫の中では、宝石だけが動かされていました。宝石に詳しい人か、宝石に縁のある人のしわざかもしれません。",
                reason: "宝石に縁がある", fits: [0, 1, 3]),
            Trace(
                text: "扉の前に、油のついた足あとがありました。船の裏側まで歩き回った人のしわざかもしれません。",
                reason: "船の中を歩き回っていた", fits: [2, 4, 5]),
            Trace(
                text: "航海士の予定表に「夜、相談」とありました。航海士と約束のあった人のことかもしれません。",
                reason: "航海士と話す約束をしていた", fits: [1, 2, 4]),
            Trace(
                text: "現場には、晩さん会の花かざりが落ちていました。正面の席にいた人の物かもしれません。",
                reason: "花かざりのある席にいた", fits: [0, 3, 5]),
        ])
}
