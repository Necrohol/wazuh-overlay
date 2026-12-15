# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit git-r3

DESCRIPTION="Convert systemd service and timer units to OpenRC init scripts and cron jobs"
HOMEPAGE="https://github.com/goose121/initify"
EGIT_REPO_URI="https://github.com"

LICENSE="MIT"
SLOT="0"
PROPERTIES="live"

RDEPEND="dev-lang/perl"

src_install() {
	dobin initify.pl cronify.pl
	dosym initify.pl /usr/bin/initify
	dosym cronify.pl /usr/bin/cronify
	einstalldocs
}

pkg_postinst() {
	elog "initify.pl generates minimally serviceable OpenRC scripts."
	elog "cronify.pl makes a best effort to generate cron files; you may need to"
	elog "manually add daemon args or pidfile entries it misses."
}
