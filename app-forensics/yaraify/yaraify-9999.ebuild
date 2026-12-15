# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=hatchling
PYTHON_COMPAT=( python3_{11..13} )

inherit distutils-r1 git-r3

DESCRIPTION="Open YARA scan and search engine API scripts"
HOMEPAGE="https://abuse.ch"
EGIT_REPO_URI="https://github.com"

LICENSE="MIT"
SLOT="0"
IUSE="cython nuitka"
REQUIRED_USE="?? ( cython nuitka )"
PROPERTIES="live"

RDEPEND="
	dev-python/requests[${PYTHON_USEDEP}]
"
BDEPEND="
	cython? (
		dev-python/cython[${PYTHON_USEDEP}]
		dev-python/hatch-cythonize[${PYTHON_USEDEP}]
	)
	nuitka? (
		dev-python/nuitka[${PYTHON_USEDEP}]
		dev-python/hatch-nuitka[${PYTHON_USEDEP}]
	)
"

src_prepare() {
	cp "${FILESDIR}/pyproject.toml" "${S}/pyproject.toml" || die

	if use cython; then
		sed -i 's/requires = \["hatchling"\]/requires = ["hatchling", "hatch-cythonize"]/' pyproject.toml || die
		cat <<-EOF >> pyproject.toml || die
			[tool.hatch.build.targets.wheel.hooks.cythonize]
			include = ["*.py"]
		EOF
	elif use nuitka; then
		sed -i 's/requires = \["hatchling"\]/requires = ["hatchling", "hatch-nuitka"]/' pyproject.toml || die
		cat <<-EOF >> pyproject.toml || die
			[tool.hatch.build.targets.wheel.hooks.nuitka]
		EOF
	fi

	distutils-r1_src_prepare
}

python_install() {
	distutils-r1_python_install

	# Install top-level scripts into /usr/bin with python-exec wrappers
	local script
	for script in upload_yara_rule.py yaraify_*.py; do
		python_doscript "${script}"
	done
}
