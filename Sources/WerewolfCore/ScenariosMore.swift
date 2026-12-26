// 立場の並びは Player の id。0〜4 が AI、最後が人間
extension Scenario {
    static let mansion = Scenario(
        id: "mansion", title: "遺言の洋館",
        opening: "森の奥の洋館に、亡くなった当主の遺言を聞くために5人が集められました。ところが夜のうちに弁護士さんが襲われ、遺言状が消えました。書斎の床には獣の毛。つり橋も落とされています。人狼は、この中にいます。",
        jail: "地下のワイン蔵",
        parts: [
            Part(title: "孫", intro: "当主にかわいがられていた孫。", acting: "素直で涙もろいが、財産の話になると口ごもる", ages: [.young]),
            Part(title: "執事", intro: "40年つかえてきた執事。", acting: "当主への忠義があつく、屋敷を荒らされるのが許せない", ages: [.elder]),
            Part(title: "もう一人の孫", intro: "都会で学者をしている、当主のもう一人の孫。", acting: "冷静だが、親せきからは冷たい人だと思われている", ages: [.adult]),
            Part(title: "看護師", intro: "当主の最期をみとった看護師。", acting: "やさしく慎重。当主から聞いた秘密を気にしている", ages: [.young, .adult]),
            Part(title: "庭師", intro: "住みこみで働く庭師。", acting: "ぶっきらぼうだが情にあつい。疑われるのが大きらい", ages: [.adult, .elder]),
            Part(title: "遠い親せき", intro: "名前も知らない当主から、突然招かれた人。", acting: ""),
        ],
        ties: [
            Tie(first: 0, second: 2, text: "いとこどうしだが、財産のことで仲が悪い", isFriendly: false),
            Tie(first: 0, second: 1, text: "{1}が{0}の世話を、生まれたときからしてきた", isFriendly: true),
            Tie(first: 1, second: 4, text: "長年いっしょに屋敷を守ってきた", isFriendly: true),
            Tie(first: 2, second: 3, text: "当主の薬のことで言い争った", isFriendly: false),
            Tie(first: 3, second: 5, text: "来る途中の馬車でいっしょだった", isFriendly: true),
        ],
        sightings: [
            Sighting(what: "夜中に書斎から出てきた", excuse: "本を借りに行っただけ"),
            Sighting(what: "暖炉で紙を燃やしていた", excuse: "古い手紙で火をつけただけ"),
            Sighting(what: "つり橋のほうから戻ってきた", excuse: "外の空気を吸いに出ただけ"),
            Sighting(what: "弁護士さんの部屋の戸をたたいていた", excuse: "明日の時間を聞きに行っただけ"),
            Sighting(what: "上着についた毛をはらっていた", excuse: "屋敷の犬をなでていただけ"),
            Sighting(what: "当主の肖像画の裏を探っていた", excuse: "曲がっていたのを直しただけ"),
        ],
        alibis: [
            "居間で遅くまで思い出話をしていた",
            "礼拝室で静かに祈っていた",
            "台所で温かい飲み物を作っていた",
            "頭が痛いと言って早くに休んだ",
            "音楽室でずっとオルゴールを聞いていた",
        ],
        traces: [
            Trace(
                text: "書斎には隠し戸から入ったあとがありました。屋敷で暮らしたことのある人のしわざかもしれません。",
                reason: "屋敷のつくりを知っている", fits: [0, 1, 4]),
            Trace(
                text: "遺言状の封筒だけが残っていました。屋敷の外から来て、中身を知りたかった人のしわざかもしれません。",
                reason: "屋敷の外の人で、遺言の中身を知りたがっていた", fits: [2, 3, 5]),
            Trace(
                text: "遺言状の写しには、財産を分ける相手として親族の名前がありました。",
                reason: "財産を受け取る立場にある", fits: [0, 2, 5]),
            Trace(
                text: "弁護士さんの飲み物に、眠り薬が入っていました。飲み物や薬草を扱う人のしわざかもしれません。",
                reason: "飲み物や薬草を扱っていた", fits: [1, 3, 4]),
        ])

    static let festival = Scenario(
        id: "festival", title: "狼まつりの村",
        opening: "年に一度の「狼まつり」の夜。山の村で、みこしの前に神主さんが倒れていました。村の言い伝えでは、百年に一度、本物の人狼がまつりにまぎれこむといいます。橋は霧で渡れません。疑わしいのは、最後まで神社にいた5人です。",
        jail: "神社の納屋",
        parts: [
            Part(title: "舞い手", intro: "まつりで神様に舞をささげる舞い手。", acting: "まじめで元気。言い伝えを半分信じて、こわがっている", ages: [.young]),
            Part(title: "村長", intro: "村をまとめる村長。", acting: "村の評判を守りたくて、大ごとにしたくない", ages: [.elder]),
            Part(title: "民俗学者", intro: "狼の言い伝えを調べに来た学者。", acting: "珍しい話に目がなく、事件にも少しわくわくしている", ages: [.adult, .elder]),
            Part(title: "だんご屋", intro: "参道でだんごを売る店の主人。", acting: "話し好きで、村のうわさをよく知っている"),
            Part(title: "みこし担ぎ", intro: "みこしの先頭を担ぐ若者。", acting: "けんか早いが、村が大好き", ages: [.young]),
            Part(title: "観光客", intro: "まつりのうわさを聞いて来た観光客。", acting: ""),
        ],
        ties: [
            Tie(first: 0, second: 1, text: "{0}は{1}の孫", isFriendly: true),
            Tie(first: 0, second: 4, text: "幼なじみ", isFriendly: true),
            Tie(first: 1, second: 2, text: "村の秘密を本に書く、書かないでもめている", isFriendly: false),
            Tie(first: 3, second: 4, text: "だんごの代金のつけでもめている", isFriendly: false),
            Tie(first: 3, second: 5, text: "だんごをおまけしてもらった", isFriendly: true),
        ],
        sightings: [
            Sighting(what: "狼の面をつけて神社の裏にいた", excuse: "面を試しにかぶってみただけ"),
            Sighting(what: "神主さんを暗がりに呼び出していた", excuse: "明日の段取りを聞いただけ"),
            Sighting(what: "手を井戸の水で洗っていた", excuse: "だんごのたれがついただけ"),
            Sighting(what: "おそなえの前で何かを探していた", excuse: "さい銭を落としただけ"),
            Sighting(what: "霧の中へ一人で消えていった", excuse: "近道をしようとしただけ"),
            Sighting(what: "やぶれた着物を隠していた", excuse: "転んでやぶいたのが恥ずかしかっただけ"),
        ],
        alibis: [
            "やぐらの下でずっと太鼓をたたいていた",
            "酔った人の世話をしていた",
            "屋台の片づけを手伝っていた",
            "子どもたちに昔話を聞かせていた",
            "花火の場所取りをしていた",
        ],
        traces: [
            Trace(
                text: "神社の奥の戸が、きまりどおりの手順で開けられていました。まつりの作法を知る人のしわざかもしれません。",
                reason: "まつりの作法を知っている", fits: [0, 1, 2]),
            Trace(
                text: "地面に、だんごのたれと泥の足あとが残っていました。参道とみこしのあたりにいた人の物かもしれません。",
                reason: "参道のあたりにいた", fits: [3, 4, 5]),
            Trace(
                text: "神主さんは、言い伝えの古い巻物を誰かに見せる約束をしていました。",
                reason: "巻物を見たがっていた", fits: [1, 2, 5]),
            Trace(
                text: "みこしのひもがほどかれていました。支度の場にいた人のしわざかもしれません。",
                reason: "みこしの支度の場にいた", fits: [0, 3, 4]),
        ])

    static let museum = Scenario(
        id: "museum", title: "閉館後の美術館",
        opening: "閉館後の美術館で、名画「月と狼」の公開を祝う小さな集まりが開かれました。警報が鳴って扉がすべて閉まり、館長さんが絵の前で倒れていました。絵の中の狼だけが消えています。閉じこめられた5人の中に、人狼がいます。",
        jail: "地下の収蔵庫",
        parts: [
            Part(title: "学芸員", intro: "この展示を初めてまかされた学芸員。", acting: "はりきり屋で、失敗を人に知られるのをこわがる", ages: [.young, .adult]),
            Part(title: "寄贈者", intro: "名画を美術館に贈った人。", acting: "絵に思い入れが強く、扱いが雑だと怒る", ages: [.adult, .elder]),
            Part(title: "鑑定士", intro: "絵の真贋を調べる鑑定士。", acting: "細かいちがいを見逃さず、少し皮肉っぽい", ages: [.adult, .elder]),
            Part(title: "記者", intro: "美術雑誌の記者。", acting: "のんびりして見えるが、特ダネのにおいに敏感", ages: [.young, .adult]),
            Part(title: "警備員", intro: "夜の見回りをする警備員。", acting: "まっすぐで責任感が強い。自分の失敗だと感じている"),
            Part(title: "招待客", intro: "抽選で招かれた美術好き。", acting: ""),
        ],
        ties: [
            Tie(first: 1, second: 2, text: "名画はにせ物だと言われて怒っている", isFriendly: false),
            Tie(first: 0, second: 4, text: "毎日いっしょに戸じまりをしている", isFriendly: true),
            Tie(first: 0, second: 3, text: "大学の先輩と後輩", isFriendly: true),
        ],
        sightings: [
            Sighting(what: "警報が鳴る直前に絵のそばを離れた", excuse: "絵を近くで見たかっただけ"),
            Sighting(what: "館長さんのカードを持っていた", excuse: "床に落ちていたのを拾っただけ"),
            Sighting(what: "展示室の明かりを消していた", excuse: "スイッチを間違えただけ"),
            Sighting(what: "絵の額に手をふれていた", excuse: "傾きを直そうとしただけ"),
            Sighting(what: "上着の中に何かを隠した", excuse: "眼鏡をしまっただけ"),
            Sighting(what: "閉まった扉を力ずくで開けようとしていた", excuse: "こわくて外に出たかっただけ"),
        ],
        alibis: [
            "ずっと飲み物の机の前にいた",
            "彫刻の前で熱心にメモを取っていた",
            "入口のいすで足を休めていた",
            "売店で絵はがきを選んでいた",
            "中庭で電話をかけようとしていた",
        ],
        traces: [
            Trace(
                text: "警報は、中の仕組みを知る人にしか止められない方法で切られていました。",
                reason: "美術館の仕組みを知っている", fits: [0, 2, 4]),
            Trace(
                text: "絵の裏に、招待状の切れはしがはさまっていました。招かれて来た人の物かもしれません。",
                reason: "招待状を持って来ていた", fits: [1, 3, 5]),
            Trace(
                text: "館長さんの手帳に「絵の秘密を話す」とありました。絵について聞き回っていた人が相手かもしれません。",
                reason: "絵について聞き回っていた", fits: [1, 2, 3]),
            Trace(
                text: "展示室の足あとは、案内の順路をそのまま歩いていました。順路どおりに動いた人のものかもしれません。",
                reason: "案内の順路を歩いていた", fits: [0, 4, 5]),
        ])

    static let station = Scenario(
        id: "station", title: "月面基地・第七区",
        opening: "地球との通信が切れた、月の小さな基地。酸素を管理していた隊長が、温室で倒れていました。隔壁には、あるはずのない獣の爪あと。満ちた地球の光の下で、人狼が目を覚ましたのです。基地に残る5人の中に、人狼がいます。",
        jail: "エアロック",
        parts: [
            Part(title: "通信士", intro: "地球との連絡を受け持つ通信士。", acting: "明るく話し好き。通信が切れて内心とても心細い"),
            Part(title: "技師長", intro: "基地を建てたときからいる技師長。", acting: "経験豊かで、若い人の無茶を心配している", ages: [.adult, .elder]),
            Part(title: "医師", intro: "隊員の健康を守る医師。", acting: "感情より数字を信じる。隊長の体調を気にしていた", ages: [.adult, .elder]),
            Part(title: "植物係", intro: "温室で野菜を育てる係。", acting: "植物に話しかけるほどのんびり屋。温室を荒らされて悲しい"),
            Part(title: "操縦士", intro: "月面車と着陸船の操縦士。", acting: "度胸があり、待つより動きたい"),
            Part(title: "新人隊員", intro: "3日前に地球から着いた新人。", acting: ""),
        ],
        ties: [
            Tie(first: 1, second: 4, text: "月面車の改造のことで対立している", isFriendly: false),
            Tie(first: 2, second: 3, text: "毎朝いっしょにお茶を飲む仲", isFriendly: true),
            Tie(first: 0, second: 4, text: "同じ船で月に来た仲間", isFriendly: true),
            Tie(first: 1, second: 5, text: "基地の仕事を教えてもらっている", isFriendly: true),
        ],
        sightings: [
            Sighting(what: "警報のあと、温室のほうから戻ってきた", excuse: "水やりの機械を見に行っただけ"),
            Sighting(what: "通信機の配線をさわっていた", excuse: "直せないか試しただけ"),
            Sighting(what: "隊長と酸素のことで言い争っていた", excuse: "残りの量を確かめていただけ"),
            Sighting(what: "地球の光をあびて、うなり声を出していた", excuse: "寝言を言っていただけ"),
            Sighting(what: "やぶれた手袋を捨てていた", excuse: "作業で引っかけただけ"),
            Sighting(what: "記録の画面を消していた", excuse: "間違えて押しただけ"),
        ],
        alibis: [
            "食堂でずっと将棋の相手をしていた",
            "寝床で音楽を聞いていた",
            "修理を手伝って工具を運んでいた",
            "運動室で走っていた",
            "地球に送る手紙を書いていた",
        ],
        traces: [
            Trace(
                text: "酸素の弁は、専用の手順で閉められていました。機械か体の管理にくわしい人のしわざかもしれません。",
                reason: "酸素の弁の手順を知っている", fits: [1, 2, 4]),
            Trace(
                text: "温室の入口に、ふだんは使わない靴の跡がありました。温室か居住区にいた人の物かもしれません。",
                reason: "温室か居住区のそばにいた", fits: [0, 3, 5]),
            Trace(
                text: "隊長は、地球からの最後の連絡について誰かに話していました。",
                reason: "最後の連絡の中身を知りたがっていた", fits: [0, 4, 5]),
            Trace(
                text: "温室の薬品だなが開いていました。ふだんから使う人のしわざかもしれません。",
                reason: "温室の薬品だなを使ったことがある", fits: [1, 2, 3]),
        ])

    static let film = Scenario(
        id: "film", title: "山奥の映画撮影",
        opening: "狼男の映画を撮るため、山奥の古い村に泊まりこんでいる撮影隊。昨夜、監督が撮影用の井戸のそばで倒れていました。作り物の爪では、こんな傷はつきません。車のタイヤはすべて裂かれています。残った5人の中に、本物の人狼がいます。",
        jail: "衣装部屋",
        parts: [
            Part(title: "新人俳優", intro: "初めて大きな役をもらった俳優。", acting: "前向きで努力家。役を失うのをこわがっている", ages: [.young, .adult]),
            Part(title: "ベテラン俳優", intro: "狼男を演じてきた名優。", acting: "芝居がかった話し方をし、昔の武勇伝をしたがる", ages: [.elder]),
            Part(title: "脚本家", intro: "何度も書き直しをさせられた脚本家。", acting: "皮肉屋で、話の筋が通らないと我慢できない", ages: [.adult, .elder]),
            Part(title: "メイク係", intro: "狼男の顔を作るメイク係。", acting: "おだやかだが、人の表情の変化を見逃さない"),
            Part(title: "スタント", intro: "危ない場面を代わりに演じるスタント担当。", acting: "体を張るのが誇り。口より先に体が動く", ages: [.young, .adult]),
            Part(title: "エキストラ", intro: "村人の役で呼ばれたエキストラ。", acting: ""),
        ],
        ties: [
            Tie(first: 1, second: 2, text: "せりふを減らされたことでもめている", isFriendly: false),
            Tie(first: 0, second: 3, text: "いつもいっしょに弁当を食べる仲", isFriendly: true),
            Tie(first: 1, second: 4, text: "{1}が{4}に芝居を一から教えてきた", isFriendly: true),
            Tie(first: 0, second: 5, text: "同じ場面の練習をいっしょにした", isFriendly: true),
            Tie(first: 2, second: 4, text: "危ない場面を書かれたことで言い争った", isFriendly: false),
        ],
        sightings: [
            Sighting(what: "夜中に井戸のほうへ歩いていった", excuse: "せりふの練習をしていただけ"),
            Sighting(what: "狼男の衣装を着て外にいた", excuse: "着心地を試していただけ"),
            Sighting(what: "監督のテントから出てきた", excuse: "明日の予定を聞いただけ"),
            Sighting(what: "車のそばでしゃがみこんでいた", excuse: "落とした鍵を探していただけ"),
            Sighting(what: "血のりの入れ物を洗っていた", excuse: "片づけを頼まれただけ"),
            Sighting(what: "台本を火にくべていた", excuse: "古い台本を処分しただけ"),
        ],
        alibis: [
            "たき火のそばで弁当を食べていた",
            "衣装をたたむのを手伝っていた",
            "早くから寝袋に入って寝ていた",
            "カメラの手入れを手伝っていた",
            "みんなの前で物まねをしていた",
        ],
        traces: [
            Trace(
                text: "傷あとは、映画の台本に書かれた襲い方とそっくりでした。台本をよく読みこんだ人のしわざかもしれません。",
                reason: "台本を細かく読みこんでいた", fits: [0, 1, 2]),
            Trace(
                text: "狼男の衣装が、しまった場所から動いていました。衣装や道具に近づける人のしわざかもしれません。",
                reason: "衣装や道具に近づけた", fits: [3, 4, 5]),
            Trace(
                text: "監督は昨夜、配役と撮影のやり方を変えると言っていました。困る人がいたかもしれません。",
                reason: "監督の変更で困る立場だった", fits: [0, 1, 4]),
            Trace(
                text: "井戸のそばに、化粧の粉とインクのしみがありました。粉やインクにふれた人の物かもしれません。",
                reason: "化粧の粉やインクにふれていた", fits: [2, 3, 5]),
        ])

    static let trip = Scenario(
        id: "trip", title: "修学旅行のホテル",
        opening: "修学旅行で泊まった、湖のほとりの古いホテル。消灯のあと、見回りをしていた添乗員さんが非常階段で倒れていました。壁には獣の爪あと。がけ崩れで道はふさがり、電話もつながりません。同じ班の5人の中に、人狼がいます。",
        jail: "ふとん部屋",
        parts: [
            Part(title: "生徒会長", intro: "成績も良く、先生に頼りにされている生徒会長。", acting: "いつも明るい優等生だが、班のいじめを止められなかったことを気にしている", ages: [.young]),
            Part(title: "担任の先生", intro: "今年で定年をむかえる担任の先生。", acting: "生徒を守りたいが、いじめに気づくのが遅れたことを悔やんでいる", ages: [.elder]),
            Part(title: "いじめられっ子", intro: "クラスで仲間外れにされ、いじめられている生徒。", acting: "人を信じるのが苦手。静かに周りをよく見ていて、言うときははっきり言う", ages: [.young]),
            Part(title: "保健委員", intro: "誰とでも話す、おだやかな保健委員。", acting: "もめごとがこわく、いじめを見て見ぬふりをしたことに後ろめたさがある", ages: [.young]),
            Part(title: "不良の頭", intro: "不良グループのリーダー。先生にもよく反抗する。", acting: "すぐかっとなるが仲間思い。本当はやりすぎたと思っていて、素直に言えない", ages: [.young]),
            Part(title: "同じ班", intro: "春に転校してきて、この班に入った生徒。", acting: ""),
        ],
        ties: [
            Tie(first: 0, second: 3, text: "小学校からの大の仲良し", isFriendly: true),
            Tie(first: 2, second: 4, text: "{4}の仲間が{2}をいじめている", isFriendly: false),
            Tie(first: 0, second: 4, text: "校則のことでいつも言い争っている", isFriendly: false),
            Tie(first: 1, second: 4, text: "呼び出しと説教のくり返しで仲が悪い", isFriendly: false),
            Tie(first: 1, second: 2, text: "{1}が{2}の相談にのっている", isFriendly: true),
            Tie(first: 3, second: 5, text: "転校してきた日に、最初に声をかけた", isFriendly: true),
        ],
        sightings: [
            Sighting(what: "消灯のあとに非常階段のほうへ歩いていった", excuse: "眠れなくて飲み物を買いに出ただけ"),
            Sighting(what: "添乗員さんに呼び止められて言い合っていた", excuse: "消灯を破って注意されただけ"),
            Sighting(what: "真夜中に洗面所で上着を洗っていた", excuse: "夕食のたれをこぼしただけ"),
            Sighting(what: "ほかの部屋の戸の前で聞き耳を立てていた", excuse: "友達が起きているか確かめただけ"),
            Sighting(what: "湖に向かって何かを投げ捨てていた", excuse: "石を投げて遊んでいただけ"),
            Sighting(what: "添乗員さんの名札を持っていた", excuse: "廊下で拾っただけ"),
        ],
        alibis: [
            "消灯のあとも部屋でまくら投げをしていた",
            "ふとんをかぶって朝までいびきをかいていた",
            "部屋でこわい話をしてみんなを笑わせていた",
            "ロビーで家へのおみやげを選んでいた",
            "具合の悪い子につきそっていた",
        ],
        traces: [
            Trace(
                text: "非常階段の戸は、部屋の鍵の束を使って開けられていました。鍵を預かれる立場の人のしわざかもしれません。",
                reason: "部屋の鍵を預かれる立場だった", fits: [0, 1, 3]),
            Trace(
                text: "添乗員さんの手帳に「夜、外に出ていた生徒」と書かれていました。部屋を抜け出した人のことかもしれません。",
                reason: "夜に部屋を抜け出していた", fits: [2, 4, 5]),
            Trace(
                text: "現場に、班のもめごとを書いた手紙が落ちていました。いじめに関わりのある人の物かもしれません。",
                reason: "手紙に書かれたもめごとに関わりがある", fits: [1, 2, 4]),
            Trace(
                text: "添乗員さんは昨夜、班の部屋割りを変える話を生徒としていました。その生徒が何か知っているかもしれません。",
                reason: "部屋割りのことで添乗員さんと話していた", fits: [0, 3, 5]),
        ])
}
