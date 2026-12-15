
# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit git-r3 optfeature

pkg_postinst() {
	optfeature "SQL-based system inventory and live endpoint telemetry" app-admin/osquery
	optfeature "automated malware scanning via Active Response" app-forensics/yara
	optfeature "Docker container runtime event monitoring" dev-python/docker
	optfeature "firewall-based Active Response IP blocking" net-firewall/nftables net-firewall/iptables

	if use inotify; then
		elog "Real-time File Integrity Monitoring (FIM) requires sufficient fs.inotify.max_user_watches."
	fi
}


DESCRIPTION="Wazuh open source security monitoring agent"
HOMEPAGE="https://wazuh.com/"
EGIT_REPO_URI="https://github.com"

LICENSE="GPL-2"
SLOT="0"
IUSE="+audit +inotify selinux"

# Block wazuh-server due to shared /var/ossec hierarchy
RDEPEND="
	!!virtual/wazuh-server
	acct-group/wazuh
	acct-user/wazuh
	audit? ( sys-process/audit )
	selinux? ( sec-policy/selinux-wazuh )
"
DEPEND="${RDEPEND}"
BDEPEND="
	dev-build/cmake
	sys-devel/gcc
	virtual/pkgconfig
"

# For a -9999 live ebuild, allow network access during src_unpack/src_compile
# OR mirror deps.lock.mk tarballs into SRC_URI for non-live versioned ebuilds.
PROPERTIES="live"

src_compile() {
	local myemake=(
		TARGET=agent
		EXTERNAL_SRC_ONLY=yes
		CPPLIBDEPS=""
		GIT_REFS="main"
		USE_AUDIT=$(usex audit yes no)
		USE_INOTIFY=$(usex inotify yes no)
		USE_SELINUX=$(usex selinux yes no)
		V=yes
	)

	emake -C src "${myemake[@]}" deps
	emake -C src "${myemake[@]}"
}

src_install() {
	# Feed Wazuh's unattended installer variables to avoid interactive prompts
	# and redirect output into Portage's ${D} staging image.
	cat <<-EOF > etc/preloaded-vars.conf || die
		USER_LANGUAGE="en"
		USER_NO_STOP="y"
		USER_INSTALL_TYPE="agent"
		USER_DIR="/var/ossec"
		USER_ENABLE_ACTIVE_RESPONSE="y"
		USER_ENABLE_SYSCHECK="y"
		USER_ENABLE_ROOTCHECK="y"
		USER_ENABLE_OPENSCAP="n"
		USER_ENABLE_SYSCOLLECTOR="y"
		USER_AGENT_SERVER_IP="127.0.0.1"
		USER_AUTO_START="n"
	EOF

	# Install into staging directory ${D}/var/ossec
	DESTDIR="${D}" ./install.sh || die "Wazuh install.sh failed"

	# Clean up runtime/unneeded files that violate Gentoo FHS or QA checks
	rm -rf "${D}/var/ossec/var/run"/* || die
	keepdir /var/ossec/var/run

	# Install OpenRC / systemd service files
	newinitd "${FILESDIR}/wazuh-agent.initd" wazuh-agent
}
