$ErrorActionPreference = 'Stop'
sbx settings set clipboard.imagePaste true
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
sbx settings set clipboard.textCopy true
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
sbx settings set ssh.agentForwardingEnabled false
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
sbx settings set telemetry.disabled true
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
sbx settings set diagnostics.autoUpload no
exit $LASTEXITCODE
