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
	if use go; then
		dosym yrfy /usr/bin/yaraify
	else
		dosym yaraify_submit /usr/bin/yaraify
		dosym yaraify_submit /usr/bin/yrfy
	fi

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

		exeopts -o root -g "${wazuh_grp}" -m 0750
		newexe "${FILESDIR}/yaraify-ar.sh" yaraify-ar

		# Install restricted env file for ABUSECH_API_KEY
		insopts -o root -g "${wazuh_grp}" -m 0640
		insinto /var/ossec/etc
		newins - yaraify.env <<-EOF
			# Set your abuse.ch Auth-Key for YARAify API queries
			ABUSECH_API_KEY=""
		EOF

		# Install custom Wazuh rules if manager is installed
		if has_version "net-analyzer/wazuh-server"; then
			insinto /var/ossec/etc/rules
			newins "${FILESDIR}/yaraify-rules.xml" yaraify_rules.xml
		fi

		dodoc "${FILESDIR}/yaraify-ossec.conf.example"
	fi
}
