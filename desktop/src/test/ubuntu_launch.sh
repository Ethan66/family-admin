#!/usr/bin/env bash
set -euo pipefail

# 在独立用户目录中启动，避免复用登录会话或访问用户资源。
profile=$(mktemp -d)
export HOME="$profile" XDG_CONFIG_HOME="$profile/config" XDG_DATA_HOME="$profile/data"
export XDG_CACHE_HOME="$profile/cache" GDK_BACKEND=x11 LIBGL_ALWAYS_SOFTWARE=1
/usr/bin/family-admin-desktop &
app=$!
trap 'kill "$app" 2>/dev/null || true' EXIT
window=$(timeout 30 xdotool search --sync --onlyvisible --limit 1 --name '^家庭管理$')

# 窗口出现后 WebKit 可能仍在加载。检查左侧绿色背景和右侧绿色登录按钮，排除白屏。
for attempt in {1..30}; do
  kill -0 "$app"
  import -window "$window" ubuntu-login.png
  read -r left right < <(convert ubuntu-login.png -resize '100x100!' -colorspace sRGB \
    -fx 'g > r + 0.12 && g > b + 0.05 ? 1 : 0' \
    -crop 40x100+0+0 +repage -format '%[fx:mean] ' info:
    convert ubuntu-login.png -resize '100x100!' -colorspace sRGB \
    -crop 40x100+60+0 +repage -fx 'g > r + 0.12 && g > b + 0.05 ? 1 : 0' \
    -format '%[fx:mean]\n' info:)
  if awk -v left="$left" -v right="$right" 'BEGIN {exit !(left > 0.5 && right > 0.01)}'; then
    echo "Ubuntu 登录页已渲染"
    exit 0
  fi
  sleep 1
done
echo '登录页渲染检查失败' >&2
exit 1
