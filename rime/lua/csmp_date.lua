-- CSMP 日期时间（纯本地，无网络）
--   rq  日期      sj  时间      xq  星期      dt  ISO 日期时间      ts  时间戳
local week_cn = { "日", "一", "二", "三", "四", "五", "六" }

local function cn_num(s)
  local d = { ["0"]="〇",["1"]="一",["2"]="二",["3"]="三",["4"]="四",
              ["5"]="五",["6"]="六",["7"]="七",["8"]="八",["9"]="九" }
  return (s:gsub("%d", d))
end

local commands = {
  rq = function()
    local m, d = tonumber(os.date("%m")), tonumber(os.date("%d"))
    return {
      os.date("%Y-%m-%d"),
      os.date("%Y年") .. m .. "月" .. d .. "日",
      os.date("%Y/%m/%d"),
      cn_num(os.date("%Y")) .. "年" .. m .. "月" .. d .. "日",
    }
  end,
  sj = function()
    return { os.date("%H:%M"), os.date("%H:%M:%S"),
             tonumber(os.date("%H")) .. "点" .. tonumber(os.date("%M")) .. "分" }
  end,
  xq = function()
    local w = week_cn[tonumber(os.date("%w")) + 1]
    return { "星期" .. w, "周" .. w }
  end,
  dt = function()
    return { os.date("%Y-%m-%d %H:%M:%S"), os.date("%Y-%m-%dT%H:%M:%S") }
  end,
  ts = function()
    return { tostring(os.time()) }
  end,
}

local function translator(input, seg)
  local f = commands[input]
  if not f then return end
  for _, text in ipairs(f()) do
    local cand = Candidate("date", seg.start, seg._end, text, "")
    cand.quality = 100   -- 排在词库候选之前
    yield(cand)
  end
end

return translator
