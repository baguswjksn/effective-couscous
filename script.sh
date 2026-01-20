#!/usr/bin/env bash
set -uo pipefail

CONFIG=".conf"

[[ -f "$CONFIG" ]] || { echo "Config not found"; exit 1; }
source "$CONFIG"

# enable this line for temporary debuging
#echo "DEBUG: CPU_MAJOR=$CPU_MAJOR CPU_CRITICAL=$CPU_CRITICAL"
#echo "DEBUG: MEM_MAJOR=$MEM_MAJOR MEM_CRITICAL=$MEM_CRITICAL"
#echo "DEBUG: TELEGRAM_USERS=${TELEGRAM_USERS[*]}"

HOSTNAME=$(hostname)
IPADDR=$(hostname -I | awk '{print $1}')
NOW=$(date "+%Y-%m-%d %H:%M:%S")

send_telegram() {
  local MSG="$1"
  for CHAT_ID in "${TELEGRAM_USERS[@]}"; do
    echo "DEBUG: sending message:"
    echo "$MSG"
    curl -X POST "https://api.telegram.org/bot${BOT_TOKEN}/sendMessage" \
      -d chat_id="$CHAT_ID" \
      -d text="$MSG" \
      -d parse_mode="HTML"
  done
}

show_config() {
  cat "$CONFIG"
}

edit_config() {
  ${EDITOR} "$CONFIG"
}

top_cpu() {
  ps -eo comm,pid,%cpu --sort=-%cpu \
    | sed 1d \
    | head -n "$TOP_N" \
    | awk '{printf "%s(%s)-(%.2f%%);", $1,$2,$3}' \
    | tr -d '\n' \
    | sed 's/;$//'
}

top_mem() {
  ps -eo comm,pid,%mem --sort=-%mem \
    | sed 1d \
    | head -n "$TOP_N" \
    | awk '{printf "%s(%s)-(%.2f%%);", $1,$2,$3}' \
    | tr -d '\n' \
    | sed 's/;$//'
}

check_memory() {
  MEM_USED=$(free | awk '/Mem:/ {print int($3/$2*100)}')

  #echo "DEBUG: MEM_USED=$MEM_USED"

  if [ "$MEM_USED" -ge "$MEM_CRITICAL" ]; then
    SEV="critical"
  elif [ "$MEM_USED" -ge "$MEM_MAJOR" ]; then
    SEV="major"
  else
    return
  fi

  MSG="${SEV}(${NOW})(${HOSTNAME} ${IPADDR}) Physical memory usage is now ${MEM_USED}%, Top Processes ($(top_mem))"
  send_telegram "$MSG"
}

check_cpu() {
  read -r cpu user nice system idle iowait irq softirq steal _ < /proc/stat
  TOTAL=$((user + nice + system + idle + iowait + irq + softirq + steal))
  BUSY=$((TOTAL - idle))

  # integer percentage, locale-safe
  CPU_INT=$(( BUSY * 100 / TOTAL ))

  #echo "DEBUG: CPU_INT=${CPU_INT}%"

  if [ "$CPU_INT" -ge "$CPU_CRITICAL" ]; then
    SEV="critical"
  elif [ "$CPU_INT" -ge "$CPU_MAJOR" ]; then
    SEV="major"
  else
    return
  fi

  MSG="${SEV}(${NOW})(${HOSTNAME} ${IPADDR}) Total cpu is now ${CPU_INT}%, Top Processes ($(top_cpu))"
  send_telegram "$MSG"
}

check_disk() {
  for RULE in "${DISK_RULES[@]}"; do
    IFS=: read -r MP MAJ CRI LABEL <<< "$RULE"
    df -P "$MP" 2>/dev/null | awk 'NR==2 {print $5,$2}' | while read -r USE TOTAL; do
      USE=${USE%\%}
      if [[ "$USE" -ge "$CRI" ]]; then
        SEV="critical"
      elif [[ "$USE" -ge "$MAJ" ]]; then
        SEV="$LABEL"
      else
        continue
      fi
      FREE=$((100-USE))
      SIZE=$(df -hP "$MP" | awk 'NR==2 {print $2}')
      MSG="${SEV}(${NOW})(${HOSTNAME} ${IPADDR}) Disk free on ${MP} is now ${FREE}%, out of total size ${SIZE}"
      send_telegram "$MSG"
    done
  done
}

case "${1:-}" in
  -l) show_config ;;
  -e) edit_config ;;
  *)
    check_memory
    check_cpu
    check_disk
    ;;
esac