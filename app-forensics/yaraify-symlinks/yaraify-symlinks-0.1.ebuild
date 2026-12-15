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
	wazuh? ( virtual/wazuh-agent )
"

src_install() {
	# 1. Cross-tool symlinks in /usr/bin and /usr/local/bin
	dodir /usr/local/bin

	if use go; then
		# Expose Go binary under both names in /usr/bin and /usr/local/bin
		dosym yrfy /usr/bin/yaraify
		dosym ../../bin/yrfy /usr/local/bin/yrfy
		dosym ../../bin/yrfy /usr/local/bin/yaraify
	else
		# Expose Python/Nuitka submit tool under unified names
		dosym yaraify_submit /usr/bin/yaraify
		dosym yaraify_submit /usr/bin/yrfy
		dosym ../../bin/yaraify_submit /usr/local/bin/yaraify
		dosym ../../bin/yaraify_submit /usr/local/bin/yrfy
	fi

	# 2. Wazuh Active Response integration in /var/ossec/active-response/bin/
	if use wazuh; then
		local ar_dir="/var/ossec/active-response/bin"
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
	fi
}
