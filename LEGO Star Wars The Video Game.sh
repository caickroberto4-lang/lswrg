#!/bin/bash

XDG_DATA_HOME=${XDG_DATA_HOME:-$HOME/.local/share}

if [ -d "/opt/system/Tools/PortMaster/" ]; then
  controlfolder="/opt/system/Tools/PortMaster"
elif [ -d "/opt/tools/PortMaster/" ]; then
  controlfolder="/opt/tools/PortMaster"
elif [ -d "$XDG_DATA_HOME/PortMaster/" ]; then
  controlfolder="$XDG_DATA_HOME/PortMaster"
else
  controlfolder="/roms/ports/PortMaster"
fi

source $controlfolder/control.txt
[ -f "${controlfolder}/mod_${CFW_NAME}.txt" ] && source "${controlfolder}/mod_${CFW_NAME}.txt"
get_controls

GAMEDIR="/$directory/ports/legostarwarsthevideogame"
cd "$GAMEDIR"
> "$GAMEDIR/log.txt" && exec > >(tee "$GAMEDIR/log.txt") 2>&1
echo "Package: $(cat VERSION 2>/dev/null || echo unknown)"
echo "Device: $DEVICE_NAME ($DEVICE_CPU, ${DEVICE_RAM} GB), $CFW_NAME $CFW_VERSION, PortMaster $PM_VERSION, kernel $(uname -r)"

disc=""
for f in gamefiles/*; do
  case "${f,,}" in
    *.iso|*.gcm|*.rvz) disc="$f"; break ;;
  esac
done
if [ -z "$disc" ]; then
  echo "No disc image in $GAMEDIR/gamefiles."
  pm_message "Copy your LEGO Star Wars: The Video Game disc image (GL5E4F) as .iso, .gcm or .rvz into legostarwarsthevideogame/gamefiles."
  sleep 5
  pm_finish
  exit 1
fi
echo "Disc: $disc"

# AmberELEC GO-Super Gamepad fix
if [ "$CFW_NAME" = AmberELEC ] && grep ',GO-Super Gamepad,' <<< "$sdl_controllerconfig" | grep -qv 'rightstick:'; then
  pm_pad=$(grep -m1 ',GO-Super Gamepad,' "$controlfolder/gamecontrollerdb.txt")
  [ -n "$pm_pad" ] && sdl_controllerconfig="$sdl_controllerconfig"$'\n'"$pm_pad"
fi

export SDL_GAMECONTROLLERCONFIG="$sdl_controllerconfig"
FPS=30
RENDER_DIVISOR=2
SATURACAO=1.3
CONTRASTE=1.1
IDIOMA=pt
BOOT=0
[ -f portverse.cfg ] && source <(tr -d '\r' < portverse.cfg)
export GCRT_RENDER_DIVISOR="$RENDER_DIVISOR"
export PORTVERSE_FPS="$FPS"
export GCRT_SATURATION="$SATURACAO"
export GCRT_CONTRAST="$CONTRASTE"
if [ "$IDIOMA" = pt ] && [ -f traducao.pvt ]; then export GCRT_OVERLAY="$GAMEDIR/traducao.pvt"; fi
echo "Portverse Cube: $FPS fps, render divisor $RENDER_DIVISOR, language $IDIOMA"

# Portverse boot
PORTVERSE_BOOT="$GAMEDIR/portverse/boot.sh"
[ -f "$PORTVERSE_BOOT" ] || PORTVERSE_BOOT="/$directory/ports/portverse/boot.sh"
if [ "$BOOT" = 1 ] && [ -f "$PORTVERSE_BOOT" ]; then
  export controlfolder directory ESUDO
  bash "$PORTVERSE_BOOT" || echo "Portverse boot ended with status $?"
fi

$ESUDO chmod +x "$GAMEDIR/legostarwarsthevideogame.${DEVICE_ARCH}"
mkdir -p saves cache

# RK3326: keep CPU, GPU and memory at full clock while the game runs, then restore.
governed=()
for gov in /sys/devices/system/cpu/cpufreq/policy*/scaling_governor            /sys/class/devfreq/*gpu*/governor /sys/class/devfreq/*dmc*/governor; do
  [ -f "$gov" ] || continue
  old=$(cat "$gov")
  $ESUDO sh -c "echo performance > $gov" 2>/dev/null && governed+=("$gov=$old")
done
restore_governors() {
  for entry in "${governed[@]}"; do
    $ESUDO sh -c "echo ${entry#*=} > ${entry%=*}" 2>/dev/null
  done
}
trap restore_governors EXIT

$GPTOKEYB "legostarwarsthevideogame.${DEVICE_ARCH}" &
pm_platform_helper "$GAMEDIR/legostarwarsthevideogame.${DEVICE_ARCH}"
./legostarwarsthevideogame.${DEVICE_ARCH} "$disc" saves cache
status=$?

if [ "$status" -gt 128 ] && [ "$status" -ne 143 ]; then
  echo "The game was stopped by signal $((status - 128))."
  dmesg 2>/dev/null | grep -i -A2 "legostarwarsthevideogame" | tail -n 12
fi

pm_finish
