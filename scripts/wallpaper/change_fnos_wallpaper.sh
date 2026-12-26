#!/bin/bash
# 设置你的语言
# 设置用于Bing API的语言，如中文("zh-CN")或英语("en-US")。
lang="zh-CN"

# 如需收集保存壁纸,请去掉下面注释,设置保存文件夹路径
# 在FileStation里面右键文件夹属性可以看到路径
# 定义保存路径，如果用户希望收集并保存下载的壁纸。
savepath="/vol1/1000/Image/BingWallpaper"

# ==== 登录页背景（可选）====
# fnOS 登录页背景固定引用 /usr/trim/www/static/bg/wallpaper-1.webp，
# 但该文件受系统保护：直接覆盖会在 1 秒内被自动还原。
# 可行做法是用只读 bind mount 把一个自备的 webp 盖上去（重启后失效，本脚本每天重跑即可恢复）。
# 只读挂载用于防止 fnOS 刷新 /usr/trim/www 静态资源时，写入穿透覆盖 login-bg.webp 源文件。
# 设为 "yes" 启用；设为 "no" 跳过。
login_bg="yes"
# 登录页背景只是当天壁纸的 webp 副本，放运行时目录即可，不做存档（不进 BingWallpaper 存档目录）
login_bg_dir="/var/lib/fnos-wallpaper"
login_bg_src="$login_bg_dir/login-bg.webp"
login_bg_target="/usr/trim/www/static/bg/wallpaper-1.webp"

# ==== fnOS 壁纸路径（动态解析）====
# 说明：fnOS 的「静态自定义壁纸」在 trim_sac.wallpaper 表里，url 形如
#   /sac/desktop/v1/bgImg/<uuid>.jpg  →  实际文件 /usr/trim/var/trim_sac/wallpaper/<uid>/<uuid>.jpg
# 这里自动查出 user_id=1000 当前选中的静态壁纸（single_photo_wp_id），取其 uuid，
# 覆盖同名文件即可让桌面壁纸变成新图（DB 不用改）。
WP_UID="${WP_UID:-1000}"
WP_DIR="/usr/trim/var/trim_sac/wallpaper/$WP_UID"

_uuid=$(psql -U postgres -d trim_sac -Atc \
  "select regexp_replace(w.url, '^.*/bgImg/(thumb-)?([0-9a-f-]+)\\.jpg.*$', '\\2') \
     from user_preference p join wallpaper w on w.id = p.single_photo_wp_id \
    where p.user_id = $WP_UID limit 1" 2>/dev/null | tr -d '[:space:]')

if [ -z "$_uuid" ]; then
  echo "[!] 未找到 user_id=$WP_UID 的静态壁纸（请先在 WebUI 选一张自定义静态壁纸）"
  exit 1
fi

wallpaper_path="$WP_DIR/$_uuid.jpg"
thumb_wallpaper_path="$WP_DIR/thumb-$_uuid.jpg"
echo "[x] 当前壁纸 uuid=$_uuid"

if [ ! -f "$wallpaper_path" ]; then
  echo "[!] 壁纸文件不存在: $wallpaper_path"
  exit 1
fi

# 提示正在收集信息
echo "[x] 正在收集信息..."

# 定义Bing API的请求链接，获取最新一张图片的信息。
pic="https://www.bing.com/HPImageArchive.aspx?format=js&idx=0&n=1"

# 使用wget获取API的JSON响应，设置语言参数。
pic=$(wget -t 5 --no-check-certificate -qO- $pic --header="cookie:_EDGE_S=mkt=$lang")

# 检查返回结果中是否包含startdate关键字，确保请求成功。
echo $pic | grep -q startdate || exit

# 解析返回结果，提取图片的下载链接。
thumb_link=$(echo https://www.bing.com$(echo $pic | sed 's/.\+"url"[:" ]\+//g' | sed 's/".\+//g'))
link=$(echo $thumb_link | sed 's/1920x1080/UHD/g')

# 提取图片的发布日期，如果没有获取到则使用当前日期
date=$(echo $pic | grep -Eo '"startdate":"[0-9]+' | grep -Eo '[0-9]+' | head -1)
date=${date:-$(date +%Y%m%d)}

# 提取图片的标题
title=$(echo $pic | sed 's/.\+"title":"//g' | sed 's/".\+//g')

# 提取图片的版权信息
copyright=$(echo $pic | sed 's/.\+"copyright[:" ]\+//g' | sed 's/".\+//g')

# 提取关键词，用于生成文件名
keyword=$(echo $copyright | sed 's/, /-/g' | cut -d" " -f1 | grep -Eo '[^()\\/:*?"<>]+' | head -1)

# 构建JPG文件的文件名
filename="bing_"$date"_"$keyword".jpg"

# 输出获取到的关键信息
echo "PIC: $pic"
echo "链接: $link"
echo "缩略图链接: $thumb_link"
echo "发布日期: $date"
echo "标题: $title"
echo "版权信息: $copyright"
echo "关键词: $keyword"
echo "文件名: $filename"

# 提示正在下载壁纸
echo "[x] 正在下载壁纸..."

# 定义临时文件路径并下载图片
tmpfile=/tmp/$filename
thumb_tmpfile=/tmp/thumb-$filename
wget -t 5 --no-check-certificate $link -qO $tmpfile
wget -t 5 --no-check-certificate $thumb_link -qO $thumb_tmpfile

# 检查下载是否成功
if [[ ! -f $tmpfile || ! -f $thumb_tmpfile ]]; then
    echo "[x] 下载失败！"
    exit 1
fi

# 保存高清壁纸到指定的路径
if [ "$savepath" != "" ]; then
    echo "[x] 正在保存高清壁纸到保存路径..."
    mkdir -p "$savepath"
    cp $tmpfile "$savepath/$filename"
    chmod 755 "$savepath/$filename"
fi

# 提示正在将图片复制到FNOS路径
echo "[x] 正在复制JPG壁纸到FNOS路径..."

# 先备份当前壁纸（和真实壁纸同目录；固定文件名，每次覆盖 → 只保留上一张，不累积）
cp -f "$wallpaper_path"       "$wallpaper_path.bak" 2>/dev/null || true
cp -f "$thumb_wallpaper_path" "$thumb_wallpaper_path.bak" 2>/dev/null || true

# 覆盖大图（原子替换：先写同目录临时文件再 mv）
cp -f "$tmpfile" "$wallpaper_path.new.jpg" && mv -f "$wallpaper_path.new.jpg" "$wallpaper_path"

# 生成缩略图（fnOS 用 500 宽；ffmpeg 可用则用它，否则退化为拷贝大图）
if command -v ffmpeg >/dev/null 2>&1; then
  ffmpeg -nostdin -hide_banner -loglevel error -y -i "$wallpaper_path" -vf "scale=500:-1" -q:v 5 "$thumb_wallpaper_path.new.jpg" \
    && mv -f "$thumb_wallpaper_path.new.jpg" "$thumb_wallpaper_path" \
    && echo "[x] 缩略图已重新生成"
else
  cp -f "$tmpfile" "$thumb_wallpaper_path"
  echo "[x] 无 ffmpeg，缩略图直接拷贝大图"
fi

chmod 644 "$wallpaper_path" 2>/dev/null || true
chmod 600 "$thumb_wallpaper_path" 2>/dev/null || true

# 打破浏览器缓存：URL 加版本参数（否则同一 URL 服务端回 304，浏览器一直显示旧图）
if command -v psql >/dev/null 2>&1; then
  WP_VER=$(date +%Y%m%d%H%M)
  psql -U postgres -d trim_sac -Atc \
    "update wallpaper set \
       url = regexp_replace(url, '\\?.*$', '') || '?v=$WP_VER', \
       thumbnail_url = regexp_replace(coalesce(thumbnail_url, ''), '\\?.*$', '') || '?v=$WP_VER' \
     where id = (select single_photo_wp_id from user_preference where user_id = $WP_UID limit 1)" \
    >/dev/null 2>&1 && echo "[x] 壁纸 URL 已加版本参数 v=$WP_VER（破缓存）"
fi

# ==== 更新登录页背景（bind mount 绕过系统保护）====
if [ "$login_bg" = "yes" ] && command -v ffmpeg >/dev/null 2>&1; then
  echo "[x] 正在更新登录页背景..."
  mkdir -p "$login_bg_dir"
  # 转成 webp（质量 85，和系统原图同格式）
  if ffmpeg -nostdin -hide_banner -loglevel error -y -i "$tmpfile" -c:v libwebp -quality 85 "$login_bg_src.new.webp" 2>/dev/null; then
    mv -f "$login_bg_src.new.webp" "$login_bg_src"
    # 已挂载则先卸载，再重新挂载新图
    if mountpoint -q "$login_bg_target" 2>/dev/null; then
      umount "$login_bg_target" 2>/dev/null || true
    fi
    if mount --bind "$login_bg_src" "$login_bg_target" 2>/dev/null; then
      # 只读挂载：阻止 fnOS 刷新静态资源时通过挂载点覆盖源文件；源文件仍可直接更新
      if mount -o remount,bind,ro "$login_bg_target" 2>/dev/null; then
        echo "[x] 登录页背景已挂载并设为只读: $login_bg_src -> $login_bg_target"
      else
        echo "[!] 登录页背景已挂载，但设为只读失败"
      fi
    else
      echo "[!] 登录页背景 bind mount 失败（需 root 权限）"
    fi
  else
    echo "[!] 登录页背景 webp 转换失败"
  fi
fi

# 提示正在清理临时文件
echo "[x] 清理临时文件..."

# 删除下载的临时文件
rm -f /tmp/bing_*.jpg
rm -f /tmp/thumb-bing_*.jpg

# 提示操作完成
echo "[x] 完成！你的壁纸已更新。"

echo "--- 结果自检 ---"
echo "壁纸: $wallpaper_path"
ls -l "$wallpaper_path" "$thumb_wallpaper_path" 2>/dev/null
echo "缩略图尺寸: $(file "$thumb_wallpaper_path" 2>/dev/null | grep -oE '[0-9]+x[0-9]+' | head -1)"
if [ "$login_bg" = "yes" ]; then
  echo "登录页背景: $login_bg_target"
  echo "  挂载状态: $(mountpoint -q "$login_bg_target" && echo mounted || echo NOT-mounted)"
  echo "  挂载选项: $(findmnt -no OPTIONS --target "$login_bg_target" 2>/dev/null || true)"
  ls -l "$login_bg_src" 2>/dev/null
fi
