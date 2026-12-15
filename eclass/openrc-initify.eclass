# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

# @ECLASS: openrc-initify.eclass
# @MAINTAINER:
# Necrohol
# @SUPPORTED_EAPIS: 8
# @BLURB: Convert systemd units to OpenRC services and daemonized OpenRC timer loops

case ${EAPI} in
	8) ;;
	*) die "${ECLASS}: EAPI=${EAPI:-0} is not supported" ;;
esac

if [[ -z ${_OPENRC_INITIFY_ECLASS} ]]; then
_OPENRC_INITIFY_ECLASS=1

BDEPEND+=" app-admin/initify"

# @FUNCTION: openrc_doinitify
# @USAGE: <path/to/unit.service> [pidfile_path] [command_args]
# @DESCRIPTION:
# Converts a systemd .service file using initify.pl, patches missing pidfile
# or command_args directives, and installs the OpenRC init.d and conf.d files.
openrc_doinitify() {
	debug-print-function ${FUNCNAME} "$@"

	local unit_file="${1}"
	local pid_override="${2}"
	local args_override="${3}"

	[[ -f "${unit_file}" ]] || die "${FUNCNAME}: unit file '${unit_file}' not found"

	local svc_name
	svc_name="$(basename "${unit_file}" .service)"
	local out_init="${T}/${svc_name}.initd"
	local out_conf="${T}/${svc_name}.confd"

	initify.pl "${unit_file}" > "${out_init}" || die "initify.pl failed on ${unit_file}"

	# Ensure shebang and executable sanity
	grep -q '^#!/sbin/openrc-run' "${out_init}" || sed -i '1i #!/sbin/openrc-run' "${out_init}"

	# Patch missed pidfile or command_args if supplied by the ebuild
	: > "${out_conf}"
	if [[ -n "${pid_override}" ]]; then
		echo "pidfile=\"${pid_override}\"" >> "${out_conf}"
		grep -q 'pidfile=' "${out_init}" || sed -i "2i pidfile=\"${pid_override}\"" "${out_init}"
	fi
	if [[ -n "${args_override}" ]]; then
		echo "command_args=\"${args_override}\"" >> "${out_conf}"
		grep -q 'command_args=' "${out_init}" || sed -i "2i command_args=\"${args_override}\"" "${out_init}"
	fi

	newinitd "${out_init}" "${svc_name}"
	[[ -s "${out_conf}" ]] && newconfd "${out_conf}" "${svc_name}"
}

# @FUNCTION: openrc_dotimer
# @USAGE: <path/to/unit.timer> [default_interval_seconds]
# @DESCRIPTION:
# Generates a daemonized OpenRC timer loop service (/etc/init.d/<name>-timer)
# from a systemd .timer unit, avoiding cron dependencies.
openrc_dotimer() {
	debug-print-function ${FUNCNAME} "$@"

	local timer_file="${1}"
	local interval="${2:-3600}"

	[[ -f "${timer_file}" ]] || die "${FUNCNAME}: timer file '${timer_file}' not found"

	local base_name
	base_name="$(basename "${timer_file}" .timer)"
	local target_svc
	target_svc="$(sed -n 's/^Unit=\(.*\)\.service/\1/p' "${timer_file}" | head -n1)"
	[[ -z "${target_svc}" ]] && target_svc="${base_name}"

	# Basic translation of OnUnitActiveSec (e.g., 15m, 1h, 300s) if present
	local active_sec
	active_sec="$(sed -n 's/^OnUnitActiveSec=//p' "${timer_file}" | head -n1)"
	case "${active_sec}" in
		*s) interval="${active_sec%s}" ;;
		*m) interval=$(( ${active_sec%m} * 60 )) ;;
		*h) interval=$(( ${active_sec%h} * 3600 )) ;;
		*d) interval=$(( ${active_sec%d} * 86400 )) ;;
	esac

	local out_init="${T}/${base_name}-timer.initd"
	local out_conf="${T}/${base_name}-timer.confd"

	cat <<-EOF > "${out_conf}" || die
		# Interval in seconds between runs of ${target_svc}
		TIMER_INTERVAL="${interval}"
		# Initial delay in seconds after boot (OnBootSec)
		TIMER_BOOT_DELAY="60"
	EOF

	cat <<-EOF > "${out_init}" || die
		#!/sbin/openrc-run
		# Daemonized OpenRC timer for ${target_svc} (converted from ${base_name}.timer)

		description="OpenRC daemonized timer for ${target_svc}"
		supervisor="supervise-daemon"
		command="/bin/sh"
		command_args="-c 'sleep \${TIMER_BOOT_DELAY:-60}; while true; do /sbin/rc-service ${target_svc} start; sleep \${TIMER_INTERVAL:-${interval}}; done'"
		pidfile="/run/${base_name}-timer.pid"

		depend() {
			need localmount
			after net
		}
	EOF

	newinitd "${out_init}" "${base_name}-timer"
	newconfd "${out_conf}" "${base_name}-timer"
}

fi
