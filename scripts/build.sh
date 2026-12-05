#!/bin/sh

set -eu

cd "$(dirname "$0")/.."

packer init image.pkr.hcl
exec packer build -var hypervisor=vmware image.pkr.hcl
