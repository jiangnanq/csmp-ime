#!/usr/bin/env bash
# 生成 ios/tools/s2t.txt（简→繁转换表）。
# 借用鼠须管自带的 librime + OpenCC，把词库里全部字词和经文按电脑版的 s2t.json 转换一遍，
# 再压缩成「单字表 + 与逐字转换不同的词组表」。只有词库或经文变了才需要重跑。
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SQ="/Library/Input Methods/Squirrel.app/Contents"
W="$(mktemp -d)"; trap 'rm -rf "$W"' EXIT
mkdir -p "$W/user/opencc" "$W/shared"
cp "$SQ/SharedSupport"/{default,key_bindings,punctuation,symbols}.yaml "$W/shared/"
cp "$ROOT"/rime/opencc/* "$W/user/opencc/"
cc -I"$ROOT/tools/include" "$ROOT/tools/rtest.c" -o "$W/rtest" "$SQ/Frameworks/librime.1.dylib" -Wl,-rpath,"$SQ/Frameworks"
python3 -I "$ROOT/ios/tools/s2t_table.py" collect "$ROOT/rime" "$W/in.txt"
cat > "$W/user/rime.lua" <<LUA
function conv(input, seg)
  local o = Opencc("s2t.json")
  local f = io.open("$W/out.txt", "w")
  for l in io.lines("$W/in.txt") do f:write(o:convert(l), "\n") end
  f:close()
  yield(Candidate("x", seg.start, seg._end, "done", ""))
end
LUA
cat > "$W/user/conv.schema.yaml" <<'YAML'
schema: {schema_id: conv, name: conv, version: "1"}
engine:
  processors: [speller, express_editor]
  segmentors: [abc_segmentor]
  translators: [lua_translator@conv]
speller: {alphabet: abc}
YAML
echo 'patch: {schema_list: [{schema: conv}]}' > "$W/user/default.custom.yaml"
"$SQ/MacOS/rime_deployer" --build "$W/user" "$W/shared" "$W/user/build" >/dev/null 2>&1
"$W/rtest" "$W/user" "$W/shared" conv a >/dev/null 2>&1
python3 -I "$ROOT/ios/tools/s2t_table.py" table "$W/in.txt" "$W/out.txt" "$ROOT/ios/tools/s2t.txt"
