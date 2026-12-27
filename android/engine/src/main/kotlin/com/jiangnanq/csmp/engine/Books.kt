package com.jiangnanq.csmp.engine

/** 书卷表，与电脑版 csmp_bible.lua 的 BOOKS / EXTRA_ALIASES 相同 */
class Book(val name: String, val short: String, val pinyin: String, val shortPinyin: String,
           val english: List<String>, val extra: List<String>) {
    companion object {
        val all: List<Book> = listOf(
            Book(name = "创世记", short = "创", pinyin = "chuang shi ji", shortPinyin = "chuang", english = listOf("gen"), extra = emptyList()),
            Book(name = "出埃及记", short = "出", pinyin = "chu ai ji ji", shortPinyin = "chu", english = listOf("exo", "ex"), extra = emptyList()),
            Book(name = "利未记", short = "利", pinyin = "li wei ji", shortPinyin = "li", english = listOf("lev"), extra = emptyList()),
            Book(name = "民数记", short = "民", pinyin = "min shu ji", shortPinyin = "min", english = listOf("num"), extra = emptyList()),
            Book(name = "申命记", short = "申", pinyin = "shen ming ji", shortPinyin = "shen", english = listOf("deu", "dt"), extra = emptyList()),
            Book(name = "约书亚记", short = "书", pinyin = "yue shu ya ji", shortPinyin = "shu", english = listOf("jos", "josh"), extra = emptyList()),
            Book(name = "士师记", short = "士", pinyin = "shi shi ji", shortPinyin = "shi", english = listOf("jdg", "judg"), extra = emptyList()),
            Book(name = "路得记", short = "得", pinyin = "lu de ji", shortPinyin = "de", english = listOf("rut", "ruth"), extra = emptyList()),
            Book(name = "撒母耳记上", short = "撒上", pinyin = "sa mu er ji shang", shortPinyin = "sa shang", english = listOf("1sa", "1sam"), extra = listOf("samuer1", "samuershang")),
            Book(name = "撒母耳记下", short = "撒下", pinyin = "sa mu er ji xia", shortPinyin = "sa xia", english = listOf("2sa", "2sam"), extra = listOf("samuerxia")),
            Book(name = "列王纪上", short = "王上", pinyin = "lie wang ji shang", shortPinyin = "wang shang", english = listOf("1ki", "1kgs"), extra = emptyList()),
            Book(name = "列王纪下", short = "王下", pinyin = "lie wang ji xia", shortPinyin = "wang xia", english = listOf("2ki", "2kgs"), extra = emptyList()),
            Book(name = "历代志上", short = "代上", pinyin = "li dai zhi shang", shortPinyin = "dai shang", english = listOf("1ch", "1chr"), extra = emptyList()),
            Book(name = "历代志下", short = "代下", pinyin = "li dai zhi xia", shortPinyin = "dai xia", english = listOf("2ch", "2chr"), extra = emptyList()),
            Book(name = "以斯拉记", short = "拉", pinyin = "yi si la ji", shortPinyin = "la", english = listOf("ezr", "ezra"), extra = emptyList()),
            Book(name = "尼希米记", short = "尼", pinyin = "ni xi mi ji", shortPinyin = "ni", english = listOf("neh"), extra = emptyList()),
            Book(name = "以斯帖记", short = "斯", pinyin = "yi si tie ji", shortPinyin = "si", english = listOf("est", "esth"), extra = emptyList()),
            Book(name = "约伯记", short = "伯", pinyin = "yue bo ji", shortPinyin = "bo", english = listOf("job"), extra = emptyList()),
            Book(name = "诗篇", short = "诗", pinyin = "shi pian", shortPinyin = "shi", english = listOf("psa", "ps"), extra = emptyList()),
            Book(name = "箴言", short = "箴", pinyin = "zhen yan", shortPinyin = "zhen", english = listOf("pro", "prov"), extra = emptyList()),
            Book(name = "传道书", short = "传", pinyin = "chuan dao shu", shortPinyin = "chuan", english = listOf("ecc", "eccl"), extra = emptyList()),
            Book(name = "雅歌", short = "歌", pinyin = "ya ge", shortPinyin = "ge", english = listOf("sng", "song"), extra = emptyList()),
            Book(name = "以赛亚书", short = "赛", pinyin = "yi sai ya shu", shortPinyin = "sai", english = listOf("isa"), extra = listOf("yisaiya")),
            Book(name = "耶利米书", short = "耶", pinyin = "ye li mi shu", shortPinyin = "ye", english = listOf("jer"), extra = listOf("yelimi")),
            Book(name = "耶利米哀歌", short = "哀", pinyin = "ye li mi ai ge", shortPinyin = "ai", english = listOf("lam"), extra = emptyList()),
            Book(name = "以西结书", short = "结", pinyin = "yi xi jie shu", shortPinyin = "jie", english = listOf("ezk", "ezek"), extra = listOf("yixijie")),
            Book(name = "但以理书", short = "但", pinyin = "dan yi li shu", shortPinyin = "dan", english = listOf("dan"), extra = listOf("danyili")),
            Book(name = "何西阿书", short = "何", pinyin = "he xi a shu", shortPinyin = "he", english = listOf("hos"), extra = emptyList()),
            Book(name = "约珥书", short = "珥", pinyin = "yue er shu", shortPinyin = "er", english = listOf("jol", "joel"), extra = emptyList()),
            Book(name = "阿摩司书", short = "摩", pinyin = "a mo si shu", shortPinyin = "mo", english = listOf("amo", "amos"), extra = emptyList()),
            Book(name = "俄巴底亚书", short = "俄", pinyin = "e ba di ya shu", shortPinyin = "e", english = listOf("oba", "obad"), extra = emptyList()),
            Book(name = "约拿书", short = "拿", pinyin = "yue na shu", shortPinyin = "na", english = listOf("jon", "jonah"), extra = emptyList()),
            Book(name = "弥迦书", short = "弥", pinyin = "mi jia shu", shortPinyin = "mi", english = listOf("mic"), extra = emptyList()),
            Book(name = "那鸿书", short = "鸿", pinyin = "na hong shu", shortPinyin = "hong", english = listOf("nam", "nah"), extra = emptyList()),
            Book(name = "哈巴谷书", short = "哈", pinyin = "ha ba gu shu", shortPinyin = "ha", english = listOf("hab"), extra = emptyList()),
            Book(name = "西番雅书", short = "番", pinyin = "xi fan ya shu", shortPinyin = "fan", english = listOf("zep", "zeph"), extra = emptyList()),
            Book(name = "哈该书", short = "该", pinyin = "ha gai shu", shortPinyin = "gai", english = listOf("hag"), extra = emptyList()),
            Book(name = "撒迦利亚书", short = "亚", pinyin = "sa jia li ya shu", shortPinyin = "ya", english = listOf("zec", "zech"), extra = emptyList()),
            Book(name = "玛拉基书", short = "玛", pinyin = "ma la ji shu", shortPinyin = "ma", english = listOf("mal"), extra = emptyList()),
            Book(name = "马太福音", short = "太", pinyin = "ma tai fu yin", shortPinyin = "tai", english = listOf("mat", "matt"), extra = listOf("matai")),
            Book(name = "马可福音", short = "可", pinyin = "ma ke fu yin", shortPinyin = "ke", english = listOf("mrk", "mark"), extra = listOf("make")),
            Book(name = "路加福音", short = "路", pinyin = "lu jia fu yin", shortPinyin = "lu", english = listOf("luk", "luke"), extra = listOf("lujia")),
            Book(name = "约翰福音", short = "约", pinyin = "yue han fu yin", shortPinyin = "yue", english = listOf("jhn", "john"), extra = listOf("yuehan")),
            Book(name = "使徒行传", short = "徒", pinyin = "shi tu xing zhuan", shortPinyin = "tu", english = listOf("act", "acts"), extra = listOf("shitu")),
            Book(name = "罗马书", short = "罗", pinyin = "luo ma shu", shortPinyin = "luo", english = listOf("rom"), extra = listOf("luoma")),
            Book(name = "哥林多前书", short = "林前", pinyin = "ge lin duo qian shu", shortPinyin = "lin qian", english = listOf("1co", "1cor"), extra = listOf("gelinduoqian", "linqian")),
            Book(name = "哥林多后书", short = "林后", pinyin = "ge lin duo hou shu", shortPinyin = "lin hou", english = listOf("2co", "2cor"), extra = listOf("gelinduohou", "linhou")),
            Book(name = "加拉太书", short = "加", pinyin = "jia la tai shu", shortPinyin = "jia", english = listOf("gal"), extra = emptyList()),
            Book(name = "以弗所书", short = "弗", pinyin = "yi fu suo shu", shortPinyin = "fu", english = listOf("eph"), extra = listOf("yifusuo")),
            Book(name = "腓立比书", short = "腓", pinyin = "fei li bi shu", shortPinyin = "fei", english = listOf("php", "phil"), extra = emptyList()),
            Book(name = "歌罗西书", short = "西", pinyin = "ge luo xi shu", shortPinyin = "xi", english = listOf("col"), extra = emptyList()),
            Book(name = "帖撒罗尼迦前书", short = "帖前", pinyin = "tie sa luo ni jia qian shu", shortPinyin = "tie qian", english = listOf("1th", "1thess"), extra = emptyList()),
            Book(name = "帖撒罗尼迦后书", short = "帖后", pinyin = "tie sa luo ni jia hou shu", shortPinyin = "tie hou", english = listOf("2th", "2thess"), extra = emptyList()),
            Book(name = "提摩太前书", short = "提前", pinyin = "ti mo tai qian shu", shortPinyin = "ti qian", english = listOf("1ti", "1tim"), extra = emptyList()),
            Book(name = "提摩太后书", short = "提后", pinyin = "ti mo tai hou shu", shortPinyin = "ti hou", english = listOf("2ti", "2tim"), extra = emptyList()),
            Book(name = "提多书", short = "多", pinyin = "ti duo shu", shortPinyin = "duo", english = listOf("tit", "titus"), extra = emptyList()),
            Book(name = "腓利门书", short = "门", pinyin = "fei li men shu", shortPinyin = "men", english = listOf("phm", "phlm"), extra = emptyList()),
            Book(name = "希伯来书", short = "来", pinyin = "xi bo lai shu", shortPinyin = "lai", english = listOf("heb"), extra = listOf("xibolai")),
            Book(name = "雅各书", short = "雅", pinyin = "ya ge shu", shortPinyin = "ya", english = listOf("jas"), extra = emptyList()),
            Book(name = "彼得前书", short = "彼前", pinyin = "bi de qian shu", shortPinyin = "bi qian", english = listOf("1pe", "1pet"), extra = emptyList()),
            Book(name = "彼得后书", short = "彼后", pinyin = "bi de hou shu", shortPinyin = "bi hou", english = listOf("2pe", "2pet"), extra = emptyList()),
            Book(name = "约翰一书", short = "约壹", pinyin = "yue han yi shu", shortPinyin = "yue yi", english = listOf("1jn", "1john"), extra = emptyList()),
            Book(name = "约翰二书", short = "约贰", pinyin = "yue han er shu", shortPinyin = "yue er", english = listOf("2jn", "2john"), extra = emptyList()),
            Book(name = "约翰三书", short = "约叁", pinyin = "yue han san shu", shortPinyin = "yue san", english = listOf("3jn", "3john"), extra = emptyList()),
            Book(name = "犹大书", short = "犹", pinyin = "you da shu", shortPinyin = "you", english = listOf("jud", "jude"), extra = emptyList()),
            Book(name = "启示录", short = "启", pinyin = "qi shi lu", shortPinyin = "qi", english = listOf("rev"), extra = listOf("qishi")),
        )

        private fun MutableMap<String, MutableList<Int>>.put1(a: String, i: Int) {
            val l = getOrPut(a) { ArrayList() }
            if (i !in l) l.add(i)
        }

        /** 写法 → 书卷序号（1 起） */
        val aliases: Map<String, List<Int>> = HashMap<String, MutableList<Int>>().apply {
            fun squash(s: String) = s.replace(" ", "")
            fun initials(s: String) = s.split(' ').joinToString("") { it.take(1) }
            all.forEachIndexed { k, b ->
                val i = k + 1
                put1(squash(b.pinyin), i)
                put1(initials(b.pinyin), i)
                put1(squash(b.shortPinyin), i)
                if (' ' in b.shortPinyin) put1(initials(b.shortPinyin), i)
                b.english.forEach { put1(it, i) }
                b.extra.forEach { put1(it, i) }
            }
        }

        /** 汉字书名 → 书卷序号：用来认出用当前方案（如双拼）打的书名 */
        val names: Map<String, List<Int>> = HashMap<String, MutableList<Int>>().apply {
            all.forEachIndexed { k, b ->
                put1(b.name, k + 1)
                put1(b.short, k + 1)
                var stem = b.name
                for (suffix in listOf("福音", "书", "记")) stem = stem.removeSuffix(suffix)
                if (stem != b.name && stem.length >= 2) put1(stem, k + 1)
            }
            put1("创世纪", 1)
        }
    }
}
