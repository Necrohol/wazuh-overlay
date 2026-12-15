# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Compatibility symlinks and Wazuh Active Response hooks for YARAify"
SLOT="0"
KEYWORDS="~amd64 ~arm64"
IUSE="+go python wazuh"
REQUIRED_USE="|| ( go python )"
S="${WORKDIR}"

RDEPEND="
	go? ( app-forensics/yrfy )
	!go? ( python? ( app-forensics/yaraify ) )
	wazuh? (
		virtual/wazuh-agent
		app-misc/jq
	)
"

src_install() {
	# 1. Cross-tool compatibility symlinks in /usr/bin
	if use go; then
		dosym yrfy /usr/bin/yaraify
	else
		dosym yaraify_submit /usr/bin/yaraify
		dosym yaraify_submit /usr/bin/yrfy
	fi

	# 2. Wazuh Active Response directory & AR shim in /var/ossec/active-response/bin/
	if use wazuh; then
		local ar_dir="/var/ossec/active-response/bin"
		local wazuh_grp="wazuh"
		has_version "net-analyzer/wazuh-server" && wazuh_grp="wazuh-manager"

		diropts -o root -g "${wazuh_grp}" -m 0750
		dodir "${ar_dir}"

		if use go; then
			dosym ../../../usr/bin/yrfy "${ar_dir}/yrfy"
			dosym ../../../usr/bin/yrfy "${ar_dir}/yaraify"
		else
			local cmd
			for cmd in upload_yara_rule yaraify_check_taskid yaraify_list_tasks \
				yaraify_lookup_hash yaraify_lookup_yara-rule yaraify_rescan yaraify_submit; do
				dosym "../../../usr/bin/${cmd}" "${ar_dir}/${cmd}"
			done
			dosym ../../../usr/bin/yaraify_submit "${ar_dir}/yaraify"
		fi

		# Install the Wazuh JSON-stdin Active Response shim
		exeopts -o root -g "${wazuh_grp}" -m 0750
		newexe "${FILESDIR}/yaraify-ar.sh" yaraify-ar
	fi
}
