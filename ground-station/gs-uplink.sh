#!/bin/bash
# Internet uplink for the ground station: join one of the known WiFi networks
# whenever one is in range.
#
# Known networks are the NetworkManager connections whose names start with
# "uplink-", tried in name order (uplink-1-home before uplink-2-phone).
# Add one with:
#   sudo nmcli con add type wifi ifname wlan0 con-name uplink-3-NAME ssid "SSID" \
#        wifi-sec.key-mgmt wpa-psk wifi-sec.psk "PASSWORD" autoconnect no \
#        ipv4.route-metric 600 ipv6.method disabled
#
# The Pi's one WiFi chip can be hotspot (uap0) and client (wlan0) only on the
# SAME channel. So the BaitBoat hotspot is moved to the chosen network's channel
# first when they differ (a drop of about 10 s for its clients), and the client
# is tied to that one access point so it cannot roam to another channel.
AP=hotspot
fails=0
while sleep 20; do
    nmcli -t -f GENERAL.STATE dev show wlan0 | grep -q ':100 ' && { fails=0; continue; }
    # after repeated failures (wrong password, weak signal) try less often
    if [ "$fails" -ge 3 ]; then fails=$((fails + 1)); [ $((fails % 15)) -ne 0 ] && continue; fi
    scan=$(nmcli -t --escape no -f SIGNAL,CHAN,BSSID,SSID dev wifi list ifname wlan0 --rescan auto 2>/dev/null)
    [ -z "$scan" ] && continue
    while read -r con; do
        ssid=$(nmcli -g 802-11-wireless.ssid con show "$con") || continue
        # strongest access point with this name, 2.4 GHz preferred (longer range, as BaitBoat follows it)
        best=$(printf '%s\n' "$scan" | awk -F: -v s="$ssid" '
            { name = $9; for (i = 10; i <= NF; i++) name = name ":" $i }
            name == s { score = $1 + ($2 <= 14 ? 1000 : 0)
                        if (score > top) { top = score; out = $2 " " $3 ":" $4 ":" $5 ":" $6 ":" $7 ":" $8 } }
            END { if (out) print out }')
        [ -z "$best" ] && continue
        chan=${best%% *}; bssid=${best#* }
        apchan=$(/usr/sbin/iw dev uap0 info 2>/dev/null | awk '/channel/ { print $2 }')
        nmcli con modify "$con" 802-11-wireless.bssid "$bssid"
        if [ "$chan" != "$apchan" ]; then
            band=bg; [ "$chan" -gt 14 ] && band=a
            logger -t gs-uplink "$ssid on channel $chan, BaitBoat on ${apchan:-none}: moving BaitBoat"
            nmcli con modify "$AP" 802-11-wireless.band "$band" 802-11-wireless.channel "$chan"
            nmcli con down "$AP" >/dev/null 2>&1
            nmcli --wait 40 con up "$con" >/dev/null 2>&1; rc=$?
            nmcli --wait 30 con up "$AP" >/dev/null 2>&1
        else
            nmcli --wait 40 con up "$con" >/dev/null 2>&1; rc=$?
        fi
        if [ "$rc" -eq 0 ]; then fails=0; logger -t gs-uplink "joined $ssid on channel $chan"
        else fails=$((fails + 1)); nmcli con down "$con" >/dev/null 2>&1; logger -t gs-uplink "could not join $ssid (attempt $fails)"; fi
        break
    done < <(nmcli -t -f NAME con show | grep '^uplink-' | sort)
done
