-- CSMP 经文输入（离线，和合本）
--
-- 以 ` 开头进入经文模式：
--   `yhfy3:16      约翰福音 3:16          （书卷可用拼音首字母 / 全拼 / 简称拼音 / 英文缩写）
--   `chuang3:1-3   创世记 3:1-3           （: 也可用 . 代替，免按 Shift）
--   `yue3:16-4:2   跨章
--   `shi23         诗篇第 23 章，逐节列出
--   `shenaishiren  关键字：列出含「神爱世人」的经文（双拼方案下输入双拼）
--
-- 设置见 csmp_common.yaml 的 bible 一节。

local M = {}

------------------------------------------------------------------------
-- 书卷表：{ 卷名, 简称, 卷名拼音, 简称拼音, 英文缩写... }
------------------------------------------------------------------------
local BOOKS = {
  { "创世记", "创", "chuang shi ji", "chuang", "gen" },
  { "出埃及记", "出", "chu ai ji ji", "chu", "exo", "ex" },
  { "利未记", "利", "li wei ji", "li", "lev" },
  { "民数记", "民", "min shu ji", "min", "num" },
  { "申命记", "申", "shen ming ji", "shen", "deu", "dt" },
  { "约书亚记", "书", "yue shu ya ji", "shu", "jos", "josh" },
  { "士师记", "士", "shi shi ji", "shi", "jdg", "judg" },
  { "路得记", "得", "lu de ji", "de", "rut", "ruth" },
  { "撒母耳记上", "撒上", "sa mu er ji shang", "sa shang", "1sa", "1sam" },
  { "撒母耳记下", "撒下", "sa mu er ji xia", "sa xia", "2sa", "2sam" },
  { "列王纪上", "王上", "lie wang ji shang", "wang shang", "1ki", "1kgs" },
  { "列王纪下", "王下", "lie wang ji xia", "wang xia", "2ki", "2kgs" },
  { "历代志上", "代上", "li dai zhi shang", "dai shang", "1ch", "1chr" },
  { "历代志下", "代下", "li dai zhi xia", "dai xia", "2ch", "2chr" },
  { "以斯拉记", "拉", "yi si la ji", "la", "ezr", "ezra" },
  { "尼希米记", "尼", "ni xi mi ji", "ni", "neh" },
  { "以斯帖记", "斯", "yi si tie ji", "si", "est", "esth" },
  { "约伯记", "伯", "yue bo ji", "bo", "job" },
  { "诗篇", "诗", "shi pian", "shi", "psa", "ps" },
  { "箴言", "箴", "zhen yan", "zhen", "pro", "prov" },
  { "传道书", "传", "chuan dao shu", "chuan", "ecc", "eccl" },
  { "雅歌", "歌", "ya ge", "ge", "sng", "song" },
  { "以赛亚书", "赛", "yi sai ya shu", "sai", "isa" },
  { "耶利米书", "耶", "ye li mi shu", "ye", "jer" },
  { "耶利米哀歌", "哀", "ye li mi ai ge", "ai", "lam" },
  { "以西结书", "结", "yi xi jie shu", "jie", "ezk", "ezek" },
  { "但以理书", "但", "dan yi li shu", "dan", "dan" },
  { "何西阿书", "何", "he xi a shu", "he", "hos" },
  { "约珥书", "珥", "yue er shu", "er", "jol", "joel" },
  { "阿摩司书", "摩", "a mo si shu", "mo", "amo", "amos" },
  { "俄巴底亚书", "俄", "e ba di ya shu", "e", "oba", "obad" },
  { "约拿书", "拿", "yue na shu", "na", "jon", "jonah" },
  { "弥迦书", "弥", "mi jia shu", "mi", "mic" },
  { "那鸿书", "鸿", "na hong shu", "hong", "nam", "nah" },
  { "哈巴谷书", "哈", "ha ba gu shu", "ha", "hab" },
  { "西番雅书", "番", "xi fan ya shu", "fan", "zep", "zeph" },
  { "哈该书", "该", "ha gai shu", "gai", "hag" },
  { "撒迦利亚书", "亚", "sa jia li ya shu", "ya", "zec", "zech" },
  { "玛拉基书", "玛", "ma la ji shu", "ma", "mal" },
  { "马太福音", "太", "ma tai fu yin", "tai", "mat", "matt" },
  { "马可福音", "可", "ma ke fu yin", "ke", "mrk", "mark" },
  { "路加福音", "路", "lu jia fu yin", "lu", "luk", "luke" },
  { "约翰福音", "约", "yue han fu yin", "yue", "jhn", "john" },
  { "使徒行传", "徒", "shi tu xing zhuan", "tu", "act", "acts" },
  { "罗马书", "罗", "luo ma shu", "luo", "rom" },
  { "哥林多前书", "林前", "ge lin duo qian shu", "lin qian", "1co", "1cor" },
  { "哥林多后书", "林后", "ge lin duo hou shu", "lin hou", "2co", "2cor" },
  { "加拉太书", "加", "jia la tai shu", "jia", "gal" },
  { "以弗所书", "弗", "yi fu suo shu", "fu", "eph" },
  { "腓立比书", "腓", "fei li bi shu", "fei", "php", "phil" },
  { "歌罗西书", "西", "ge luo xi shu", "xi", "col" },
  { "帖撒罗尼迦前书", "帖前", "tie sa luo ni jia qian shu", "tie qian", "1th", "1thess" },
  { "帖撒罗尼迦后书", "帖后", "tie sa luo ni jia hou shu", "tie hou", "2th", "2thess" },
  { "提摩太前书", "提前", "ti mo tai qian shu", "ti qian", "1ti", "1tim" },
  { "提摩太后书", "提后", "ti mo tai hou shu", "ti hou", "2ti", "2tim" },
  { "提多书", "多", "ti duo shu", "duo", "tit", "titus" },
  { "腓利门书", "门", "fei li men shu", "men", "phm", "phlm" },
  { "希伯来书", "来", "xi bo lai shu", "lai", "heb" },
  { "雅各书", "雅", "ya ge shu", "ya", "jas" },
  { "彼得前书", "彼前", "bi de qian shu", "bi qian", "1pe", "1pet" },
  { "彼得后书", "彼后", "bi de hou shu", "bi hou", "2pe", "2pet" },
  { "约翰一书", "约壹", "yue han yi shu", "yue yi", "1jn", "1john" },
  { "约翰二书", "约贰", "yue han er shu", "yue er", "2jn", "2john" },
  { "约翰三书", "约叁", "yue han san shu", "yue san", "3jn", "3john" },
  { "犹大书", "犹", "you da shu", "you", "jud", "jude" },
  { "启示录", "启", "qi shi lu", "qi", "rev" },
}

-- 额外的常用叫法（去掉“书/记/福音”等）
local EXTRA_ALIASES = {
  [9] = { "samuer1", "samuershang" }, [10] = { "samuerxia" },
  [23] = { "yisaiya" }, [24] = { "yelimi" }, [26] = { "yixijie" }, [27] = { "danyili" },
  [40] = { "matai" }, [41] = { "make" }, [42] = { "lujia" }, [43] = { "yuehan" },
  [44] = { "shitu" }, [45] = { "luoma" }, [46] = { "gelinduoqian", "linqian" },
  [47] = { "gelinduohou", "linhou" }, [49] = { "yifusuo" }, [58] = { "xibolai" },
  [66] = { "qishi" },
}

local function squash(py) return (py:gsub(" ", "")) end
local function initials(py)
  local s = {}
  for syl in py:gmatch("%S+") do s[#s + 1] = syl:sub(1, 1) end
  return table.concat(s)
end

-- alias -> { 卷序号, ... }
local ALIAS = {}
local function add_alias(a, idx)
  if not a or a == "" then return end
  local list = ALIAS[a]
  if not list then list = {}; ALIAS[a] = list end
  for _, v in ipairs(list) do if v == idx then return end end
  list[#list + 1] = idx
end

for i, b in ipairs(BOOKS) do
  add_alias(squash(b[3]), i)         -- 全拼     chuangshiji
  add_alias(initials(b[3]), i)       -- 首字母   csj
  add_alias(squash(b[4]), i)         -- 简称拼音 chuang / linqian
  if b[4]:find(" ") then add_alias(initials(b[4]), i) end   -- 林前 -> lq
  for k = 5, #b do add_alias(b[k], i) end                    -- 英文
  for _, a in ipairs(EXTRA_ALIASES[i] or {}) do add_alias(a, i) end
end

M.ALIAS = ALIAS

-- 汉字书名 -> { 卷序号 }：用于把“用当前方案打出的书名”（如双拼 yifusouu → 以弗所书）认出来
local NAMES = {}
local function add_name(n, idx)
  if not n or utf8.len(n) < 1 then return end
  local list = NAMES[n]
  if not list then list = {}; NAMES[n] = list end
  for _, v in ipairs(list) do if v == idx then return end end
  list[#list + 1] = idx
end
for i, b in ipairs(BOOKS) do
  add_name(b[1], i)                                   -- 以弗所书
  add_name(b[2], i)                                   -- 弗、林前
  local stem = b[1]:gsub("福音$", ""):gsub("书$", ""):gsub("记$", "")
  if stem ~= b[1] and utf8.len(stem) >= 2 then add_name(stem, i) end   -- 以弗所、约翰
end
add_name("创世纪", 1)                                 -- 常见写法

------------------------------------------------------------------------
-- 经文数据：懒加载，所有会话共用
------------------------------------------------------------------------
local WEIGHT = {}   -- WEIGHT[FLAT 下标] = 经文被引用次数
local SEL, WORDS    -- 关键字模式：当前选中的同音词 / 本次可选的词数
local DATA          -- DATA[book][chapter] = { {book, chapter, v1, v2, text}, ... }
local FLAT          -- 平铺列表，下标与搜索索引一致
-- 搜索索引：{ s = 大字符串, starts = 每条经文在 s 中的起始位置 }
local HAN           -- 汉字（去掉标点、空格和 [ ]）
local PY            -- 读音，如 " qi chu shen chuang zao tian di "
local INI           -- 读音首字母，如 "qcscztd"

local function find_data(name)
  local dirs = {}
  if rime_api then
    if rime_api.get_user_data_dir then dirs[#dirs + 1] = rime_api.get_user_data_dir() end
    if rime_api.get_shared_data_dir then dirs[#dirs + 1] = rime_api.get_shared_data_dir() end
  end
  for _, dir in ipairs(dirs) do
    local p = dir .. "/bible/" .. name
    local f = io.open(p, "r")
    if f then f:close(); return p end
  end
end

-- 搜索时忽略的符号：经文里的全部标点
local PUNCT = { "　", "[", "]", "，", "。", "、", "；", "：", "？", "！", "「", "」", "『", "』",
                "（", "）", "—", "…", "·", "《", "》", "〈", "〉", "‘", "’", "“", "”", "－", " ", "〔", "〕", ".", "-" }
local function search_text(text)
  for _, p in ipairs(PUNCT) do
    if text:find(p, 1, true) then text = text:gsub(p:gsub("%p", "%%%0"), "") end
  end
  return text
end

local function new_index() return { parts = {}, starts = {}, pos = 1 } end
local function index_add(ix, s)
  ix.starts[#ix.starts + 1] = ix.pos
  ix.parts[#ix.parts + 1] = s
  ix.pos = ix.pos + #s + 1
end
local function index_done(ix)
  ix.s = table.concat(ix.parts, "\n")
  ix.parts = nil
  return ix
end

local function load()
  if DATA then return true end
  DATA, FLAT = {}, {}
  local han, py, ini = new_index(), new_index(), new_index()
  local path = find_data("cuv_s.txt")
  if not path then
    if log then log.error("csmp_bible: 找不到 bible/cuv_s.txt") end
    HAN, PY, INI = index_done(han), index_done(py), index_done(ini)
    return false
  end
  local pypath = find_data("cuv_s_pinyin.txt")
  local pylines = pypath and io.lines(pypath) or function() return nil end
  for line in io.lines(path) do
    local b, c, v1, v2, text = line:match("^(%d+)\t(%d+)\t(%d+)\t(%d+)\t(.*)$")
    if b then
      b, c, v1, v2 = tonumber(b), tonumber(c), tonumber(v1), tonumber(v2)
      local book = DATA[b]; if not book then book = {}; DATA[b] = book end
      local chap = book[c]; if not chap then chap = {}; book[c] = chap end
      local e = { b, c, v1, v2, text }
      chap[#chap + 1] = e
      FLAT[#FLAT + 1] = e
      index_add(han, search_text(text))
      local syl = pylines() or ""
      index_add(py, " " .. syl .. " ")
      index_add(ini, (syl:gsub("(%a)%a*%s*", "%1")))
    end
  end
  HAN, PY, INI = index_done(han), index_done(py), index_done(ini)
  -- 引用权重（讲道引用次数），合并经节取范围内最高的
  WEIGHT = {}
  local wpath = find_data("verse_weights.txt")
  if wpath then
    local w = {}
    for line in io.lines(wpath) do
      local b, c, v, n = line:match("^(%d+)\t(%d+)\t(%d+)\t(%d+)")
      if b then w[b .. ":" .. c .. ":" .. v] = tonumber(n) end
    end
    for i, e in ipairs(FLAT) do
      local m = 0
      for v = e[3], e[4] do
        local n = w[e[1] .. ":" .. e[2] .. ":" .. v]
        if n and n > m then m = n end
      end
      if m > 0 then WEIGHT[i] = m end
    end
  end
  return true
end

-- 在索引中查找 pat，对每条命中的经文（FLAT 下标）调用 fn，fn 返回 false 时停止
local function index_find(ix, pat, fn)
  local init, starts, s = 1, ix.starts, ix.s
  while true do
    local p = s:find(pat, init, true)
    if not p then return end
    local lo, hi = 1, #starts          -- 二分：字节位置 -> 经文下标
    while lo < hi do
      local mid = (lo + hi + 1) // 2
      if starts[mid] <= p then lo = mid else hi = mid - 1 end
    end
    if fn(lo) == false then return end
    init = starts[lo + 1] or (#s + 1)
  end
end

------------------------------------------------------------------------
-- 格式化
------------------------------------------------------------------------
local SUP = { ["0"] = "⁰", ["1"] = "¹", ["2"] = "²", ["3"] = "³", ["4"] = "⁴",
              ["5"] = "⁵", ["6"] = "⁶", ["7"] = "⁷", ["8"] = "⁸", ["9"] = "⁹" }

local function clean(text, opt)
  if not opt.keep_shen_space then text = text:gsub("　", "") end
  if not opt.keep_brackets then text = text:gsub("[%[%]]", "") end
  return text
end

local function vlabel(e) -- 节号（合并经节显示为 29-30）
  if e[3] == e[4] then return tostring(e[3]) end
  return e[3] .. "-" .. e[4]
end

-- 把一组连续经文渲染成一个候选文本
local function render(fmt, entries, opt)
  local first, last = entries[1], entries[#entries]
  local book = BOOKS[first[1]]
  local loc
  if #entries == 1 then
    loc = first[2] .. ":" .. vlabel(first)
  elseif first[2] == last[2] then
    loc = first[2] .. ":" .. first[3] .. "-" .. last[4]
  else
    loc = first[2] .. ":" .. first[3] .. "-" .. last[2] .. ":" .. last[4]
  end
  local texts, ntexts = {}, {}
  for i, e in ipairs(entries) do
    local t = clean(e[5], opt)
    texts[i] = t
    local num = (e[3] == 1 and i > 1 and first[2] ~= e[2]) and (e[2] .. ":" .. vlabel(e)) or vlabel(e)
    ntexts[i] = num:gsub("%d", SUP) .. t
  end
  local vars = {
    text = table.concat(texts, opt.joiner),
    ntext = #entries > 1 and table.concat(ntexts, opt.joiner) or texts[1],
    ref = book[1] .. opt.ref_space .. loc,
    sref = book[2] .. loc,
    book = book[1],
    short = book[2],
    loc = loc,
  }
  return (fmt:gsub("{(%a+)}", function(k) return vars[k] or ("{" .. k .. "}") end))
end

------------------------------------------------------------------------
-- 输入解析
------------------------------------------------------------------------
-- 返回 alias, rest（alias 为开头的字母部分，可带一个数字前缀如 1jn）
-- （字母部分可含 ; ——微软双拼用它表示 ing）
local function split_alias(body)
  local a, rest = body:match("^(%d?[%a;]+)(.*)$")
  return a, rest
end

-- 书卷识别：先查固定写法（ALIAS），再用当前方案的词库把按键转成汉字后对照书名。
-- 结果按“方案:按键”缓存，按键处理器据此判断数字是不是章节。
local RESOLVED, RESOLVED_N = {}, 0

local function resolve_book(letters, env)
  if ALIAS[letters] then return ALIAS[letters] end
  local key = env.engine.schema.schema_id .. ":" .. letters
  local r = RESOLVED[key]
  if r ~= nil then return r or nil end
  r = false
  if env.kws and #env.kws > 0 then
    local s2 = Segment(0, #letters)
    s2.tags = Set({ "abc" })
    for _, tr in ipairs(env.kws) do
      local t = tr:query(letters, s2)
      local n = 0
      if t then
        for c in t:iter() do
          if c._end == #letters then
            if NAMES[c.text] then r = NAMES[c.text]; break end
            n = n + 1
            if n >= 3 then break end
          end
        end
      end
      if r then break end
    end
  end
  if RESOLVED_N > 5000 then RESOLVED, RESOLVED_N = {}, 0 end
  RESOLVED[key] = r
  RESOLVED_N = RESOLVED_N + 1
  return r or nil
end

-- 按键处理器用：只看固定写法和已缓存的结果（翻译器在上一次按键时已经算过）
-- 解析 "3:16-4:2" 一类的章节部分
local function parse_loc(rest)
  local c1, v1, c2, v2
  c1, rest = rest:match("^(%d+)(.*)$")
  if not c1 then return nil end
  c1 = tonumber(c1)
  local s
  s, rest = rest:match("^([:.]?)(.*)$")
  if s ~= "" then
    v1, rest = rest:match("^(%d*)(.*)$")
    v1 = tonumber(v1)
  end
  if rest:sub(1, 1) == "-" then
    rest = rest:sub(2)
    local a, sep, b = rest:match("^(%d*)([:.]?)(%d*)")
    if sep ~= "" and a ~= "" then
      c2, v2 = tonumber(a), tonumber(b)
    else
      v2 = tonumber(a)
    end
  end
  return c1, v1, c2, v2
end

-- 收集 [c1:v1, c2:v2] 范围内的条目
local function collect(book, c1, v1, c2, v2)
  local out = {}
  local bk = DATA[book]
  if not bk then return out end
  for c = c1, c2 do
    local chap = bk[c]
    if chap then
      for _, e in ipairs(chap) do
        local after_start = (c > c1) or (e[4] >= v1)
        local before_end = (c < c2) or (e[3] <= v2)
        if after_start and before_end then out[#out + 1] = e end
      end
    end
  end
  return out
end

------------------------------------------------------------------------
-- 读取设置
------------------------------------------------------------------------
local function read_options(env)
  local cfg = env.engine.schema.config
  local opt = {
    ref_prefix = cfg:get_string("bible/ref_prefix") or "``",
    key_prefix = cfg:get_string("bible/key_prefix") or cfg:get_string("bible/prefix") or "`",
    key_tips = cfg:get_string("bible/key_tips") or "",
    formats = {},
    keep_shen_space = cfg:get_bool("bible/keep_shen_space") or false,
    keep_brackets = cfg:get_bool("bible/keep_brackets") or false,
    joiner = cfg:get_string("bible/joiner") or "",
    ref_space = cfg:get_string("bible/ref_space") or " ",
    max_results = cfg:get_int("bible/max_results") or 50,
    tips = cfg:get_string("bible/tips") or "",
  }
  local list = cfg:get_list("bible/formats")
  if list then
    for i = 0, list.size - 1 do
      local v = list:get_value_at(i)
      if v and v.value and v.value ~= "" then opt.formats[#opt.formats + 1] = v.value end
    end
  end
  if #opt.formats == 0 then opt.formats = { "{text}（{ref}）", "{ref} {ntext}", "{text}", "{ref}" } end
  return opt
end

------------------------------------------------------------------------
-- 翻译器
------------------------------------------------------------------------
local T = {}

function T.init(env)
  env.opt = read_options(env)
  -- 关键字拼音 → 汉字：优先用圣经词频词典（bible_kw），再用通用词库（translator）补充
  env.kws = {}
  if Component and Component.Translator then
    for _, ns in ipairs({ "bible_kw", "translator" }) do
      local ok, tr = pcall(Component.Translator, env.engine, "", "script_translator@" .. ns)
      if ok and tr then env.kws[#env.kws + 1] = tr end
    end
  end
end

-- 经文候选先收进 BUF，最后统一输出，好在输入框里显示「第几页/共几页」
local BUF
local function yield_text(text, seg, comment, preedit)
  if BUF then
    BUF[#BUF + 1] = { text, comment, preedit }
    return
  end
  local c = Candidate("bible", seg.start, seg._end, text, comment or "")
  if preedit then c.preedit = preedit end
  yield(c)
end

local function flush(seg, env, input)
  local list = BUF
  BUF = nil
  if not list then return end
  local size = env.engine.schema.page_size
  if not size or size < 1 then size = 9 end
  local pages = (#list + size - 1) // size
  for i, x in ipairs(list) do
    local pre = x[3] or input
    if pages > 1 then
      pre = pre .. "  第" .. ((i - 1) // size + 1) .. "/" .. pages .. "页"
    end
    yield_text(x[1], seg, x[2], pre)
  end
end

local function translate_ref(books, rest, seg, env)
  local opt = env.opt
  local c1, v1, c2, v2 = parse_loc(rest)
  if not c1 then return false end
  local any = false
  -- 预编辑区照实显示已输入的章节（含 : 和 -，. 显示为 :），打到一半也看得见
  local typed = rest:gsub("%.", ":")
  for _, b in ipairs(books) do
    local bk = DATA[b]
    local name = BOOKS[b][1]
    local pre = name .. " " .. typed
    -- 只有一章的书卷（如犹大书）：`jud5 表示第 5 节
    if bk and not v1 and not bk[2] and c1 > 1 then c1, v1 = 1, c1 end
    if bk and bk[c1] then
      if not v1 then
        -- 只有章：逐节列出
        for _, e in ipairs(bk[c1]) do
          yield_text(render(opt.formats[1], { e }, opt), seg, nil, pre)
          any = true
        end
      else
        local ec, ev = c2 or c1, v2 or v1
        if ec < c1 or (ec == c1 and ev < v1) then ec, ev = c1, v1 end
        local entries = collect(b, c1, v1, ec, ev)
        if #entries > 0 then
          for _, fmt in ipairs(opt.formats) do
            yield_text(render(fmt, entries, opt), seg, nil, pre)
          end
          any = true
        end
      end
    end
  end
  return any
end

-- 关键字：先按汉字精确查找，再按读音查找（不怕同音字转换错误），输入首字母时按首字母查找
local function translate_keyword(body, seg, env)
  if #env.kws == 0 then return false end
  local s2 = Segment(0, #body)
  s2.tags = Set({ "abc" })
  local phrases, syllables, seen_p, seen_s = {}, {}, {}, {}
  local abbrev = false
  for _, tr in ipairs(env.kws) do
    local t = tr:query(body, s2)
    local n = 0
    if t then
      for c in t:iter() do
        if c._end == #body and utf8.len(c.text) >= 2 then   -- 单字太宽泛，不搜
          if not seen_p[c.text] then
            seen_p[c.text] = true
            phrases[#phrases + 1] = c.text
          end
          -- 读音：拼写提示（双拼时为全拼），否则用全拼的预编辑串
          local py = c.comment
          if not py or not py:match("^[a-z ]+$") then py = c.preedit end
          py = (py or ""):gsub("'", " "):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
          if py:match("^[a-z ]+$") then
            local tokens = {}
            for t2 in py:gmatch("%S+") do tokens[#tokens + 1] = t2 end
            local all_single = #tokens >= 3
            for _, t2 in ipairs(tokens) do if #t2 > 1 then all_single = false end end
            if all_single then abbrev = true
            elseif not seen_s[py] then
              seen_s[py] = true
              syllables[#syllables + 1] = py
            end
          end
          n = n + 1
          if n >= 2 then break end
        end
      end
    end
  end

  -- 把命中的经文按「实际的词」分组（同音词如 男人 / 南人 分开），按圣经里出现次数排序
  local groups, order = {}, {}
  local LIMIT = 5000
  -- 记下每次出现时前后的字：若绝大多数都一样（如「南人」几乎总在「迦南人」里），
  -- 说明它只是长词的一部分，排序时降权
  local function add(word, i, before, after)
    local g = groups[word]
    if not g then
      g = { word = word, list = {}, seen = {}, rank = #order, hits = 0, clean = 0, pre = {}, post = {} }
      groups[word] = g; order[#order + 1] = g
    end
    g.hits = g.hits + 1
    -- 没有跨过标点（如「名，直」）的才算正常出现
    if FLAT[i][5]:gsub("　", ""):find(word, 1, true) then g.clean = g.clean + 1 end
    if before then g.pre[before] = (g.pre[before] or 0) + 1 end
    if after then g.post[after] = (g.post[after] or 0) + 1 end
    if not g.seen[i] and #g.list < LIMIT then g.seen[i] = true; g.list[#g.list + 1] = i end
  end
  local function score(g)
    local m = 0
    for _, c in pairs(g.pre) do if c > m then m = c end end
    for _, c in pairs(g.post) do if c > m then m = c end end
    local base = g.clean
    if g.hits >= 3 and m * 2 >= g.hits then base = base - m end
    return base
  end
  local function han_of(i) -- 去掉标点的经文（与读音逐字对应）
    return HAN.s:sub(HAN.starts[i], (HAN.starts[i + 1] or (#HAN.s + 2)) - 2)
  end
  local function chars(text, k, n) -- 第 k 个字起（0 起算）的 n 个字
    local a = utf8.offset(text, k + 1)
    local b = utf8.offset(text, k + n + 1)
    if not a then return nil end
    return text:sub(a, (b or (#text + 1)) - 1)
  end
  for _, py in ipairs(syllables) do
    local n = select(2, py:gsub("%S+", ""))
    local pat = " " .. py .. " "
    local hits = 0
    -- 同一节里可能出现多次，逐个位置取词
    local init, st, s = 1, PY.starts, PY.s
    while hits < LIMIT do
      local p = s:find(pat, init, true)
      if not p then break end
      local lo, hi = 1, #st
      while lo < hi do
        local mid = (lo + hi + 1) // 2
        if st[mid] <= p then lo = mid else hi = mid - 1 end
      end
      local k = select(2, s:sub(st[lo], p):gsub(" ", "")) - 1
      local h = han_of(lo)
      local w = chars(h, k, n)
      if w then add(w, lo, k > 0 and chars(h, k - 1, 1), chars(h, k + n, 1)); hits = hits + 1 end
      init = p + 1
    end
  end
  for _, p in ipairs(phrases) do
    if not groups[p] then
      index_find(HAN, p, function(i) add(p, i); return true end)
    end
  end
  if abbrev and #body >= 3 then
    local init, st, s, n = 1, INI.starts, INI.s, #body
    while true do
      local p = s:find(body, init, true)
      if not p then break end
      local lo, hi = 1, #st
      while lo < hi do
        local mid = (lo + hi + 1) // 2
        if st[mid] <= p then lo = mid else hi = mid - 1 end
      end
      local h, k = han_of(lo), p - st[lo]
      local w = chars(h, k, n)
      if w then add(w, lo, k > 0 and chars(h, k - 1, 1), chars(h, k + n, 1)) end
      init = p + 1
    end
  end
  if #order == 0 then WORDS = nil; return false end
  for _, g in ipairs(order) do g.score = score(g) end
  table.sort(order, function(x, y)
    if x.score ~= y.score then return x.score > y.score end
    return x.rank < y.rank
  end)

  -- 当前选中的词（←→ 切换），输入变了就回到第一个
  if not SEL or SEL.body ~= body then SEL = { body = body, i = 1 } end
  local n = #order
  SEL.i = ((SEL.i - 1) % n) + 1
  WORDS = { body = body, n = n }

  local opt, count, seen = env.opt, 0, {}
  local function emit_group(g, tag)
    -- 同一个词的经文：引用多的排前面，其余按圣经顺序
    if not g.sorted then
      g.sorted = true
      table.sort(g.list, function(x, y)
        local wx, wy = WEIGHT[x] or 0, WEIGHT[y] or 0
        if wx ~= wy then return wx > wy end
        return x < y
      end)
    end
    for _, i in ipairs(g.list) do
      if count >= opt.max_results then return end
      if not seen[i] then
        seen[i] = true
        count = count + 1
        yield_text(render(opt.formats[1], { FLAT[i] }, opt), seg, nil, tag)
      end
    end
  end
  local cur = order[SEL.i]
  local tag = "〔" .. cur.word .. "〕"
  if n > 1 then tag = tag .. " " .. SEL.i .. "/" .. n .. " ←→换词" end
  emit_group(cur, tag)
  -- 其余同音词的经文接在后面，往后翻也能找到
  for j = 1, n do
    if j ~= SEL.i then emit_group(order[j], "〔" .. order[j].word .. "〕") end
  end
  return count > 0
end

-- 书卷候选：先列确认的书卷，再列写法以 letters 开头的书卷（都按圣经顺序），最多 9 个
local function book_choices(letters, env)
  local list, seen = {}, {}
  local exact = resolve_book(letters, env) or {}
  local ex = {}
  for _, b in ipairs(exact) do ex[b] = true end
  for b = 1, #BOOKS do
    if ex[b] then list[#list + 1] = b; seen[b] = true end
  end
  local pre = {}
  for a, l in pairs(ALIAS) do
    if a:sub(1, #letters) == letters then
      for _, b in ipairs(l) do pre[b] = true end
    end
  end
  for b = 1, #BOOKS do
    if pre[b] and not seen[b] then list[#list + 1] = b; seen[b] = true end
  end
  while #list > 9 do table.remove(list) end
  return list, #exact > 0
end

-- 只打了书卷：列出书卷提示，预编辑区显示书名
local function translate_books(body, seg, env)
  for _, b in ipairs(book_choices(body, env)) do
    yield_text(BOOKS[b][1], seg, "  接着打章节", BOOKS[b][1])
  end
end

-- 经文模式：返回 "ref"（~ 引用）或 "key"（` 关键字）及去掉引导符后的内容
local function mode_of(input, opt)
  local rp, kp = opt.ref_prefix, opt.key_prefix
  if rp ~= "" and input:sub(1, #rp) == rp then return "ref", (input:sub(#rp + 1):gsub("'", "")) end
  if kp ~= "" and input:sub(1, #kp) == kp then return "key", (input:sub(#kp + 1):gsub("'", "")) end
end

local translate

function T.func(input, seg, env)
  if not (seg:has_tag("bible_ref") or seg:has_tag("bible_key")) then return end
  local mode, body = mode_of(input, env.opt)
  if not mode then return end
  -- 翻译器拿到的 seg 是只读的，提示语要设在组合区的最后一段上
  pcall(function()
    local comp = env.engine.context.composition
    local tip = (mode == "key") and env.opt.key_tips or env.opt.tips
    if tip ~= "" and not comp:empty() then comp:back().prompt = tip end
  end)
  if body == "" then return end
  load()
  BUF = {}
  local ok, err = pcall(translate, mode, body, seg, env)
  if not ok and log then log.error("csmp_bible: " .. tostring(err)) end
  flush(seg, env, input)
end

translate = function(mode, body, seg, env)
  if mode == "key" then
    translate_keyword(body, seg, env)
    return
  end
  -- 引用：书卷 + 章节；只打了书卷时列出书卷提示
  local letters, rest = split_alias(body)
  if not letters then return end
  if rest == "" then
    translate_books(body, seg, env)
    return
  end
  if not rest:match("^%d") then return end
  -- 书卷写法不完整（如 yfs）时，用提示里排第一的书卷（如 以弗所书）
  local books, exact = book_choices(letters, env)
  if not exact then books = { books[1] } end
  if books[1] then translate_ref(books, rest, seg, env) end
end

------------------------------------------------------------------------
-- 按键处理：经文模式下的
--   Enter：上屏当前高亮的候选（而不是 Rime 默认的“原样上屏字母”）
--   数字键：~ 引用模式是章节，交给 recognizer 输入；` 关键字模式是选候选
--   ←→：关键字模式下切换同音词
------------------------------------------------------------------------
local P = {}
local kAccepted, kNoop = 1, 2

function P.init(env)
  env.opt = read_options(env)
end

function P.func(key, env)
  if key:release() or key:ctrl() or key:alt() or key:super() then return kNoop end
  local code = key.keycode
  local is_enter = (code == 0xff0d or code == 0xff8d)      -- Return / KP_Enter
  local is_arrow = (code == 0xff51 or code == 0xff53)      -- Left / Right
  if not is_enter and not is_arrow and (code < 0x30 or code > 0x39) then return kNoop end
  local ctx = env.engine.context
  if not ctx:is_composing() then return kNoop end
  local mode, body = mode_of(ctx.input, env.opt)
  if not mode then return kNoop end
  if is_enter then
    if ctx:has_menu() then
      ctx:confirm_current_selection()
      return kAccepted
    end
    return kNoop
  end
  if mode == "ref" then                       -- 引用模式：数字是章节，方向键照常
    -- 书卷提示里用 ↑↓ 选了别的书卷，再打数字：改用那卷书
    if not is_arrow and body:match("^%a[%a;]*$") and ctx:has_menu() then
      local seg = ctx.composition:back()
      local cand = seg.selected_index > 0 and seg:get_selected_candidate()
      local list = cand and NAMES[cand.text]
      if list and #list == 1 then
        ctx.input = env.opt.ref_prefix .. BOOKS[list[1]][5]
      end
    end
    return kNoop
  end
  if is_arrow then
    if not (WORDS and WORDS.body == body and WORDS.n > 1 and SEL and SEL.body == body) then return kNoop end
    SEL.i = SEL.i + ((code == 0xff53) and 1 or -1)
    ctx:refresh_non_confirmed_composition()
    return kAccepted
  end
  if body == "" or not ctx:has_menu() then return kAccepted end
  local seg = ctx.composition:back()
  local page_size = env.engine.schema.page_size
  local idx = (code == 0x30) and 9 or (code - 0x31)
  if idx >= page_size then return kAccepted end
  local start = seg.selected_index - seg.selected_index % page_size
  ctx:select(start + idx)
  return kAccepted
end

M.translator = T
M.processor = P
return M
