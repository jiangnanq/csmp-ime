import Foundation

/// 书卷表，与电脑版 csmp_bible.lua 的 BOOKS / EXTRA_ALIASES 相同
struct Book {
    let name: String, short: String
    let pinyin: String, shortPinyin: String
    let english: [String]
    let extra: [String]

    static let all: [Book] = [
        Book(name: "创世记", short: "创", pinyin: "chuang shi ji", shortPinyin: "chuang", english: ["gen"], extra: []),
        Book(name: "出埃及记", short: "出", pinyin: "chu ai ji ji", shortPinyin: "chu", english: ["exo", "ex"], extra: []),
        Book(name: "利未记", short: "利", pinyin: "li wei ji", shortPinyin: "li", english: ["lev"], extra: []),
        Book(name: "民数记", short: "民", pinyin: "min shu ji", shortPinyin: "min", english: ["num"], extra: []),
        Book(name: "申命记", short: "申", pinyin: "shen ming ji", shortPinyin: "shen", english: ["deu", "dt"], extra: []),
        Book(name: "约书亚记", short: "书", pinyin: "yue shu ya ji", shortPinyin: "shu", english: ["jos", "josh"], extra: []),
        Book(name: "士师记", short: "士", pinyin: "shi shi ji", shortPinyin: "shi", english: ["jdg", "judg"], extra: []),
        Book(name: "路得记", short: "得", pinyin: "lu de ji", shortPinyin: "de", english: ["rut", "ruth"], extra: []),
        Book(name: "撒母耳记上", short: "撒上", pinyin: "sa mu er ji shang", shortPinyin: "sa shang", english: ["1sa", "1sam"], extra: ["samuer1", "samuershang"]),
        Book(name: "撒母耳记下", short: "撒下", pinyin: "sa mu er ji xia", shortPinyin: "sa xia", english: ["2sa", "2sam"], extra: ["samuerxia"]),
        Book(name: "列王纪上", short: "王上", pinyin: "lie wang ji shang", shortPinyin: "wang shang", english: ["1ki", "1kgs"], extra: []),
        Book(name: "列王纪下", short: "王下", pinyin: "lie wang ji xia", shortPinyin: "wang xia", english: ["2ki", "2kgs"], extra: []),
        Book(name: "历代志上", short: "代上", pinyin: "li dai zhi shang", shortPinyin: "dai shang", english: ["1ch", "1chr"], extra: []),
        Book(name: "历代志下", short: "代下", pinyin: "li dai zhi xia", shortPinyin: "dai xia", english: ["2ch", "2chr"], extra: []),
        Book(name: "以斯拉记", short: "拉", pinyin: "yi si la ji", shortPinyin: "la", english: ["ezr", "ezra"], extra: []),
        Book(name: "尼希米记", short: "尼", pinyin: "ni xi mi ji", shortPinyin: "ni", english: ["neh"], extra: []),
        Book(name: "以斯帖记", short: "斯", pinyin: "yi si tie ji", shortPinyin: "si", english: ["est", "esth"], extra: []),
        Book(name: "约伯记", short: "伯", pinyin: "yue bo ji", shortPinyin: "bo", english: ["job"], extra: []),
        Book(name: "诗篇", short: "诗", pinyin: "shi pian", shortPinyin: "shi", english: ["psa", "ps"], extra: []),
        Book(name: "箴言", short: "箴", pinyin: "zhen yan", shortPinyin: "zhen", english: ["pro", "prov"], extra: []),
        Book(name: "传道书", short: "传", pinyin: "chuan dao shu", shortPinyin: "chuan", english: ["ecc", "eccl"], extra: []),
        Book(name: "雅歌", short: "歌", pinyin: "ya ge", shortPinyin: "ge", english: ["sng", "song"], extra: []),
        Book(name: "以赛亚书", short: "赛", pinyin: "yi sai ya shu", shortPinyin: "sai", english: ["isa"], extra: ["yisaiya"]),
        Book(name: "耶利米书", short: "耶", pinyin: "ye li mi shu", shortPinyin: "ye", english: ["jer"], extra: ["yelimi"]),
        Book(name: "耶利米哀歌", short: "哀", pinyin: "ye li mi ai ge", shortPinyin: "ai", english: ["lam"], extra: []),
        Book(name: "以西结书", short: "结", pinyin: "yi xi jie shu", shortPinyin: "jie", english: ["ezk", "ezek"], extra: ["yixijie"]),
        Book(name: "但以理书", short: "但", pinyin: "dan yi li shu", shortPinyin: "dan", english: ["dan"], extra: ["danyili"]),
        Book(name: "何西阿书", short: "何", pinyin: "he xi a shu", shortPinyin: "he", english: ["hos"], extra: []),
        Book(name: "约珥书", short: "珥", pinyin: "yue er shu", shortPinyin: "er", english: ["jol", "joel"], extra: []),
        Book(name: "阿摩司书", short: "摩", pinyin: "a mo si shu", shortPinyin: "mo", english: ["amo", "amos"], extra: []),
        Book(name: "俄巴底亚书", short: "俄", pinyin: "e ba di ya shu", shortPinyin: "e", english: ["oba", "obad"], extra: []),
        Book(name: "约拿书", short: "拿", pinyin: "yue na shu", shortPinyin: "na", english: ["jon", "jonah"], extra: []),
        Book(name: "弥迦书", short: "弥", pinyin: "mi jia shu", shortPinyin: "mi", english: ["mic"], extra: []),
        Book(name: "那鸿书", short: "鸿", pinyin: "na hong shu", shortPinyin: "hong", english: ["nam", "nah"], extra: []),
        Book(name: "哈巴谷书", short: "哈", pinyin: "ha ba gu shu", shortPinyin: "ha", english: ["hab"], extra: []),
        Book(name: "西番雅书", short: "番", pinyin: "xi fan ya shu", shortPinyin: "fan", english: ["zep", "zeph"], extra: []),
        Book(name: "哈该书", short: "该", pinyin: "ha gai shu", shortPinyin: "gai", english: ["hag"], extra: []),
        Book(name: "撒迦利亚书", short: "亚", pinyin: "sa jia li ya shu", shortPinyin: "ya", english: ["zec", "zech"], extra: []),
        Book(name: "玛拉基书", short: "玛", pinyin: "ma la ji shu", shortPinyin: "ma", english: ["mal"], extra: []),
        Book(name: "马太福音", short: "太", pinyin: "ma tai fu yin", shortPinyin: "tai", english: ["mat", "matt"], extra: ["matai"]),
        Book(name: "马可福音", short: "可", pinyin: "ma ke fu yin", shortPinyin: "ke", english: ["mrk", "mark"], extra: ["make"]),
        Book(name: "路加福音", short: "路", pinyin: "lu jia fu yin", shortPinyin: "lu", english: ["luk", "luke"], extra: ["lujia"]),
        Book(name: "约翰福音", short: "约", pinyin: "yue han fu yin", shortPinyin: "yue", english: ["jhn", "john"], extra: ["yuehan"]),
        Book(name: "使徒行传", short: "徒", pinyin: "shi tu xing zhuan", shortPinyin: "tu", english: ["act", "acts"], extra: ["shitu"]),
        Book(name: "罗马书", short: "罗", pinyin: "luo ma shu", shortPinyin: "luo", english: ["rom"], extra: ["luoma"]),
        Book(name: "哥林多前书", short: "林前", pinyin: "ge lin duo qian shu", shortPinyin: "lin qian", english: ["1co", "1cor"], extra: ["gelinduoqian", "linqian"]),
        Book(name: "哥林多后书", short: "林后", pinyin: "ge lin duo hou shu", shortPinyin: "lin hou", english: ["2co", "2cor"], extra: ["gelinduohou", "linhou"]),
        Book(name: "加拉太书", short: "加", pinyin: "jia la tai shu", shortPinyin: "jia", english: ["gal"], extra: []),
        Book(name: "以弗所书", short: "弗", pinyin: "yi fu suo shu", shortPinyin: "fu", english: ["eph"], extra: ["yifusuo"]),
        Book(name: "腓立比书", short: "腓", pinyin: "fei li bi shu", shortPinyin: "fei", english: ["php", "phil"], extra: []),
        Book(name: "歌罗西书", short: "西", pinyin: "ge luo xi shu", shortPinyin: "xi", english: ["col"], extra: []),
        Book(name: "帖撒罗尼迦前书", short: "帖前", pinyin: "tie sa luo ni jia qian shu", shortPinyin: "tie qian", english: ["1th", "1thess"], extra: []),
        Book(name: "帖撒罗尼迦后书", short: "帖后", pinyin: "tie sa luo ni jia hou shu", shortPinyin: "tie hou", english: ["2th", "2thess"], extra: []),
        Book(name: "提摩太前书", short: "提前", pinyin: "ti mo tai qian shu", shortPinyin: "ti qian", english: ["1ti", "1tim"], extra: []),
        Book(name: "提摩太后书", short: "提后", pinyin: "ti mo tai hou shu", shortPinyin: "ti hou", english: ["2ti", "2tim"], extra: []),
        Book(name: "提多书", short: "多", pinyin: "ti duo shu", shortPinyin: "duo", english: ["tit", "titus"], extra: []),
        Book(name: "腓利门书", short: "门", pinyin: "fei li men shu", shortPinyin: "men", english: ["phm", "phlm"], extra: []),
        Book(name: "希伯来书", short: "来", pinyin: "xi bo lai shu", shortPinyin: "lai", english: ["heb"], extra: ["xibolai"]),
        Book(name: "雅各书", short: "雅", pinyin: "ya ge shu", shortPinyin: "ya", english: ["jas"], extra: []),
        Book(name: "彼得前书", short: "彼前", pinyin: "bi de qian shu", shortPinyin: "bi qian", english: ["1pe", "1pet"], extra: []),
        Book(name: "彼得后书", short: "彼后", pinyin: "bi de hou shu", shortPinyin: "bi hou", english: ["2pe", "2pet"], extra: []),
        Book(name: "约翰一书", short: "约壹", pinyin: "yue han yi shu", shortPinyin: "yue yi", english: ["1jn", "1john"], extra: []),
        Book(name: "约翰二书", short: "约贰", pinyin: "yue han er shu", shortPinyin: "yue er", english: ["2jn", "2john"], extra: []),
        Book(name: "约翰三书", short: "约叁", pinyin: "yue han san shu", shortPinyin: "yue san", english: ["3jn", "3john"], extra: []),
        Book(name: "犹大书", short: "犹", pinyin: "you da shu", shortPinyin: "you", english: ["jud", "jude"], extra: []),
        Book(name: "启示录", short: "启", pinyin: "qi shi lu", shortPinyin: "qi", english: ["rev"], extra: ["qishi"]),
    ]

    /// 写法 → 书卷序号（1 起）
    static let aliases: [String: [Int]] = {
        var t: [String: [Int]] = [:]
        func add(_ a: String, _ i: Int) {
            if !a.isEmpty, !(t[a]?.contains(i) ?? false) { t[a, default: []].append(i) }
        }
        func squash(_ s: String) -> String { s.replacingOccurrences(of: " ", with: "") }
        func initials(_ s: String) -> String { String(s.split(separator: " ").map { $0.first! }) }
        for (k, b) in all.enumerated() {
            let i = k + 1
            add(squash(b.pinyin), i)
            add(initials(b.pinyin), i)
            add(squash(b.shortPinyin), i)
            if b.shortPinyin.contains(" ") { add(initials(b.shortPinyin), i) }
            b.english.forEach { add($0, i) }
            b.extra.forEach { add($0, i) }
        }
        return t
    }()

    /// 汉字书名 → 书卷序号：用来认出用当前方案（如双拼）打的书名
    static let names: [String: [Int]] = {
        var t: [String: [Int]] = [:]
        func add(_ a: String, _ i: Int) {
            if !(t[a]?.contains(i) ?? false) { t[a, default: []].append(i) }
        }
        for (k, b) in all.enumerated() {
            add(b.name, k + 1)
            add(b.short, k + 1)
            var stem = b.name
            for suffix in ["福音", "书", "记"] where stem.hasSuffix(suffix) { stem.removeLast(suffix.count) }
            if stem != b.name, stem.count >= 2 { add(stem, k + 1) }
        }
        add("创世纪", 1)
        return t
    }()
}
