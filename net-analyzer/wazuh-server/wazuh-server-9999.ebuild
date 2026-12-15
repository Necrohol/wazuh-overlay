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


DESCRIPTION="Wazuh open source security platform management server and analysis engine"
HOMEPAGE="https://wazuh.com"
EGIT_REPO_URI="https://github.com"

LICENSE="GPL-2 AGPL-3+"
SLOT="0"
IUSE="+inotify +jemalloc test"
RESTRICT="!test? ( test )"

# Hard blocker against standalone agent due to /var/ossec file collisions
# Manager natively includes local monitoring agent (ID 000)
RDEPEND="
	!!net-analyzer/wazuh-agent
	acct-group/wazuh-manager
	acct-user/wazuh-manager
	app-arch/bzip2
	dev-libs/openssl:=
	net-misc/curl
	sys-libs/zlib:=
"
DEPEND="${RDEPEND}"
BDEPEND="
	dev-build/cmake
	sys-devel/gcc
	virtual/pkgconfig
	test? (
		dev-debug/valgrind
		dev-util/cppcheck
		dev-util/lcov
	)
"

PROPERTIES="live"

src_compile() {
	local myemake=(
		TARGET=manager
		WAZUH_USER="wazuh-manager"
		WAZUH_GROUP="wazuh-manager"
		EXTERNAL_SRC_ONLY=yes
		CPPLIBDEPS=""
		GIT_REFS="main"
		USE_INOTIFY=$(usex inotify yes no)
		DISABLE_JEMALLOC=$(usex jemalloc no yes)
		TEST=$(usex test yes no)
		V=yes
	)

	# Fetches external C++ engine deps (RocksDB, Abseil, Protobuf, CPython, etc.),
	# indexer-plugins templates, wcs_flat.yml, and MaxMind GeoIP databases.
	emake -C src "${myemake[@]}" deps

	# Builds wazuh-manager-analysisd (C++ engine) and core manager daemons
	emake -C src "${myemake[@]}"
}

src_install() {
	# Unattended installation profile for manager/server mode
	cat <<-EOF > etc/preloaded-vars.conf || die
		USER_LANGUAGE="en"
		USER_NO_STOP="y"
		USER_INSTALL_TYPE="server"
		USER_DIR="/var/ossec"
		USER_ENABLE_ACTIVE_RESPONSE="y"
		USER_ENABLE_SYSCHECK="y"
		USER_ENABLE_ROOTCHECK="y"
		USER_ENABLE_OPENSCAP="n"
		USER_ENABLE_SYSCOLLECTOR="y"
		USER_ENABLE_EMAIL="n"
		USER_ENABLE_SYSLOG="y"
		USER_WHITE_LIST="n"
		USER_AUTO_START="n"
	EOF

	DESTDIR="${D}" ./install.sh || die "Wazuh manager install.sh failed"

	# Clean runtime state directories so Portage doesn't track transient sockets/PIDs
	rm -rf "${D}/var/ossec/var/run"/* || die
	keepdir /var/ossec/var/run

	# Install OpenRC / systemd service files
	newinitd "${FILESDIR}/wazuh-manager.initd" wazuh-manager
}
