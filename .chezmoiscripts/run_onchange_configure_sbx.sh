#!/bin/sh
set -e
sbx settings set clipboard.imagePaste true
sbx settings set clipboard.textCopy true
sbx settings set ssh.agentForwardingEnabled false
sbx settings set telemetry.disabled true
sbx settings set diagnostics.autoUpload no
