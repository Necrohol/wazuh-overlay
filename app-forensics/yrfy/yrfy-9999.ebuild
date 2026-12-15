# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit git-r3 go-module

DESCRIPTION="CLI tool to interact with the abuse.ch YARAify API"
HOMEPAGE="https://github.com/andpalmier/yrfy"
EGIT_REPO_URI="https://github.com"

LICENSE="AGPL-3"
SLOT="0"
PROPERTIES="live"

src_unpack() {
	git-r3_src_unpack
	go-module_live_vendor
}

src_compile() {
	ego build -o yrfy .
}

src_install() {
	dobin yrfy
	einstalldocs
}
