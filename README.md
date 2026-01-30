# effective-couscous

A lightweight Bash monitoring script that tracks CPU, memory, and disk usage on Linux servers and sends real-time Telegram alerts when limits are exceeded.
Ideal for VPS, containers, and minimal setups needing simple, agent-free monitoring.

![Telegram Alert Example](./demo.png)

## ✨ Features

- CPU usage monitoring
- Memory (RAM) usage monitoring
- Disk usage monitoring per mount point
- Configurable thresholds (major / critical)
- Telegram notifications (multiple users supported)
- Shows top processes consuming CPU or RAM
- Single config file
- Works with cron or systemd timers

## One-liner Installation

```bash
git clone https://github.com/baguswjksn/effective-couscous.git && cd effective-couscous && rm README.md demo.png && mv conf.example .conf && chmod +x script.sh
```
## 🔥 How to use
to show config simply 
```shell
./script.sh          # uses MODE from config
./script.sh --debug  # force debug mode
./script.sh --prod   # force prod mode
./script.sh -l       # show config
./script.sh -e       # edit config
```