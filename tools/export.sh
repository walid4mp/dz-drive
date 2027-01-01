#!/bin/bash
# export.sh VERSION: signed APK into the release folder, then the badging and the signature line. Never prints the key's password
R=/home/user/DZ-DRIVE-RELEASE; V=$1; cd /home/user/dz-drive-game; export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=$(ls $R/*.keystore /home/user/*/*.keystore 2>/dev/null | head -1) GODOT_ANDROID_KEYSTORE_RELEASE_USER=dzdrive
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=$(grep -oE '[^ :=]+$' "$(find $R -name keystore-password.txt | head -1)" | tail -1)
timeout 115 /opt/godot/godot --headless --export-release Android $R/DZ-DRIVE-$V.apk 2>&1 | grep -iE "^ERROR|SCRIPT ERR" | head; A=$(find / -name apksigner -not -path "/proc/*" 2>/dev/null | head -1)
$A verify --print-certs $R/DZ-DRIVE-$V.apk 2>/dev/null | grep -i "sha-256" | head -1 | cut -c1-70; $(dirname $A)/aapt2 dump badging $R/DZ-DRIVE-$V.apk 2>/dev/null | head -1 | cut -c1-80; ls -la $R/DZ-DRIVE-$V.apk
