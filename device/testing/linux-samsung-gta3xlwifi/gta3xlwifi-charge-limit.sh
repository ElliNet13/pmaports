#!/bin/sh
# Stop charging at STOP_AT percent and allow it again at RESUME_AT percent.
STOP_AT="${STOP_AT:-70}"
RESUME_AT="${RESUME_AT:-50}"
SUPPLIES="${SUPPLIES:-/sys/class/power_supply}"
INTERVAL="${INTERVAL:-30}"

capacity="$SUPPLIES/s2mu005-fg/capacity"
behaviour="$SUPPLIES/s2mu005-charger/charge_behaviour"

if ! [ "$RESUME_AT" -lt "$STOP_AT" ]; then
	echo "RESUME_AT ($RESUME_AT) must be below STOP_AT ($STOP_AT)" >&2
	exit 1
fi
if [ ! -w "$behaviour" ]; then
	echo "$behaviour is not writable (old kernel, or not root)" >&2
	exit 1
fi

# Always leave charging enabled when this stops.
trap 'echo auto >"$behaviour"' EXIT
trap 'exit 0' INT TERM

wanted=auto
while :; do
	if ! percent=$(cat "$capacity"); then
		echo "cannot read $capacity" >&2
		exit 1
	fi
	previous=$wanted
	if [ "$percent" -ge "$STOP_AT" ]; then
		wanted=inhibit-charge
	elif [ "$percent" -le "$RESUME_AT" ]; then
		wanted=auto
	fi
	[ "$wanted" = "$previous" ] || echo "battery at $percent%: $wanted"
	echo "$wanted" >"$behaviour"
	sleep "$INTERVAL" &
	wait $!
done
