# inyo.cc 自用配置仓库

个人自用：mihomo/OpenClash 分流规则、群晖 / 飞牛 NAS 脚本、网页素材。

## 目录结构

```text
scripts/
  wallpaper/
    change_dsm_wallpaper.sh        # 群晖 DSM 必应每日壁纸（登录背景 + 桌面壁纸）
    change_fnos_wallpaper.sh       # 飞牛 fnOS 必应壁纸（当前路径待更新）
  synology/
    replace_synology_ssl_certs.sh  # 群晖 SSL 证书部署到各服务目录并重启相关服务
  docker/
    docker-compose-up.sh           # Compose「有更新才更新」自动更新器（v3.3.2）
rules/
  mihomo/
    direct.list                    # 自定义直连规则
    proxy.list                     # 自定义强制代理规则
    fakeipfilter-cn.list           # fake-ip 过滤（国内侧）
    fakeipfilter-!cn.list          # fake-ip 过滤（海外侧）
assets/
  icons/                           # 站点 / 策略组图标
  js/
    canvas-nest.js                 # ParticleNetwork v2.0.4 网页背景粒子动画
```

## 外部引用（改路径前必须同步更新）

| 仓库文件 | 使用方 | raw URL |
|---|---|---|
| `scripts/wallpaper/change_dsm_wallpaper.sh` | QNASmini 计划任务 ID 3（每日 00:03） | `https://github.inyo.cc/https://raw.githubusercontent.com/weng5040/inyo.cc/refs/heads/main/scripts/wallpaper/change_dsm_wallpaper.sh` |
| `scripts/docker/docker-compose-up.sh` | QNASmini 计划任务 ID 9 | `https://raw.giteeusercontent.com/inyo/inyo.cc/raw/main/scripts/docker/docker-compose-up.sh` |
| `rules/mihomo/direct.list` | OpenClash `CoolMe_Direct` | `https://gitee.com/inyo/inyo.cc/raw/main/rules/mihomo/direct.list` |
| `rules/mihomo/proxy.list` | OpenClash `CoolMe_Proxy` | `https://gitee.com/inyo/inyo.cc/raw/main/rules/mihomo/proxy.list` |
| `rules/mihomo/fakeipfilter-cn.list` | OpenClash `fakeipfilter_cn` | `https://gitee.com/inyo/inyo.cc/raw/main/rules/mihomo/fakeipfilter-cn.list` |
| `rules/mihomo/fakeipfilter-!cn.list` | OpenClash `fakeipfilter_!cn` | `https://gitee.com/inyo/inyo.cc/raw/main/rules/mihomo/fakeipfilter-!cn.list` |
| `assets/icons/inyo.png` | OpenClash 策略组图标 | `https://github.com/weng5040/inyo.cc/raw/main/assets/icons/inyo.png` |

Gitee 镜像：`https://gitee.com/inyo/inyo.cc`（自动同步 GitHub main）。

## 维护约定

- 脚本按用途放 `scripts/<用途>/`，不放根目录，不用隐藏目录。
- 规则统一放 `rules/mihomo/`，文件名小写。
- 素材统一放 `assets/`。
- 任何文件移动 / 重命名，先查上表同步更新使用方，再提交。