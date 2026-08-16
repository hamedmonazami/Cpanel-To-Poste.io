#!/usr/bin/env bash

set -u
set -o pipefail

HOST1="source IP"
HOST2="Destionation IP"

LOGDIR="/root/imapsync-logs/$(date +%Y%m%d-%H%M%S)"
mkdir -p "$LOGDIR"

echo "=============================================="
echo " cPanel -> poste.io bulk IMAP migration"
echo " Source:      $HOST1"
echo " Destination: $HOST2"
echo " Logs:        $LOGDIR"
echo "=============================================="
echo

read -rsp "Old cPanel password: " IMAPSYNC_PASSWORD1
echo

read -rsp "Poste.io password (ENTER if same as cPanel): " IMAPSYNC_PASSWORD2
echo

if [ -z "$IMAPSYNC_PASSWORD2" ]; then
    IMAPSYNC_PASSWORD2="$IMAPSYNC_PASSWORD1"
fi

export IMAPSYNC_PASSWORD1
export IMAPSYNC_PASSWORD2

cleanup() {
    unset IMAPSYNC_PASSWORD1
    unset IMAPSYNC_PASSWORD2
}

trap cleanup EXIT

EMAILS=(
"info@example.com"
"test@example.com"
)

TOTAL=${#EMAILS[@]}
SUCCESS=0
CHECK=0

SUMMARY="$LOGDIR/summary.txt"

echo "Migration started: $(date)" > "$SUMMARY"
echo "Total mailboxes: $TOTAL" >> "$SUMMARY"
echo "==============================================" >> "$SUMMARY"

echo
echo "Total mailboxes: $TOTAL"
echo

docker pull gilleslamiral/imapsync

COUNT=0

for EMAIL in "${EMAILS[@]}"; do

    COUNT=$((COUNT + 1))

    SAFE_NAME="${EMAIL//@/_at_}"
    SAFE_NAME="${SAFE_NAME//./_}"

    LOGFILE="$LOGDIR/${SAFE_NAME}.log"

    echo
    echo "============================================================"
    echo "[$COUNT/$TOTAL] Migrating: $EMAIL"
    echo "============================================================"

    docker run --rm \
        -e IMAPSYNC_PASSWORD1 \
        -e IMAPSYNC_PASSWORD2 \
        gilleslamiral/imapsync \
        imapsync \
        --host1 "$HOST1" \
        --port1 993 \
        --ssl1 \
        --user1 "$EMAIL" \
        --host2 "$HOST2" \
        --port2 993 \
        --ssl2 \
        --user2 "$EMAIL" \
        --automap \
        --syncinternaldates \
        --addheader \
        --noreleasecheck \
        2>&1 | tee "$LOGFILE"

    RESULT=${PIPESTATUS[0]}

    if [ "$RESULT" -eq 0 ]; then
        echo
        echo ">>> SUCCESS: $EMAIL"
        echo "SUCCESS | $EMAIL | exit=$RESULT" >> "$SUMMARY"
        SUCCESS=$((SUCCESS + 1))
    else
        echo
        echo ">>> CHECK REQUIRED: $EMAIL (exit code $RESULT)"
        echo "CHECK   | $EMAIL | exit=$RESULT | log=$LOGFILE" >> "$SUMMARY"
        CHECK=$((CHECK + 1))
    fi

done

cleanup

echo
echo "============================================================"
echo "               MIGRATION FINISHED"
echo "============================================================"
echo
echo "Total   : $TOTAL"
echo "Success : $SUCCESS"
echo "Check   : $CHECK"
echo
echo "Logs:"
echo "$LOGDIR"
echo
echo "Summary:"
echo "$SUMMARY"
echo

echo "==============================================" >> "$SUMMARY"
echo "Finished: $(date)" >> "$SUMMARY"
echo "Success: $SUCCESS" >> "$SUMMARY"
echo "Check: $CHECK" >> "$SUMMARY"

cat "$SUMMARY"

chmod 700 /root/migrate-all-mailboxes.sh

/root/migrate-all-mailboxes.sh
