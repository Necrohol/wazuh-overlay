# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Virtual for Wazuh endpoint monitoring agent capability"
SLOT="0"
KEYWORDS="~amd64 ~arm64"

RDEPEND="
	|| (
		!!app-admin/wazuh-agent
		app-admin/wazuh-server
	)
"

