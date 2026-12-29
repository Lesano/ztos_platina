#!/bin/bash
# Downloads the third-party code into ref/, at the commits that were tested.
# Run by build.sh. What is already there is left alone.
set -euo pipefail
REF=$(cd "$(dirname "$0")/.." && pwd)/ref
get() {	# folder, repository, commit
	[ ! -e "$REF/$1" ] || return 0
	echo "Downloading $1"
	rm -rf "$REF/$1.part"
	git init -q "$REF/$1.part"
	git -C "$REF/$1.part" fetch -q --depth 1 "https://github.com/$2.git" "$3"
	git -C "$REF/$1.part" checkout -q --detach FETCH_HEAD
	mv "$REF/$1.part" "$REF/$1"
}
mkdir -p "$REF/qcom"
get ztOS Zerone-Laboratories/ztOS 481382da095d97126f4aaee3ac78c1134c40b841
get qcom/qrtr linux-msm/qrtr 29e36ae164389580a0f8ea7a7fdb728140ae978d
get qcom/rmtfs linux-msm/rmtfs b30a3eb38f9af283f18dbd3c7755653efc52c094
get qcom/tqftpserv linux-msm/tqftpserv d46637eb3394177eba8b511353d61a74ba382016
get qcom/pd-mapper linux-msm/pd-mapper 34ae9570a7ab70850c84ba65bcc6994a73eabc79
get qcom/diag linux-msm/diag 23c12c167e93215853af4e59c021551767f6fec8
