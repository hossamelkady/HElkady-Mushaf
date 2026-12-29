#!/usr/bin/env bash
# Creates the release signing key for آيات and android/key.properties.
# Run this once on your own machine, keep the .jks file and its password safe,
# and never commit either of them.
set -e
KEYSTORE="${1:-$HOME/ayat-release.jks}"
ALIAS="${2:-ayat}"
read -r -s -p "Choose a keystore password (12 characters or more): " PW; echo
[ ${#PW} -ge 12 ] || { echo "password too short"; exit 1; }
keytool -genkeypair -v -keystore "$KEYSTORE" -alias "$ALIAS" \
  -keyalg RSA -keysize 4096 -validity 10000 \
  -storepass "$PW" -keypass "$PW" \
  -dname "CN=HElkady-Mushaf, OU=Mobile, O=HElkady, L=Cairo, C=EG"
cat > android/key.properties <<EOF
storePassword=$PW
keyPassword=$PW
keyAlias=$ALIAS
storeFile=$KEYSTORE
EOF
echo "done: $KEYSTORE and android/key.properties"
