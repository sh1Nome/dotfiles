#!/bin/sh

while IFS= read -r request; do
    mappings=
    if sandbox=$(printf '%s\n' "$request" | jq -er '
        select(has("id") and .method == "tools/call" and .params.name == "get_crit_host_port")
        | .params.arguments.sandbox | strings
    '); then
        mappings=$(timeout 10 sbx port ls --json -- "$sandbox" 2>/dev/null) || mappings=
    fi

    printf '%s\n' "$request" | jq -c --arg mappings "$mappings" '
        def lookup($port):
            (first(($mappings | fromjson? | .[]?)
              | select(.sandbox_port == $port and (.inactive | not))
              | .host_port | numbers | select(. > 0)) // null)
            | if . then
                {content: [{type: "text", text: ({host_port: .} | tojson)}]}
              else
                {isError: true, content: [{type: "text", text: "No active port mapping found."}]}
              end;

        select(has("id"))
        | {jsonrpc: "2.0", id} + (
            if .method == "initialize" then
                .params.protocolVersion as $version
                | {result: {
                    protocolVersion: (
                        if ["2025-03-26", "2025-06-18", "2025-11-25"] | index($version)
                        then $version else "2025-11-25" end
                    ),
                    capabilities: {tools: {}},
                    serverInfo: {name: "crit-ports", version: "1.0.0"}
                }}
            elif .method == "ping" then {result: {}}
            elif .method == "tools/list" then
                {result: {tools: [{
                    name: "get_crit_host_port",
                    description: "Look up the active host port for a Crit review.",
                    inputSchema: {
                        type: "object",
                        properties: {
                            sandbox: {type: "string", description: "The current SANDBOX_NAME."},
                            port: {type: "integer"}
                        },
                        required: ["sandbox", "port"]
                    }
                }]}}
            elif .method == "tools/call" and .params.name == "get_crit_host_port" then
                {result: lookup(.params.arguments.port)}
            else {error: {code: -32601, message: "Method not found"}}
            end
        )
    '
done
