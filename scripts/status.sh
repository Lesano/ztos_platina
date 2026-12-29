#!/bin/bash
# Painel da compilação do ztOS. Só lê: fechá-lo (Ctrl+C) não afeta a compilação.
#   scripts/status.sh         atualiza a cada 3 segundos
#   scripts/status.sh once    mostra uma vez
BASE=$(cd "$(dirname "$0")/.." && pwd)
L=$BASE/ref/ztOS/build/ztos/gsi/build.log
# texto no registo | nome | o que faz
STEPS=(
"unpacking Arch|Extrair o Arch Linux|O sistema base para ARM"
"setting up package|Chaves de assinatura|Para confirmar que os pacotes são autênticos"
"updating the base|Atualizar o sistema|Versões mais recentes do sistema base"
"installing ztOS's packages|Instalar pacotes|Quase 400: gráficos, som, rede, Qt..."
"installing ztOSAndroid|Suporte Android|Para correr aplicações Android (ATL)"
"removing the other|Limpar outros ambientes|O ztMETRO fica como única interface"
"installing ztOSIAL|ztOSIAL|Liga o ztOS ao hardware do telemóvel"
"installing zrn-sdk|zrn-sdk|Base das aplicações do ztOS"
"building ztMETRO|Compilar o ztMETRO|A interface, as aplicações e o navegador"
"building zrn-pushd|Notificações|Avisos das aplicações Android"
"adding ztOS's files|Ficheiros do ztOS|Configuração, fundos e toques"
"adding Android|Receita do Waydroid|Vem incluída, mas o teu kernel não a usa"
"installing the ztOS SDK|SDK|Ferramentas para criar aplicações"
"installing ztOS's apps|Welcome e Música|As aplicações de origem"
"time, language|Hora e idioma|Fuso horário e língua do sistema"
"turning on|Serviços|O que arranca com o telemóvel"
"tidying up|Arrumar|Apagar ficheiros temporários"
"packing the GSI|Empacotar|Comprimir o sistema num só ficheiro"
)
G=$'\e[32m' Y=$'\e[1;33m' C=$'\e[1;36m' R=$'\e[1;31m' D=$'\e[90m' B=$'\e[1m' N=$'\e[0m'
SPIN=(⠋ ⠙ ⠹ ⠸ ⠼ ⠴ ⠦ ⠧ ⠇ ⠏) tick=0

show() {
	local pid log last=-1 packed=0 phone=0 i key name what total done_n fill bar="" load age line cc
	pid=$(pgrep -of 'scripts/build\.sh')
	log=$(grep -aE '^STEP |^STAGE-OK$' "$L" 2>/dev/null)
	grep -qx STAGE-OK <<<"$log" && packed=1
	pgrep -f 'scripts/assemble\.sh' >/dev/null && phone=1
	[ $phone = 0 ] && [ $packed = 1 ] && [ -z "$pid" ] && [ -f "$BASE/out/ztos-platina-root.img" ] && phone=2
	for i in "${!STEPS[@]}"; do
		grep -qF "STEP ${STEPS[$i]%%|*}" <<<"$log" && last=$i
	done
	total=$(( ${#STEPS[@]} + 1 ))
	done_n=$last; [ "$done_n" -lt 0 ] && done_n=0
	[ $packed = 1 ] && done_n=${#STEPS[@]}
	[ $phone = 2 ] && done_n=$total
	fill=$(( done_n * 36 / total ))
	for ((i = 0; i < 36; i++)); do [ $i -lt $fill ] && bar+="█" || bar+="░"; done

	echo
	echo "  ${C}ztOS${N} ${B}para o Xiaomi Mi 8 Lite${N}"
	if [ -n "$pid" ]; then echo "  ${G}●${N} a compilar há ${B}$(ps -o etime= -p "$pid" | tr -d ' ')${N}   ${D}$(date +%H:%M:%S)${N}"
	elif [ $phone = 2 ]; then echo "  ${G}✔ Terminado!${N}"
	else echo "  ${R}■ parado${N}: a compilação não está a correr"; fi
	echo
	echo "  ${C}$bar${N} ${B}$done_n de $total passos${N}"
	echo
	for i in "${!STEPS[@]}"; do
		IFS='|' read -r key name what <<<"${STEPS[$i]}"
		if [ $packed = 1 ] || [ "$i" -lt "$last" ]; then echo "  ${G}✔${N} $name"
		elif [ "$i" = "$last" ]; then echo "  ${Y}${SPIN[tick % 10]} $name${N}  ${D}$what${N}"
		else echo "  ${D}· $name${N}"; fi
	done
	name="Parte do Mi 8 Lite"
	case $phone in
	1) echo "  ${Y}${SPIN[tick % 10]} $name${N}  ${D}Wi-Fi, modem e imagem final (detalhes na outra janela)${N}";;
	2) echo "  ${G}✔${N} $name";;
	*) echo "  ${D}· $name${N}";;
	esac

	cc=$(ps -eo etime=,args= | grep -E '/cc1(plus)? ' | grep -v grep | while read -r age line; do
		echo "$age $(grep -oE '[^ ]+\.(c|cc|cpp)( |$)' <<<"$line" | head -1)"; done | sort -u | sort -r | head -6)
	if [ -n "$cc" ]; then
		echo; echo "  ${B}A compilar${N}"
		while read -r age line; do printf '    %s%-28s%s há %s\n' "$C" "$line" "$N" "$age"; done <<<"$cc"
	fi

	echo
	load=$(cut -d' ' -f1 /proc/loadavg)
	printf '  %sProcessador%s %s de %s núcleos' "$B" "$N" "$load" "$(nproc)"
	printf '   %sMemória livre%s %s' "$B" "$N" "$(free -h | awk '/^Mem/{print $7}')"
	for i in /sys/class/power_supply/BAT*; do
		[ -r "$i/capacity" ] || continue
		printf '   %sBateria%s %s%%' "$B" "$N" "$(cat "$i/capacity")"
		[ "$(cat "$i/status")" = Discharging ] && printf ' %sliga à corrente!%s' "$R" "$N"
	done
	echo
	if [ -n "$pid" ] && [ $packed = 0 ] && [ -f "$L" ]; then
		age=$(( $(date +%s) - $(stat -c %Y "$L") ))
		if [ $age -gt 600 ] && [ -z "$cc" ] && [ "${load%.*}" -lt 1 ]; then
			echo "  ${R}⚠ Sem atividade há $((age / 60)) min: pode ter encravado${N}"
		else echo "  ${G}Tudo normal${N} ${D}(última novidade há $age s)${N}"; fi
	elif [ -z "$pid" ] && [ $phone = 0 ] && [ -f "$L" ]; then
		echo; echo "  ${B}Fim do registo${N}"; tail -n 6 "$L" | cut -c1-100 | sed 's/^/    /'
	fi
	echo
	for i in "$BASE"/out/*.img; do [ -f "$i" ] && echo "  ${G}▣${N} ${i##*/} ${D}$(du -h "$i" | cut -f1)${N}"; done
}
[ "${1:-}" = once ] && { show; exit; }
trap 'printf "\e[?25h\n"; exit' INT TERM
printf '\e[?25l'; clear
while :; do
	out=$(show)
	printf '\e[H%s\e[J' "$(sed $'s/$/\e[K/' <<<"$out")"
	tick=$((tick + 1)); sleep 3
done
