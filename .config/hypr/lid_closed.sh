#!/bin/bash

if [ "$(acpi -a)" == "Adapter 0: on-line" ]
then
	hyprctl eval 'hl.monitor({ output = "eDP-1", disabled = true })'
else
	hyprlock & disown
	systemctl suspend
fi
