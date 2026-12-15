#!/usr/bin/env bash
# En Mac Intel ya NO recomendamos Homebrew para m1lab.
echo ""
echo "Tu Mac es Intel: Homebrew a menudo NO se puede / no conviene."
echo "El lab m1lab usa Tailscale + Node oficiales (.pkg), sin brew."
echo ""
echo "Corre esto:"
echo "  curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/bootstrap.sh -o /tmp/m1lab.sh && bash /tmp/m1lab.sh"
echo ""
echo "Guía: https://github.com/uriel123-coder/m1-remote-lab/blob/main/docs/SIN-HOMEBREW-INTEL.md"
exit 0
