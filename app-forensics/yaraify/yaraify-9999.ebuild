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
IUSE="cython static"
PROPERTIES="live"

# Do not strip Nuitka --onefile ELF payloads or they will fail to self-extract
RESTRICT="static? ( strip )"

RDEPEND="
	!static? ( dev-python/requests[${PYTHON_USEDEP}] )
"
BDEPEND="
	dev-python/requests[${PYTHON_USEDEP}]
	cython? (
		dev-python/cython[${PYTHON_USEDEP}]
		dev-python/hatch-cythonize[${PYTHON_USEDEP}]
	)
	static? (
		dev-python/nuitka[${PYTHON_USEDEP}]
		dev-python/nuitka-hatch2[${PYTHON_USEDEP}]
		dev-util/patchelf
	)
"

src_prepare() {
	cp "${FILESDIR}/pyproject.toml" "${S}/pyproject.toml" || die

	local build_reqs='"hatchling"'
	if use cython; then
		build_reqs+=', "hatch-cythonize"'
		cat <<-EOF >> pyproject.toml || die

			[tool.hatch.build.targets.wheel.hooks.cythonize]
			include = ["*.py"]
		EOF
	fi

	if use static; then
		build_reqs+=', "nuitka-hatch2"'
		cat <<-EOF >> pyproject.toml || die

			[tool.hatch.build.targets.wheel.hooks.nuitka]
			nuitka-args = [
				"--standalone",
				"--onefile",
				"--static-libpython=yes",
				"--assume-yes-for-downloads",
			]
		EOF
	fi

	sed -i "s/requires = \[\"hatchling\"\]/requires = [${build_reqs}]/" pyproject.toml || die

	distutils-r1_src_prepare
}

python_install() {
	distutils-r1_python_install

	if use static; then
		# Install compiled standalone ELF binaries produced by Nuitka into /usr/bin
		local bin
		find "${BUILD_DIR}" -type f -executable \( -name "upload_yara_rule*" -o -name "yaraify_*" \) ! -name "*.py" -exec dobin {} + || die
	else
		# Install standard python-exec wrappers into /usr/bin
		local script
		for script in upload_yara_rule.py yaraify_*.py; do
			python_doscript "${script}"
		done
	fi
}
