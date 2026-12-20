#!/bin/sh
# System info panel shown in fuzzel; opened from the Waybar button.
export LC_ALL=C.UTF-8

cpu_sample() { awk '/^cpu /{t=0; for(i=2;i<=9;i++) t+=$i; print t, $5+$6}' /proc/stat; }
set -- $(cpu_sample); sleep 0.3; a=$1 b=$2; set -- $(cpu_sample)
cpu=$(( $1 > a ? 100 * (($1 - a) - ($2 - b)) / ($1 - a) : 0 ))

info() {
    printf 'CPU      %s%%  (%s cores)\n' "$cpu" "$(nproc)"
    awk '{printf "Load     %s  %s  %s\n", $1, $2, $3}' /proc/loadavg
    awk '/^MemTotal/{t=$2} /^MemAvailable/{a=$2} /^SwapTotal/{st=$2} /^SwapFree/{sf=$2}
         END {g=1048576
              printf "Memory   %.1f / %.1f GiB  (%d%%)\n", (t-a)/g, t/g, 100*(t-a)/t
              if (st) printf "Swap     %.1f / %.1f GiB\n", (st-sf)/g, st/g}' /proc/meminfo
    df -h / | awk 'NR==2{printf "Disk     %s / %s  (%s)\n", $3, $2, $5}'
    awk '{m=int($1/60); printf "Uptime   %dd %dh %dm\n", m/1440, m%1440/60, m%60}' /proc/uptime
    echo
    echo 'Top memory'
    ps -eo comm=,rss= --sort=-rss | head -4 | awk '{v=$NF; $NF=""; printf "  %-18.18s %6d MiB\n", $0, v/1024}'
}

out=$(info)
printf '%s\n' "$out" | fuzzel --dmenu --anchor=top-right --x-margin=10 --y-margin=10 \
    --width=38 --lines="$(printf '%s\n' "$out" | wc -l)" --placeholder='System info' >/dev/null
