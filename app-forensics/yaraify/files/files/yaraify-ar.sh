#!/bin/sh
# Wazuh Active Response shim: reads JSON alert from stdin and invokes yrfy/yaraify

read -r INPUT_JSON

# Extract file path and sha256 from Wazuh FIM (syscheck) alert JSON
FILE_PATH=$(printf '%s' "${INPUT_JSON}" | jq -r '.parameters.alert.syscheck.path // empty')
FILE_HASH=$(printf '%s' "${INPUT_JSON}" | jq -r '.parameters.alert.syscheck.sha256_after // empty')

# Load API key from Wazuh's environment or local secret file
[ -f /var/ossec/etc/yaraify.env ] && . /var/ossec/etc/yaraify.env

LOG_FILE="/var/ossec/logs/active-responses.log"
AR_BIN="/var/ossec/active-response/bin"

# 1. Fast hash lookup first (avoids uploading known samples)
if [ -n "${FILE_HASH}" ] && [ -x "${AR_BIN}/yrfy" ]; then
	"${AR_BIN}/yrfy" query -sha256 "${FILE_HASH}" >> "${LOG_FILE}" 2>&1
elif [ -n "${FILE_HASH}" ] && [ -x "${AR_BIN}/yaraify_lookup_hash" ]; then
	"${AR_BIN}/yaraify_lookup_hash" "${FILE_HASH}" >> "${LOG_FILE}" 2>&1
fi

# 2. Optional full scan if file still exists on disk
if [ -n "${FILE_PATH}" ] && [ -f "${FILE_PATH}" ]; then
	if [ -x "${AR_BIN}/yrfy" ]; then
		"${AR_BIN}/yrfy" scan -file "${FILE_PATH}" -no-share >> "${LOG_FILE}" 2>&1
	elif [ -x "${AR_BIN}/yaraify_submit" ]; then
		"${AR_BIN}/yaraify_submit" "${FILE_PATH}" >> "${LOG_FILE}" 2>&1
	fi
fi
