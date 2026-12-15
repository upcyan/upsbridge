#!/bin/bash
# 打包 fnOS 应用 upsbridge -> dist/upsbridge_<version>.fpk
#
# 推荐走 fnpack 签名打包（开发者证书，META-INF/ 签名元数据）：
#   fnpack cert import -key developer.key -crt developer.crt   # 首次导入
#   fnpack build -d ./app                                       # 产出 ./upsbridge.fpk
#
# 布局约定（fnpack 规则，实测确认）：
#   app/app/           进 app.tgz 的应用文件（upsbridge/ + ui/，解压到 target/ 下）
#   app/bin/           fnpack 硬性要求存在（可空）
#   app/ui/            桌面入口（desktop_uidir），fnpack 会同步进 app/app/ui
#   target/            旧手工打包布局，fnpack 不打包它，仅作本地运行的镜像
#
# 两个坑：
#   1) 直接把 target/ 塞进 fpk -> 「解压app.tgz失败」，应用中心只认 app.tgz；
#   2) desktop_uidir 解析的是 target/ui，所以 ui 必须进 app.tgz。
set -eu
cd "$(dirname "$0")"
ROOT="$(cd .. && pwd)"
SRC="$ROOT/app"
DIST="$ROOT/dist"

NAME="$(awk -F= '/^appname/{gsub(/[ \t]/,"",$2);print $2}' "$SRC/manifest")"
VER="$(awk -F= '/^version/{gsub(/[ \t]/,"",$2);print $2}' "$SRC/manifest")"
OUT="$DIST/${NAME}_${VER}.fpk"
mkdir -p "$DIST"

rm -rf "$SRC/target/upsbridge/__pycache__"
chmod +x "$SRC"/cmd/* 2>/dev/null || true
chmod +x "$SRC/app/upsbridge/upsbridge.py"

# app/app/ 与 app/target/upsbridge/ 保持一致（target 供本地/旧流程直接运行）
rm -rf "$SRC/app/upsbridge" "$SRC/app/ui"
mkdir -p "$SRC/app/upsbridge"
cp "$SRC/target/upsbridge/upsbridge.py" "$SRC/target/upsbridge/privileged.py" \
   "$SRC/target/upsbridge/config.default.json" "$SRC/app/upsbridge/"
cp -r "$SRC/ui" "$SRC/app/ui"
rm -rf "$SRC/target/ui" && cp -r "$SRC/ui" "$SRC/target/ui"

# 签名打包
( cd "$ROOT" && /usr/trim/bin/fnpack build -d ./app )
mv "$ROOT/${NAME}.fpk" "$OUT"

echo "built: $OUT"
echo "--- fpk ---"; tar -tzf "$OUT" | sort
ls -lh "$OUT"
