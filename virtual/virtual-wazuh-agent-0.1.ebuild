EAPI=8

DESCRIPTION="Virtual for Wazuh endpoint monitoring capability"
SLOT="0"
KEYWORDS="~amd64 ~arm64"
IUSE="server"

RDEPEND="
	server? ( net-analyzer/wazuh-server )
	!server? (
		|| (
			net-analyzer/wazuh-agent
			net-analyzer/wazuh-server
		)
	)
"
