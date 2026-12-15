# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Virtual for abuse.ch YARAify CLI and Wazuh Active Response integration"
SLOT="0"
KEYWORDS="~amd64 ~arm64"
IUSE="+go python +symlinks wazuh"
REQUIRED_USE="|| ( go python )"

RDEPEND="
	go? ( app-forensics/yrfy )
	!go? ( python? ( app-forensics/yaraify ) )
	symlinks? ( app-forensics/yaraify-symlinks[go=,python=,wazuh=] )
"
